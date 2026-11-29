library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

-- Declaracion de identidad

entity fifo is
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
end;

architecture fifo_arq of fifo is

	-- posiciones de memoria
	type memory_t is array (0 to 15) of std_logic_vector(7 downto 0);
	signal fifo_memory : memory_t;

	-- punteros de posicion en la memoria
	signal wr_ptr: unsigned(3 downto 0);  -- puntero de posicionamiento para escritura de un byte desde la PS
	signal rd_ptr: unsigned(3 downto 0); -- puntero de posicionamiento para lectura del modulador

	-- contador
	signal counter: unsigned(4 downto 0); -- contador de 5 bits para contar cuantos bytes hay escritos en la memoria que no fueron leidos

	begin
	-- defino las tres salidas
	full_o <= '1' when counter = 16 else '0'; -- la fifo esta llena cuanto el counter es 16
	empty_o <= '1' when counter = 0 else '0'; -- la fifo esta vacia cuando el counter es 0
	rd_data_o <= fifo_memory(to_integer(rd_ptr)); -- el byte que entrega la fifo al demodulador esta definido por el que apunte el puntero rd_ptr del arreglo de 16 bytes.

	process(clk_i)
	begin
		if rising_edge(clk_i) then 
			if rst_i = '1' then -- miro el rst 
				rd_ptr <= "0000"; -- reinicio el puntero de lectura
				wr_ptr <= "0000"; -- reinicio el puntero de escritura
				counter <= "00000"; -- reinicio el contador
				fifo_memory <= (others => (others => '0')); -- borro la memoria
			else
				--bloque de escritura
				if wr_i = '1' and counter < 16 then
					fifo_memory(to_integer(wr_ptr)) <= wr_data_i; -- escribo en la memoria el byte entrante
					wr_ptr <= wr_ptr + 1; -- avanzo en 1 el puntero de escritura
				end if;

				-- bloque lectura
				if rd_i = '1' and counter > 0 then
					rd_ptr <= rd_ptr + 1; -- avanzo en 1 el puntero de lectura
				end if;

				--bloque de counter
				if (wr_i = '1' and counter < 16) and not (rd_i = '1' and counter > 0) then
					counter <= counter + 1;
				else 
					if not (wr_i = '1' and counter < 16) and (rd_i = '1' and counter > 0) then
						counter <= counter - 1;
					end if;
				end if;
			end if;
		end if;
	end process;
					
					
				
end;