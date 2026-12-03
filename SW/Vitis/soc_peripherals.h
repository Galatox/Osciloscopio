
#ifndef SOC_PERIPHERALS_H
#define SOC_PERIPHERALS_H

#include <stdint.h>
#include <math.h>
#include "xil_io.h"
#include "xil_exception.h"
#include "xparameters.h"
#include "xscugic.h"
#include "DAC_Ctrl.h"
#include "ADC_Ctrl.h"
#include "Processing_HW.h"



#ifdef XPAR_FABRIC_ADC_CTRL_0_DRDY_INTR
    #define ADC_DRDY_INTR_ID  XPAR_FABRIC_ADC_CTRL_0_DRDY_INTR
#else
    #define ADC_DRDY_INTR_ID  61U
#endif

#define BASE_ADDR_ADC     XPAR_ADC_CTRL_0_S00_AXI_BASEADDR
#define BASE_ADDR_DAC     XPAR_DAC_CTRL_0_S01_AXI_BASEADDR
#define BASE_ADDR_HWPROC  XPAR_PROCESSING_HW_0_S03_AXI_BASEADDR


/*******************************************************************
 ***************************  ADC  *********************************
 *******************************************************************/
#define ADC_START_REG     ADC_CTRL_S00_AXI_SLV_REG0_OFFSET
#define ADC_DATA_ADDR     ADC_CTRL_S00_AXI_SLV_REG1_OFFSET
#define ADC_DATA_CONV_REG ADC_CTRL_S00_AXI_SLV_REG2_OFFSET
#define ADC_DRDY_REG      ADC_CTRL_S00_AXI_SLV_REG3_OFFSET
#define ADC_CS_REG        4


/*******************************************************************
 ***************************   DAC   *******************************
 *******************************************************************/
#define DAC_WR_EN         DAC_CTRL_S01_AXI_SLV_REG0_OFFSET
#define DAC_DATA_WR       DAC_CTRL_S01_AXI_SLV_REG1_OFFSET
#define DAC_ADDR_WR       DAC_CTRL_S01_AXI_SLV_REG2_OFFSET
#define DAC_START_SW      DAC_CTRL_S01_AXI_SLV_REG3_OFFSET
#define DAC_ENABLE_START  DAC_CTRL_S01_AXI_SLV_REG3_OFFSET
#define DAC_REG3_OFFSET   DAC_CTRL_S01_AXI_SLV_REG3_OFFSET

#define DAC_FS_HZ 		  1338000
// slv_reg3(0) START
// slv_reg3(1) DAC_START_ENABLE

/*******************************************************************
 *************************   HW_PROCESS   **************************
 *******************************************************************/
#define PROC_DATA_IN      PROCESSING_HW_S03_AXI_SLV_REG0_OFFSET
#define PROC_MAV          PROCESSING_HW_S03_AXI_SLV_REG0_OFFSET
#define PROC_Nf         PROCESSING_HW_S03_AXI_SLV_REG1_OFFSET
#define PROC_FIR         PROCESSING_HW_S03_AXI_SLV_REG2_OFFSET


/*******************************************************************
 *************************   CONSTANTS   **************************
 *******************************************************************/
#define SAMPLES 16384
#define PI 3.14159f
#define BUFFER_LEN 2000
#define UMBRAL 100





/*******************************************************************
 ***************************  FUNCTIONS   *******************************
 *******************************************************************/

/*******************************************************************
 ***************************   INTERRUPTS   *******************************
 *******************************************************************/

int SoC_Init(void (*isr_handler)(void *));
/*******************************************************************
 ***************************  ADC  *********************************
 *******************************************************************/

void ADC_START(void);
uint8_t ADC_DRDY(void);
uint8_t ADC_CS(void);
uint16_t ADC_DATA_CONV(void);
void ADC_STOP(void);


/*******************************************************************
 ***************************   DAC   *******************************
 *******************************************************************/

void DAC_MEM_WR(uint16_t addr, uint16_t data);
void DAC_START(void);
void DAC_STOP(void);
void DAC_Ramp(int N);
void DAC_Sine_Wave(int N);
void DAC_Triang(int N);
void DAC_Noise(int N);
void DAC_Wave_Form (int freq, int wave_form,int fir_enable);
void DAC_reg3_clear_bit(uint32_t bit);
void DAC_reg3_set_bit(uint32_t bit);
/*******************************************************************
 *************************   HW_PROCESS   **************************
 *******************************************************************/
void PROCESS_HW_DATA_IN(uint16_t data);
uint16_t PROCESS_MAV(void);
float PROCESS_Nf(void);
uint16_t PROCESS_FIR(void);
#endif

