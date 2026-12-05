#include "xparameters.h"
#include "ppm_ip.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "sleep.h"

#define BASE_ADDR XPAR_PPM_IP_0_S_AXI_BASEADDR
#define REG_DATO 0x00
#define REG_ESTADO 0x04
#define REG_CONTROL 0x08
#define REG_CFG_SLOT 0x0C
#define REG_CFG_NSLOTS 0x10
#define REG_CFG_WSYNC 0x14
#define EMPTY_FIFO_MASK 0x0001
#define FULL_FIFO_MASK 0x0002

#define SLOT_DEFAULT 1250
#define NSLOT_DEFAULT 256
#define WSYNC_DEFAULT 125

const char mensaje[] = "HOLA MUNDO, ESTA ES UNA FRASE LARGA PPM";




int main()
{
	//declaracion de variables

	uint32_t readRegister;
	uint32_t buffer_size,i;
	char c;
	char line[64];

	//MENSAJE DE INICIO

	xil_printf("-- MODULADOR PPM CON FIFO DE 16 BYTES --\r\n");
	xil_printf("-- MyS - CESE 2026 --\r\n");
	xil_printf("-- ALUMNO: MAURO ARIEL GIANCHINO --\r\n");

	//escribo los registros de configuracion con valores iniciales

	PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_SLOT , SLOT_DEFAULT);
	PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_NSLOTS , NSLOT_DEFAULT);
	PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_WSYNC , WSYNC_DEFAULT);

	//habilito el modulador antes de cargar, para que vaya vaciando la FIFO
	PPM_IP_mWriteReg(BASE_ADDR, REG_CONTROL, 0x0001);



	while(1)
	{
		buffer_size = 0;

		while (1)
		{
			c = inbyte();
			if(c == '\n' || c == '\r')
			{
				break;
			}
			else if (buffer_size < 63)
			{
				xil_printf("%c", c);
				line[buffer_size] = c;
				buffer_size++;

			}

		}
		line[buffer_size] = '\0';
		xil_printf("\r\nRecibido: %s\r\n", line);

		//cargo el mensaje en la FIFO
		for(i = 0; i < buffer_size; i++)
		{
			readRegister = PPM_IP_mReadReg(BASE_ADDR, REG_ESTADO); // leo el registro de estado

			if(readRegister & FULL_FIFO_MASK) // si esta llena, aviso una sola vez
			{
				xil_printf("FIFO llena, esperando lugar (byte %d)\r\n", i);
			}

			while(readRegister & FULL_FIFO_MASK) // mientras esta llena, espero
			{
				usleep(1000);
				readRegister = PPM_IP_mReadReg(BASE_ADDR, REG_ESTADO); // vuelvo a leer el estado
			}

			PPM_IP_mWriteReg(BASE_ADDR, REG_DATO, line[i]);
		}

			xil_printf("Mensaje cargado\r\n");



	};
	while(1)
	{


	};


	return 0;
}


