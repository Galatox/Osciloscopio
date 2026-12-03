#include <stdio.h>
#include <string.h>
#include <math.h>
#include "xil_printf.h"
#include "lwip/err.h"
#include "lwip/tcp.h"
#include "ethernet.h"
#include "soc_peripherals.h"


extern volatile uint8_t  DATA_DONE;

static struct tcp_pcb *client_pcb = NULL;
static char tx_buffer[131072];


err_t recv_callback(void *arg, struct tcp_pcb *tpcb, struct pbuf *p, err_t err);
static void err_callback(void *arg, err_t err);

// Print function for connection
void print_app_header(void)
{
    xil_printf("\n\r--- TCP echo server started @ port 7 ---\n\r");
}

void print_ip(char *msg, ip_addr_t *ip)
{
    print(msg);
    xil_printf("%d.%d.%d.%d\n\r", ip4_addr1(ip), ip4_addr2(ip),
               ip4_addr3(ip), ip4_addr4(ip));
}

// Callbacks
err_t accept_callback(void *arg, struct tcp_pcb *newpcb, err_t err)
{
	static int connection = 1;

	/* set the receive callback for this connection */
	xil_printf("PCB connected to the python client\n\r");
	client_pcb = newpcb;
	tcp_recv(newpcb, recv_callback);

	/* just use an integer number indicating the connection id as the
	   callback argument */
	tcp_arg(newpcb, (void*)(UINTPTR)connection);
	tcp_err(newpcb, err_callback);

	/* increment for subsequent accepted connections */
	connection++;

	return ERR_OK;
}

static void err_callback(void *arg, err_t err)
{
    xil_printf("Error TCP (%d), connection closed\n\r", err);
    client_pcb = NULL;
}


/*
- Function of initialization of the protocol and new connections
 */
int start_application()
{
	struct tcp_pcb *pcb;
	err_t err;
	unsigned port = 7;

	/* create new TCP PCB structure */
	pcb = tcp_new_ip_type(IPADDR_TYPE_ANY);
	if (!pcb) {
		xil_printf("Error creating PCB. Out of Memory\n\r");
		return -1;
	}

	/* bind to specified @port */
	err = tcp_bind(pcb, IP_ANY_TYPE, port);
	if (err != ERR_OK) {
		xil_printf("Unable to bind to port %d: err = %d\n\r", port, err);
		return -2;
	}

	/* we do not need any arguments to callback functions */
	tcp_arg(pcb, NULL);

	/* listen for connections */
	pcb = tcp_listen(pcb);
	if (!pcb) {
		xil_printf("Out of memory while tcp_listen\n\r");
		return -3;
	}

	/* specify callback to use for incoming connections */
	tcp_accept(pcb, accept_callback);

	xil_printf("TCP server started @ port %d\n\r", port);

	return 0;
}


/*
- CALLBACK FUNCTION FOR TX and RX
 */

// Received callback, the function will process the incoming data and allow us to read and process them.
// This function will have as input the buffer p, the tcp_pcb protocol handler, an error struct.
// We will received the CMD of configuration from the python client
err_t recv_callback(void *arg, struct tcp_pcb *tpcb,
                               struct pbuf *p, err_t err)
{
	// Checking if the message can be read.
	if (!p) {
		tcp_close(tpcb);
		tcp_recv(tpcb, NULL);
		client_pcb = NULL;
		xil_printf("Error receiving data\n\r");
		return ERR_OK;
	}

	// We notify the stack of the TCP that we received the data and it can free it and receive other incoming data
	tcp_recved(tpcb, p->len);

	// Copy the received into a variable cmd
	char cmd[64];

	// Establishing a maximum lenght of received data
	uint16_t copy_lenght = (p->len < sizeof(cmd)-1) ? p->len : sizeof(cmd)-1;
	memcpy(cmd, p->payload, copy_lenght);
	cmd[copy_lenght] = '\0';

	// Extract of the received data
	int onda_id = 0, freq_hz = 84, fir_en = 0;

	if(sscanf(cmd, "CFG,%d,%d,%d", &onda_id, &freq_hz, &fir_en) == 3) {
	    xil_printf("Comando recibido -> Onda: %d, Freq: %d Hz, FIR: %d\n\r",
	                   onda_id, freq_hz, fir_en);

	    	DAC_Wave_Form(freq_hz, onda_id, fir_en);
	}

	/* free the received pbuf */
	pbuf_free(p);

	return ERR_OK;
}






