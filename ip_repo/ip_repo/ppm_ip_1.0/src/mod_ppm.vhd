-------------------------------------------------------------------------------
--  Module   : mod_ppm.vhd
--
--  Description:
--     Modulador PPM. Toma bytes (0 a 255) de una FIFO y genera una trama
--     periodica de cfg_nslots_i ranuras de cfg_slot_i ciclos cada una.
--     ppm_o vale '1' durante la ranura cuyo numero es igual al byte tomado
--     (ancho de pulso w = ranura).
--     Cada byte genera un unico pulso: si al terminar una trama la FIFO esta
--     vacia, la trama siguiente va vacia (sin pulso). Al tomar un byte, avisa
--     con un pulso de un ciclo en fifo_rd_o.
--     sync_o sube al comienzo de cada trama (haya pulso o no) y se mantiene
--     en '1' durante cfg_wsync_i ciclos de clock. Sirve de referencia de tiempo.
--     Con en_i = '0' no toma bytes y las salidas quedan en '0'. La
--     configuracion se actualiza solo entre tramas.
--
--  Parameters viejos:
--     CYCLES_PER_SLOT : ciclos de clock por ranura (10 us a 125 MHz = 1250)
--     NUM_SLOTS       : una ranura por cada valor de byte = 256
--     W_SYNC          : ciclos de clock que dura sync_o en '1' (1 us a 125 MHz = 125)

-- se reemplazan por registros ya que van a ser modificados en ejecucion 
--  signal cycle_reg: unsigned(15 downto 0); -- ciclos de clock por ranura
--  signal num_slots_reg: unsigned(8 downto 0); -- cantidad de ranuras de la trama
--  signal wsync_reg: unsigned(15 downto 0); -- ciclos de clock que dura sync_o en 1

-------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

-- Declaracion de identidad

entity mod_ppm is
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
end;

architecture mod_ppm_arq of mod_ppm is

    -- valores que tenian los generic (clock de 125 MHz):
    --   CYCLES_PER_SLOT = 1250, NUM_SLOTS = 256, W_SYNC = 125

    --contadores
    signal cycle_count: unsigned(15 downto 0); --cuenta la cantidad de ciclos que dura una ranura. Maximo 65535
    signal window_count: unsigned(8 downto 0); -- cuenta la cantidad de ranuras dentro del período del pulso.
    -- copia de la configuracion, se actualiza solo entre tramas. Van a tomar los valores de los puertos y los mantiene.
    signal cycle_reg: unsigned(15 downto 0); -- ciclos de clock por ranura
    signal num_slots_reg: unsigned(8 downto 0); -- cantidad de ranuras de la trama
    signal wsync_reg: unsigned(15 downto 0); -- ciclos de clock que dura sync_o en 1
    -- senales de proceso de byte
    signal compare_byte: std_logic_vector(7 downto 0); -- registro que tiene el byte que voy a comparar su valor con el contador de ranuras
    signal empty_msg: std_logic; -- flag de trama vacia: 1 = sin mensaje, 0 = la trama lleva un pulso

    begin
    process(clk_i) --process dedicado a los contadores
    begin
        if rising_edge(clk_i) then
            
            if rst_i = '1' or en_i = '0' then -- miro el rst o el enable.
                cycle_count <= "0000000000000000";    -- todos los bits en 0
                window_count<= "000000000"; --si es 1, reinicio el contador de ventanas
                cycle_reg <= unsigned(cfg_slot_i); --le copio el valor del puerto para que no este vacio.
                num_slots_reg <= unsigned(cfg_nslots_i);
                wsync_reg <= unsigned(cfg_wsync_i);
            elsif cycle_count = cycle_reg - 1 then -- termino la ranura
                cycle_count <= "0000000000000000"; -- arranca la ranura siguiente
                if window_count = num_slots_reg - 1 then -- era la ultima ranura: termina la trama
                    window_count<= "000000000"; --reinicio contador de ventana
                    cycle_reg <= unsigned(cfg_slot_i); --al terminar la trama, le vuelvo a cargar el valor del puerto por si se cambio.
                    num_slots_reg <= unsigned(cfg_nslots_i);
                    wsync_reg <= unsigned(cfg_wsync_i);
                else
                    window_count <= window_count + 1; --cuando el contador de ciclos se reinicia, se suma 1 al contador de ventana si no llego al maximo
                end if; 
            else
                cycle_count <= cycle_count + 1; -- sigo contando ciclos dentro de la ranura
            end if;

        end if;
        
    end process;

    process(clk_i) --process dedicado a gestionar la recepcion del byte
    begin
        if rising_edge(clk_i) then
            fifo_rd_o <= '0'; --pongo en bajo siempre el puerto para decirle a la FIFO que no se mueva hasta que tome el byte
            if rst_i = '1' or en_i = '0' then -- miro el rst
                compare_byte <= "00000000"; -- byte a comparar en cero
                empty_msg <= '1'; -- arranca como trama vacia
            else
                if(cycle_count = cycle_reg - 1 and window_count = num_slots_reg - 1) then -- comienzo de trama: ultimo ciclo de la ultima ranura
                    if fifo_empty_i = '0' then -- si la FIFO no esta vacia, tomo el byte para modularlo
                        compare_byte <= fifo_data_i; -- paso el byte desde la FIFO al registro de comparacion
                        empty_msg <= '0'; -- la trama tiene un mensaje
                        fifo_rd_o <= '1';  -- pongo en 1 el puerto para decirle a la FIFO que ya tome el byte y avance al siguiente
                    else
                        empty_msg <= '1'; -- la trama no tiene mensaje
                    end if;
                end if;

            end if;
        end if;
    end process;

    process(clk_i) --process que genera la salida del ppm
    begin
        if rising_edge(clk_i) then
            if rst_i = '1' or en_i = '0' then
                ppm_o <= '0'; -- salida ppm en reposo
                sync_o <= '0'; -- salida sync en reposo
            else
                if (empty_msg = '0' and unsigned(compare_byte) = window_count) then -- pulso si la trama tiene mensaje y la ranura actual es igual al byte
                    ppm_o <= '1';
                else
                    ppm_o <= '0';
                end if;
                if(window_count = 0 and cycle_count < wsync_reg) then -- sync en alto los primeros  wsync_reg ciclos de la trama
                    sync_o <= '1';
                else
                    sync_o <= '0';
                end if;
                    
            end if;
        end if;    
    end process;


end;