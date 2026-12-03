#include "soc_peripherals.h"

/*******************************************************************
 ********************   INTERRUPTS   *******************************
 *******************************************************************/

int SoC_Init(void (*isr_handler)(void *)){
	// 1. Configuramos prioridad 0xC0 (menor prioridad que Ethernet) y flanco de subida (0x3)
	XScuGic_SetPriTrigTypeByDistAddr(XPAR_SCUGIC_0_DIST_BASEADDR, ADC_DRDY_INTR_ID, 0xC0, 0x3);

	// 2. Registramos la ISR del ADC en el controlador GIC ya activo de lwIP
	XScuGic_RegisterHandler(XPAR_SCUGIC_0_CPU_BASEADDR,
	                        ADC_DRDY_INTR_ID,
	                        (Xil_ExceptionHandler)isr_handler,
	                        NULL);

	// 3. Habilitamos la línea de interrupción del ADC
	XScuGic_EnableIntr(XPAR_SCUGIC_0_DIST_BASEADDR, ADC_DRDY_INTR_ID);

	return XST_SUCCESS;
}

/*******************************************************************
 ***************************   DAC   *******************************
 *******************************************************************/
void DAC_MEM_WR(uint16_t addr, uint16_t data){
    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_DATA_WR, (data & 0x0FFF));
    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_ADDR_WR, (addr & 0x3FFF));

    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_WR_EN, 1);
    for(volatile uint16_t k = 0; k < 500; k++){};
    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_WR_EN, 0);
}

void DAC_Ramp(int N) {
    for (uint16_t i = 0; i < SAMPLES; i++) {
        uint16_t pos = i % N;
        uint16_t data_12bit = (uint16_t)(((uint32_t)pos * 4095u) / (N > 1 ? (N - 1u) : 1u));
        DAC_MEM_WR(i, data_12bit);
    }
}

void DAC_Triang(int N) {
    uint16_t mitad = N / 2u;
    if (mitad == 0u) mitad = 1u;

    for (uint16_t i = 0; i < SAMPLES; i++) {
        uint16_t pos = i % N;
        uint16_t data_12bit;
        if (pos < mitad) {
            data_12bit = (uint16_t)(((uint32_t)pos * 4095u) / mitad);
        } else {
            uint16_t bajada = N - pos;
            data_12bit = (uint16_t)(((uint32_t)bajada * 4095u) / mitad);
        }
        DAC_MEM_WR(i, data_12bit);
    }
}

void DAC_Sine_Wave(int N){
    for(uint16_t i = 0; i < SAMPLES; i++){
    	uint16_t pos = i % N;
        float sin_val = sinf((2.0f * PI * (float)pos) / (float)(N));
        uint16_t data_12bit = (uint16_t)ceilf(2047.5f + (2047.5f * sin_val));

        DAC_MEM_WR(i, data_12bit);
    }
}

void DAC_Noise(int N) {
    for (uint16_t i = 0; i < SAMPLES; i++) {
        uint16_t pos = i % N;
        float theta = (2.0f * PI * (float)pos) / (float)N;

        // 1. Fundamental + deformación estructural (2º y 3º armónico -> onda asimétrica y achatada)
        float fundamental = sinf(theta);
        float deformacion = 0.28f * sinf(2.0f * theta + 0.4f)   // Asimetría en crestas/valles
                          + 0.20f * cosf(3.0f * theta);         // Achatamiento / doble joroba

        // 2. Rizado de alta frecuencia (7º y 13º armónico) + ruido determinista
        float rizado_hf = 0.22f * sinf(7.0f * theta)
                        + 0.15f * sinf(13.0f * theta);

        uint32_t hash = (i * 1664525u + 1013904223u);
        float ruido = (((float)(hash >> 16) / 32767.5f) - 1.0f) * 0.12f;

        // Combinación normalizada dentro de [-1.0, 1.0] con saturación suave en crestas
        float y = (fundamental + deformacion + rizado_hf + ruido) / 1.55f;
        if (y > 0.92f)  y = 0.92f + 0.08f * tanhf((y - 0.92f) * 5.0f); // Compresión de pico
        if (y < -1.0f)  y = -1.0f;
        if (y > 1.0f)   y = 1.0f;

        uint16_t data_12bit = (uint16_t)roundf(2047.5f * (y + 1.0f));
        DAC_MEM_WR(i, data_12bit);
    }
}

