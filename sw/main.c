#include "xparameters.h"
#include "ppm_ip.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "sleep.h"
#include <stdio.h>
#include <string.h>

#define BASE_ADDR XPAR_PPM_IP_0_S_AXI_BASEADDR // direccion base del IP
#define REG_DATO 0x00 // byte a transmitir, entra a la FIFO
#define REG_ESTADO 0x04 // estado de la FIFO (solo lectura)
#define REG_CONTROL 0x08 // bit 0: habilita el modulador
#define REG_CFG_SLOT 0x0C // duracion del slot en ciclos de 8 ns
#define REG_CFG_NSLOTS 0x10 // cantidad de slots por trama
#define REG_CFG_WSYNC 0x14 // ancho del pulso de sync en ciclos
#define EMPTY_FIFO_MASK 0x0001 // bit 0 de ESTADO: FIFO vacia
#define FULL_FIFO_MASK 0x0002 // bit 1 de ESTADO: FIFO llena

#define SLOT_DEFAULT 1250 // 10 us
#define NSLOT_DEFAULT 256 // un slot por cada valor del byte
#define WSYNC_DEFAULT 125 // 1 us




int main()
{
	//declaracion de variables

	uint32_t readRegister; // valor leido de ESTADO
	uint32_t buffer_size,i; // largo de la linea e indice
	char c; // caracter recibido
	char line[64]; // linea recibida

	char comando[16]; // nombre del comando
	int numero; // valor del comando
	int leidos; // datos que pudo leer sscanf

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



	// bucle principal: leo una linea y la proceso
	while(1)
	{
		xil_printf("\r\nEsperando linea...\r\n");
		buffer_size = 0;

		// leo caracter por caracter hasta el Enter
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
			else if (buffer_size < 63) // guardo y muestro, dejo lugar para el fin de string
			{
				xil_printf("%c", c);
				line[buffer_size] = c;
				buffer_size++;
			}

		}
		line[buffer_size] = '\0';
		xil_printf("\r\nRecibido: %s\r\n", line);

		if( line[0] == '/') // si empieza con / es un comando
		{
			leidos = sscanf(line, "/%15s %d", comando, &numero); // separo nombre y numero
			if(leidos == 1 && strcmp(comando,"info") == 0) // comando sin numero
			{
				xil_printf("\r\nslot: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_SLOT));
				xil_printf("nslots: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_NSLOTS));
				xil_printf("wsync: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CFG_WSYNC));
				xil_printf("enable: %d\r\n", PPM_IP_mReadReg(BASE_ADDR, REG_CONTROL));
			}
			else if(leidos == 2) // comandos con numero
			{

				if(strcmp(comando,"slot") == 0) // duracion del slot, 16 bits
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
				else if(strcmp(comando,"nslots") == 0) // slots por trama, maximo 256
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
				else if(strcmp(comando,"wsync") == 0) // ancho del sync, 16 bits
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
				else if(strcmp(comando,"enable") == 0) // prendo o apago el modulador
				{
					if(numero == 0 || numero == 1) // aca el 0 es valido
					{
						PPM_IP_mWriteReg(BASE_ADDR, REG_CONTROL, numero);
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

				// con el modulador apagado nadie vacia la FIFO: no espero, descarto el resto
				if((readRegister & FULL_FIFO_MASK) && PPM_IP_mReadReg(BASE_ADDR, REG_CONTROL) == 0)
				{
					xil_printf("FIFO llena y modulador deshabilitado, descarto el resto\r\n");
					break;
				}

				if(readRegister & FULL_FIFO_MASK) // si esta llena, aviso una sola vez
				{
					xil_printf("FIFO llena, esperando lugar (byte %d)\r\n", i);
				}

				while(readRegister & FULL_FIFO_MASK) // mientras esta llena, espero
				{
					usleep(1000);
					readRegister = PPM_IP_mReadReg(BASE_ADDR, REG_ESTADO); // vuelvo a leer el estado
				}

				PPM_IP_mWriteReg(BASE_ADDR, REG_DATO, line[i]); // escribo el byte en la FIFO
			}

			xil_printf("Mensaje cargado\r\n");
		}




	};
	while(1)
	{


	};


	return 0;
}