/*******************************************************************************
 * @file    ethernet.c
 * @brief   TCP/IP Data Streaming & Buffer Sizing Analysis for Zybo Z7-10
 *
 * MATHEMATICAL ANALYSIS OF LWIP MEMORY & PAYLOAD LIMITS:
 * -----------------------------------------------------------------------------
 * 1. TCP Send Buffer Capacity (TCP_SND_BUF):
 *    - Upgraded from 8,192 B (8 KB) to 32,768 B (32 KB) -> 4x capacity.
 *    - Heap memory (MEM_SIZE) = 131,072 B (128 KB), holding up to 4 full
 *      send windows simultaneously (131,072 / 32,768 = 4).
 *
 * 2. Segment Queue & Sanity Check Constraint:
 *    - Standard Ethernet MSS (TCP_MSS) = 1,460 B per TCP packet.
 *    - Segments required for one full 32 KB window:
 *        N_seg = ceil(32,768 / 1,460) = ceil(22.44) = 23 segments.
 *    - lwIP compile-time sanity rule:
 *        MEMP_NUM_TCP_SEG >= TCP_SND_QUEUELEN
 *      With memp_n_tcp_seg = 512 (or 256), the stack easily handles multiple
 *      in-flight 32 KB bursts without triggering ERR_MEM (-1).
 *
 * 3. Maximum Transmittable Samples per Burst (Payload Limit):
 *    - ASCII Frame Format: "D,<dac>,<adc>,<mav>,<fir>,<freq>\n"
 *    - Field byte breakdown (worst-case 12-bit unsigned 0..4095):
 *        "D," (2 B) + 4 channels x 4 chars (16 B) + 4 commas (4 B)
 *        + freq up to 7 chars (7 B) + '\n' (1 B) = 30 Bytes/sample max
 *        (Average payload per line ~ 22 to 26 Bytes).
 *    - Hard single-burst byte limit (without waiting for intermediate ACKs):
 *        Max_Bytes = TCP_SND_BUF = 32,768 Bytes.
 *    - Maximum samples per single unacknowledged TCP burst:
 *        * Worst-case (30 B/sample): floor(32,768 / 30) = 1,092 samples.
 *        * Average    (24 B/sample): floor(32,768 / 24) = 1,365 samples.
 *    - Practical Decimation Mapping over BUFFER_LENGTH = 16,384:
 *        * Step = 16 -> 16,384 / 16 = 1,024 samples (~24.5 KB) -> FITS IN 1 BURST
 *        * Step = 32 -> 16,384 / 32 =   512 samples (~12.3 KB) -> SAFE MARGIN (< 50%)
 *        * Step = 4  -> 16,384 / 4  = 4,096 samples (~98.3 KB) -> REQUIRES CHUNKING
 *          (Must loop with xemacif_input() to process ACKs across ~3 windows).
 ******************************************************************************/
void xemacif_input(struct netif *netif); // Allows to use the other windows of tcp_snd_buff to avoid memory leak

int transfer_data() {
    if (DATA_DONE == 1) {
        if (client_pcb != NULL && client_pcb->state == ESTABLISHED) {
            int offset = 0; // Byte offset inside tx_buffer across formatted sample lines
            int freq_hz = (int)PROCESS_Nf();

            for (uint16_t sample = 0; sample < BUFFER_LENGTH; sample += 1) {
                float sin_val = sinf((2.0f * PI * (float)sample) / (float)BUFFER_LENGTH);
                uint16_t dac_val = (uint16_t)ceilf(2047.5f + (2047.5f * sin_val));

                // Leave a 64-byte safety margin so sprintf cannot overflow tx_buffer
                if (offset < (int)sizeof(tx_buffer) - 64) {
                    offset += sprintf(&tx_buffer[offset], "D,%u,%u,%u,%u,%d\n",
                                      dac_val,
                                      isr_adc_val[sample],
                                      isr_mav_val[sample],
									  isr_fir_val[sample],
									  freq_hz);
                }
            }

            int total_sent = 0;
            int retries = 0;

            while (total_sent < offset &&
                   client_pcb != NULL &&
                   client_pcb->state == ESTABLISHED &&
                   retries < 500000) {

                // Check free space in the TCP send buffer
                uint16_t free_space = tcp_sndbuf(client_pcb);
                if (free_space > 0) {
                    int remaining = offset - total_sent; // Remaining bytes to queue
                    uint16_t to_send = (remaining > (int)free_space) ? free_space : (uint16_t)remaining;

                    err_t err = tcp_write(client_pcb, &tx_buffer[total_sent], to_send, TCP_WRITE_FLAG_COPY);
                    if (err == ERR_OK) {
                        tcp_output(client_pcb);
                        total_sent += to_send;
                        retries = 0;
                    }
                    else if (err == ERR_MEM) {
                        // Process incoming ACKs and flush pending segments to free send buffer space
                        xemacif_input(echo_netif);
                        tcp_output(client_pcb);
                        retries++;
                        xil_printf("TCP send queue full (ERR_MEM), polling ACKs...\r\n");
                    }
                    else if(err == ERR_RST || err == ERR_ABRT){
                    	break;
                    }
                    else {
                        break;
                    }
                }
                else { // Poll ACKs and flush when send buffer has 0 free bytes
                    xemacif_input(echo_netif);
                    tcp_output(client_pcb);
                    retries++;
                }
            }

            if (total_sent == offset) {
                //xil_printf("Data sent: %d bytes\r\n", total_sent);
            }
            else {
                xil_printf("Data sent but not fully: %d bytes\r\n", total_sent);
            }
        }

        i = 0;
        DATA_DONE = 0;
    }

    return 0;
}
