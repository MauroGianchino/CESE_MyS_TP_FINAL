#include "xparameters.h"
#include "ppm_ip.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "sleep.h"
#include <stdio.h>
#include <string.h>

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

	char comando[16];
	int numero;
	int leidos;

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
		xil_printf("\r\nEsperando linea...\r\n");
		buffer_size = 0;

		while (1)
		{
			c = inbyte();
			if(c == '\n' || c == '\r')
			{
				break;
			}
			else if(c == '\b' || c == 127) // Backspace: descarto el ultimo caracter
			{
				if(buffer_size > 0)
				{
					buffer_size--;
					xil_printf("\b \b"); // lo borro tambien en la terminal
				}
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

		if( line[0] == '/')
		{
			leidos = sscanf(line, "/%15s %d", comando, &numero);
			if(leidos == 1 && strcmp(comando,"info") == 0) // comando sin numero
			{
				xil_printf("\r\nslot: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_SLOT));
				xil_printf("nslots: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_NSLOTS));
				xil_printf("wsync: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_WSYNC));
			}
			else if(leidos == 2)
			{

				if(strcmp(comando,"slot") == 0)
				{
					if(numero > 0 && numero <= 65535)
					{
						PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_SLOT, numero);
						xil_printf("\r\nValor actualizado\r\n");
					}
					else
					{
						xil_printf("\r\nValor invalido\r\n");
					}
				}
				else if(strcmp(comando,"nslots") == 0)
				{
					if(numero > 0 && numero <= 256)
					{
						PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_NSLOTS, numero);
						xil_printf("\r\nValor actualizado\r\n");
					}
					else
					{
						xil_printf("\r\nValor invalido\r\n");
					}

				}
				else if(strcmp(comando,"wsync") == 0)
				{
					if(numero > 0 && numero <= 65535)
					{
						PPM_IP_mWriteReg(BASE_ADDR, REG_CFG_WSYNC, numero);
						xil_printf("\r\nValor actualizado\r\n");
					}
					else
					{
						xil_printf("\r\nValor invalido\r\n");
					}

				}
				else
				{
					xil_printf("\r\nComando desconocido\r\n");
				}
			}
			else
			{
				xil_printf("\r\nComando invalido\r\n");
			}
		}
		else
		{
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
		}




	};
	while(1)
	{


	};


	return 0;
}


