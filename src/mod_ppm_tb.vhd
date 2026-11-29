-------------------------------------------------------------------------------
--  Module   : mod_ppm_tb.vhd
--
--  Description:
--     Testbench de mod_ppm. Simula la FIFO con un arreglo de bytes. El
--     resultado se revisa en las formas de onda.
--
--     Para que la simulacion sea corta se usan valores chicos:
--       al principio : ranura = 4 ciclos, 4 ranuras, sync = 2 ciclos
--       a los 840 ns : ranura = 6 ciclos,            sync = 3 ciclos
--
--     Simular 1600 ns.
-------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity mod_ppm_tb is
end;

architecture mod_ppm_tb_arq of mod_ppm_tb is

    -- Declaracion del componente a probar
    component mod_ppm is
        port(
            clk_i: in std_logic;  --clk de entrada
            rst_i: in std_logic;  -- señal de reset
            en_i: in std_logic;  --señal de enable
            cfg_slot_i: in std_logic_vector(15 downto 0); --registro de la cantidad de ciclos por ranura
            cfg_nslots_i: in std_logic_vector(8 downto 0); -- registro de la cantidad de ranuras
            cfg_wsync_i: in std_logic_vector(15 downto 0); -- registro de la cantidad de ciclos del ancho del pulso de sincronizacion
            fifo_data_i: in std_logic_vector(7 downto 0); -- registro con el byte que proviene de la FIFO para modular
            fifo_empty_i: in std_logic; -- bit que indica si la FIFO esta vacia
            fifo_rd_o: out std_logic; -- bit que le indica a la FIFO si se tomó el byte para que mueva su puntero al siguiente
            ppm_o: out std_logic; -- salida modulada
            sync_o: out std_logic -- salida de sincronizacion
        );
    end component;

    -- Declaracion de señales de prueba
    signal clk_tb: std_logic := '0';
    signal rst_tb: std_logic := '1'; -- arranca en reset para iniciar todo en cero
    signal en_tb: std_logic := '0'; -- arranco deshabilitado
    signal cfg_slot_tb: std_logic_vector(15 downto 0);
    signal cfg_nslots_tb: std_logic_vector(8 downto 0);
    signal cfg_wsync_tb: std_logic_vector(15 downto 0);
    signal fifo_data_tb: std_logic_vector(7 downto 0);
    signal fifo_empty_tb: std_logic;
    signal fifo_rd_tb: std_logic;
    signal ppm_tb: std_logic;
    signal sync_tb: std_logic;

    -- FIFO simulada: 5 bytes cargados de antemano y un puntero de lectura
    type bytes_t is array (0 to 4) of integer; -- un arreglo de 5 bytes que son numeros enteros
    constant MENSAJE: bytes_t := (2, 0, 3, 1, 2);
    signal rd_ptr: integer := 0; -- punteor que se va moviendo luego de leer y tomar un byte.

begin

    clk_tb <= not clk_tb after 5 ns; -- periodo de 10 ns
    rst_tb <= '0' after 30 ns;
    -- se habilita a los 130 ns y se deshabilita a los 1460 ns
    en_tb <= '1' after 130 ns, '0' after 1460 ns;

    -- configuracion: a los 840 ns cambian el ancho de ranura y el del sync
    cfg_slot_tb <= x"0004", x"0006" after 840 ns;
    cfg_nslots_tb <= "000000100"; -- 4 ranuras
    cfg_wsync_tb <= x"0002", x"0003" after 840 ns;

    -- la FIFO muestra el byte al que apunta rd_ptr
    fifo_empty_tb <= '1' when rd_ptr = 5 else '0';
    fifo_data_tb <= x"00" when rd_ptr = 5 else
                    std_logic_vector(to_unsigned(MENSAJE(rd_ptr), 8));

    -- y avanza el puntero con cada pulso de lectura
    process(clk_tb)
    begin
        if rising_edge(clk_tb) then
            if fifo_rd_tb = '1' then
                rd_ptr <= rd_ptr + 1;
            end if;
        end if;
    end process;

    DUT: mod_ppm
        port map(
            clk_i => clk_tb,
            rst_i => rst_tb,
            en_i => en_tb,
            cfg_slot_i => cfg_slot_tb,
            cfg_nslots_i => cfg_nslots_tb,
            cfg_wsync_i => cfg_wsync_tb,
            fifo_data_i => fifo_data_tb,
            fifo_empty_i => fifo_empty_tb,
            fifo_rd_o => fifo_rd_tb,
            ppm_o => ppm_tb,
            sync_o => sync_tb
        );

end;
