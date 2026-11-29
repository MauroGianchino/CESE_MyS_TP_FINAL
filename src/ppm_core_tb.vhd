-------------------------------------------------------------------------------
--  Module   : ppm_core_tb.vhd
--
--  Description:
--     Testbench de ppm_core. Carga la palabra HOLA en la FIFO y habilita el
--     modulador. El resultado se revisa en las formas de onda.
--
--     Para que la simulacion sea corta se usan ranuras de 4 ciclos (en la
--     placa seran de 1250). Las 256 ranuras son las reales.
--
--     Simular 60 us.
-------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity ppm_core_tb is
end;

architecture ppm_core_tb_arq of ppm_core_tb is

    -- Declaracion del componente a probar
    component ppm_core is
        port(
            clk_core_i: in std_logic;
            rst_core_i: in std_logic;
            en_core_i: in std_logic;
            cfg_slot_core_i: in std_logic_vector(15 downto 0);
            cfg_nslots_core_i: in std_logic_vector(8 downto 0);
            cfg_wsync_core_i: in std_logic_vector(15 downto 0);
            wr_core_i: in std_logic;
            wr_data_core_i: in std_logic_vector(7 downto 0);
            full_core_o: out std_logic;
            empty_core_o: out std_logic;
            ppm_core_o: out std_logic;
            sync_core_o: out std_logic
        );
    end component;

    -- Declaracion de senales de prueba
    signal clk_tb: std_logic := '0';
    signal rst_tb: std_logic := '1';
    signal en_tb: std_logic := '0';
    signal cfg_slot_tb: std_logic_vector(15 downto 0);
    signal cfg_nslots_tb: std_logic_vector(8 downto 0);
    signal cfg_wsync_tb: std_logic_vector(15 downto 0);
    signal wr_tb: std_logic := '0';
    signal wr_data_tb: std_logic_vector(7 downto 0) := x"00";
    signal full_tb: std_logic;
    signal empty_tb: std_logic;
    signal ppm_tb: std_logic;
    signal sync_tb: std_logic;

begin

    clk_tb <= not clk_tb after 5 ns; -- periodo de 10 ns
    rst_tb <= '0' after 20 ns;

    -- configuracion
    cfg_slot_tb <= x"0004";        -- 4 ciclos por ranura
    cfg_nslots_tb <= "100000000";  -- 256 ranuras
    cfg_wsync_tb <= x"0002";       -- 2 ciclos de sync

    -- se cargan los 4 bytes en la FIFO, uno por ciclo
    wr_tb <= '1' after 30 ns, '0' after 70 ns;
    wr_data_tb <= x"48" after 30 ns,  -- H
                  x"4F" after 40 ns,  -- O
                  x"4C" after 50 ns,  -- L
                  x"41" after 60 ns;  -- A

    -- con el mensaje ya cargado se habilita el modulador
    en_tb <= '1' after 100 ns;

    DUT: ppm_core
        port map(
            clk_core_i => clk_tb,
            rst_core_i => rst_tb,
            en_core_i => en_tb,
            cfg_slot_core_i => cfg_slot_tb,
            cfg_nslots_core_i => cfg_nslots_tb,
            cfg_wsync_core_i => cfg_wsync_tb,
            wr_core_i => wr_tb,
            wr_data_core_i => wr_data_tb,
            full_core_o => full_tb,
            empty_core_o => empty_tb,
            ppm_core_o => ppm_tb,
            sync_core_o => sync_tb
        );

end;
