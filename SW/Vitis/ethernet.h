#ifndef ETHERNET_H_
#define ETHERNET_H_

#include <stdint.h>
#include "lwip/tcp.h"

#define BUFFER_LENGTH 16384

/* Variables externas definidas en main.c */
extern volatile uint16_t isr_adc_val[BUFFER_LENGTH];
extern volatile uint16_t isr_mav_val[BUFFER_LENGTH];
extern volatile uint16_t isr_fir_val[BUFFER_LENGTH];
extern volatile uint16_t i;
extern volatile uint8_t  DATA_DONE;

extern struct netif *echo_netif;

void print_app_header(void);
void print_ip(char *msg, ip_addr_t *ip);
int  start_application(void);
int  transfer_data(void);

#endif /* ETHERNET_H_ */