void DAC_START(void){

    DAC_reg3_set_bit(1); // START_ENABLE
    for (uint8_t i = 0; i < 20; ++i) {};
    DAC_reg3_set_bit(0); // START
    for (uint8_t i = 0; i < 20; ++i) {};
    DAC_reg3_clear_bit(0);
}

void DAC_STOP(void){
	// Apagamos el DAC
	DAC_reg3_clear_bit(1);
	DAC_reg3_clear_bit(0);

}

void DAC_Wave_Form (int freq, int wave_form,int fir_enable){

	DAC_STOP();

	if (freq <= 84) freq = 84;

	    // Calcular N: número de muestras por ciclo para lograr 'freq' Hz
	    uint32_t calc_N = (uint32_t)roundf((float)DAC_FS_HZ / (float)freq);
	    if (calc_N < 4u)       calc_N = 4u;
	    if (calc_N > SAMPLES)  calc_N = SAMPLES;
	    uint16_t N = (uint16_t)calc_N;

	switch(wave_form){

	case 0:
		DAC_Sine_Wave(N);
		xil_printf("Wave updated: Sine Wave (f = %d).\r\n",freq);
		break;
	case 1:
		DAC_Triang(N);
		xil_printf("Wave updated: Triangular Wave (f = %d).\r\n",freq);

		break;
	case 2:
		DAC_Ramp(N);
		xil_printf("Wave updated: Ramp Wave (f = %d).\r\n",freq);
		break;
	case 3:
		DAC_Noise(N);
		xil_printf("Wave updated: Noisy Sine Wave (f = %d).\r\n",freq);
		break;
	}
	xil_printf("Wave updated");
	//if(fir_enable == 1){
		// Registro asignado del FIR
	//}
	// Encender el DAC
	DAC_START();
}


void DAC_reg3_set_bit(uint32_t bit) {

	u32 dac_reg3 = DAC_CTRL_mReadReg(BASE_ADDR_DAC,DAC_REG3_OFFSET);
	dac_reg3 |= (1u << bit);
    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_REG3_OFFSET, dac_reg3);
}

void DAC_reg3_clear_bit(uint32_t bit) {

	u32 dac_reg3 =  DAC_CTRL_mReadReg(BASE_ADDR_DAC,DAC_REG3_OFFSET);
	dac_reg3 &= ~(1u << bit);
    DAC_CTRL_mWriteReg(BASE_ADDR_DAC, DAC_REG3_OFFSET, dac_reg3);
}
/*******************************************************************
 ***************************  ADC  *********************************
 *******************************************************************/
void ADC_START(void){
    ADC_CTRL_mWriteReg(BASE_ADDR_ADC, ADC_START_REG, 1);
}

uint8_t ADC_DRDY(void){
    int32_t data = ADC_CTRL_mReadReg(BASE_ADDR_ADC, ADC_DRDY_REG);
    return (uint8_t)(data & 0x0001);
}

uint8_t ADC_CS(void){
    int32_t data = ADC_CTRL_mReadReg(BASE_ADDR_ADC, ADC_CS_REG);
    return (uint8_t)(data & 0x0001);
}

uint16_t ADC_DATA_CONV(void){
    int32_t data = ADC_CTRL_mReadReg(BASE_ADDR_ADC, ADC_DATA_CONV_REG);
    return (uint16_t)(data & 0x0FFF);
}

void ADC_STOP(void) {
    ADC_CTRL_mWriteReg(BASE_ADDR_ADC, ADC_START_REG, 0);
}

/*******************************************************************
 *************************   HW_PROCESS   **************************
 *******************************************************************/
void PROCESS_HW_DATA_IN(uint16_t data){
    PROCESSING_HW_mWriteReg(BASE_ADDR_HWPROC, PROC_DATA_IN, (uint32_t)(data & 0x0FFF));
}

uint16_t PROCESS_MAV(void){
    int32_t data = PROCESSING_HW_mReadReg(BASE_ADDR_HWPROC, PROC_MAV);
    return (uint16_t)(data & 0x0FFF);
}

float PROCESS_Nf(void){
    int32_t data = PROCESSING_HW_mReadReg(BASE_ADDR_HWPROC, PROC_Nf);
    float f_in = (100000000.0f / ((float)data));
    return f_in;
}

uint16_t PROCESS_FIR(void){
    int32_t data = PROCESSING_HW_mReadReg(BASE_ADDR_HWPROC, PROC_FIR);
    int16_t fir_signed = (int16_t)((data & 0x0FFF) << 4) >> 4; // Rango real: -2048 a +2047
    return (uint16_t)(fir_signed+2048);
}
