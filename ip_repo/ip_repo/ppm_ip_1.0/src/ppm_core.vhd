library IEEE;
use IEEE.std_logic_1164.all;

-- Declaracion de identidad

entity ppm_core is
	port(
		-- ENTRADAS
		-- reloj y reset, compartidos por la FIFO y el modulador
		clk_core_i: in std_logic; --clock
		rst_core_i: in std_logic; --señal de reset, activa en alto
		-- control del modulador, viene de los registros del IP
		en_core_i: in std_logic; --habilita el modulador
		-- configuracion del modulador, viene de los registros del IP
		cfg_slot_core_i: in std_logic_vector(15 downto 0); --ancho de cada ranura expresado en ciclos de clock. Maximo 65535
		cfg_nslots_core_i: in std_logic_vector(8 downto 0); --cantidad de ranuras dentro de la trama. Maximo 256
		cfg_wsync_core_i: in std_logic_vector(15 downto 0); --ciclos de clock que dura sync_o en 1 al comienzo de cada trama. Maximo 65535
		-- escritura en la FIFO, viene de la PS
		wr_core_i: in std_logic; --orden de escritura (pulso de un ciclo): guardar el byte que esta en wr_data_i
		wr_data_core_i: in std_logic_vector(7 downto 0); --byte a guardar en la FIFO

		-- SALIDAS
		-- estado de la FIFO, lo lee la PS
		full_core_o: out std_logic; --1 = la FIFO esta llena, no se puede escribir. Para la PS
		empty_core_o: out std_logic; --1 = la FIFO no tiene bytes.
		-- salidas del modulador
		ppm_core_o: out std_logic; --pin de salida con la modulacion ppm
		sync_core_o: out std_logic --pin que indica comienzo de trama, es para sincronizar
	);
end;

architecture ppm_core_arq of ppm_core is

    component mod_ppm is
		port(
			-- reloj y reset
			clk_i: in std_logic; --clock
			rst_i: in std_logic; --señal de reset, activa en alto
			-- control
			en_i: in std_logic; --habilita el modulador
			-- configuracion (vienen de los registros)
			cfg_slot_i: in std_logic_vector(15 downto 0); --ancho de cada ranura expresado en ciclos de clock. Maximo 65535
			cfg_nslots_i: in std_logic_vector(8 downto 0); --cantidad de ranuras dentro de la trama. Maximo 256
			cfg_wsync_i: in std_logic_vector(15 downto 0); --ciclos de clock que dura sync_o en 1 al comienzo de cada trama. Maximo 65535
			-- interfaz con la FIFO
			fifo_data_i: in std_logic_vector(7 downto 0); --byte que proviene de la FIFO
			fifo_empty_i: in std_logic; --1 = la FIFO no tiene bytes
			fifo_rd_o: out std_logic; --pulso de un ciclo: ya tome el byte, avanzar al siguiente
			-- salidas PPM
			ppm_o: out std_logic; --pin de salida con la modulacion ppm
			sync_o: out std_logic -- pin que indica comienzo de trama, es para sincronizar
		);
    end component;

    component fifo is
		port(
			-- ENTRADAS
			-- reloj y reset
			clk_i: in std_logic; --clock
			rst_i: in std_logic; --señal de reset, activa en alto
			-- lado de escritura, esto interactua con la futura PS
			wr_i: in std_logic; -- aviso de que la PS va a escribir un byte en la FIFO
			wr_data_i: in std_logic_vector(7 downto 0); --byte a guardar, proviene de la PS
			-- lado de lectura, esto interactua con el modulador
			rd_i: in std_logic; --orden de lectura (pulso de un ciclo): ya se tomo el byte, avanzar al siguiente
	
			-- SALIDAS
			-- lado de escritura, esto interactua con la futura PS
			full_o: out std_logic; --1 = la FIFO esta llena, no se puede escribir
			-- lado de lectura, esto interactua con el modulador
			rd_data_o: out std_logic_vector(7 downto 0); --byte que esta al frente de la FIFO
			empty_o: out std_logic --1 = la FIFO no tiene bytes
		);
    end component;

	signal data : std_logic_vector(7 downto 0); --byte que pasa de la FIFO al modulador ppm

	signal empty : std_logic; -- nivel que indica si la fifo esta vacia al modulaor

	signal rdy : std_logic; -- nivel que indica a la FIFO desde el modulador que se quiere leer un byte

begin

	mod_ppm_i0: mod_ppm
	    port map(
			clk_i => clk_core_i, --clock
			rst_i => rst_core_i, --señal de reset
			en_i => en_core_i, --habilita el modulador
	        ppm_o => ppm_core_o, --pin de salida con la modulacion ppm
			sync_o => sync_core_o, --pin que indica comienzo de trama
			cfg_slot_i => cfg_slot_core_i, --ciclos de clock por ranura
			cfg_nslots_i => cfg_nslots_core_i, --cantidad de ranuras de la trama
			cfg_wsync_i => cfg_wsync_core_i, --ciclos de clock que dura sync_o en 1
			fifo_data_i => data, --byte que viene desde la FIFO
			fifo_empty_i => empty, --aviso de la FIFO de que esta vacia
			fifo_rd_o => rdy --le aviso a la FIFO que ya tome el byte
			

	    );

	
	fifo_i0: fifo
	    port map(
	        clk_i => clk_core_i, --clock
       	 	wr_i => wr_core_i, --orden de escritura que viene de la PS
       		empty_o => empty, --aviso hacia el modulador de que la FIFO esta vacia
			rst_i => rst_core_i, --señal de reset
			wr_data_i => wr_data_core_i, --byte a guardar que viene de la PS
			full_o => full_core_o, --aviso hacia la PS de que la FIFO esta llena
			rd_i => rdy, --el modulador me avisa que ya tomo el byte
			rd_data_o => data --byte que le entrego al modulador

	    );

	empty_core_o <= empty; --aviso hacia la PS de que la FIFO esta vacia

end;
