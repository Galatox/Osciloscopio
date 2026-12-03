#include <stdio.h>
#include <stdint.h>
#include "xparameters.h"
#include "netif/xadapter.h"
#include "platform.h"
#include "platform_config.h"
#include "xil_printf.h"
#include "lwip/tcp.h"
#include "xil_cache.h"
#include "soc_peripherals.h"
#include "ethernet.h"

/* Funciones y banderas internas de lwIP */
void tcp_fasttmr(void);
void tcp_slowtmr(void);
void lwip_init(void);

extern volatile int TcpFastTmrFlag;
extern volatile int TcpSlowTmrFlag;
static struct netif server_netif;
struct netif *echo_netif;

/* Buffers globales de adquisición (compartidos con ethernet.c) */
volatile uint16_t isr_adc_val[BUFFER_LENGTH];
volatile uint16_t isr_mav_val[BUFFER_LENGTH];
volatile uint16_t isr_fir_val[BUFFER_LENGTH];

volatile uint16_t i = 0;
volatile uint8_t  DATA_DONE = 0;

void ADC_DRDY_ISR(void *CallbackRef)
{
    if (i < BUFFER_LENGTH) {
        isr_adc_val[i] = ADC_DATA_CONV();
        isr_mav_val[i] = PROCESS_MAV();
        isr_fir_val[i] = PROCESS_FIR();
        i++;
        if (i == BUFFER_LENGTH) {
            DATA_DONE = 1;
        }
    }
}

int main()
{
    ip_addr_t ipaddr, netmask, gw;
    unsigned char mac_ethernet_address[] = { 0x00, 0x0a, 0x35, 0x00, 0x01, 0x02 };

    echo_netif = &server_netif;

    /* 1. Inicializa el hardware básico, Timer y el GIC estático de lwIP */
    init_platform();

    IP4_ADDR(&ipaddr,  192, 168,   1, 10);
    IP4_ADDR(&netmask, 255, 255, 255,  0);
    IP4_ADDR(&gw,      192, 168,   1,  1);

    print_app_header();
    lwip_init();

    /* 2. Añade la interfaz Ethernet  */
    if (!xemac_add(echo_netif, &ipaddr, &netmask, &gw,
                   mac_ethernet_address, XPAR_XEMACPS_0_BASEADDR)) {
        xil_printf("Error adding N/W interface\n\r");
        return -1;
    }

    netif_set_default(echo_netif);

    /* 3. Habilita las interrupciones globales (IRQ) y arranca el timer de red */
    platform_enable_interrupts();
    netif_set_up(echo_netif);

    print_ip("Board IP: ", &ipaddr);

    /* 4. Arranca el servidor TCP */
    start_application();

    if (SoC_Init(ADC_DRDY_ISR) != XST_SUCCESS) {
        xil_printf("Error inicializando SoC\r\n");
        return XST_FAILURE;
    }
    DAC_Sine_Wave(SAMPLES/4);
    for (volatile int k = 0; k < 1000; k++);
    DAC_START();
    ADC_START();

    while (1) {
        if (TcpFastTmrFlag) {
            tcp_fasttmr();
            TcpFastTmrFlag = 0;
        }
        if (TcpSlowTmrFlag) {
            tcp_slowtmr();
            TcpSlowTmrFlag = 0;
        }
        xemacif_input(echo_netif);
        transfer_data();
    }

    cleanup_platform();
    return 0;
}
