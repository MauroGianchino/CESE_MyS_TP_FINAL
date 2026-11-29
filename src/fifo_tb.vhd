-------------------------------------------------------------------------------
--  Module   : fifo_tb.vhd
--
--  Description:
--     Testbench de la FIFO. El resultado se revisa en las formas de onda.
--
--     Simular 650 ns.
-------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity fifo_tb is
end;

architecture fifo_tb_arq of fifo_tb is

    -- Declaracion del componente a probar
    component fifo is
        port(
            clk_i: in std_logic;
            rst_i: in std_logic;
            wr_i: in std_logic;
            wr_data_i: in std_logic_vector(7 downto 0);
            rd_i: in std_logic;
            full_o: out std_logic;
            rd_data_o: out std_logic_vector(7 downto 0);
            empty_o: out std_logic
        );
    end component;

    -- Declaracion de senales de prueba
    signal clk_tb: std_logic := '0';
    signal rst_tb: std_logic := '1';
    signal wr_tb: std_logic := '0';
    signal wr_data_tb: std_logic_vector(7 downto 0) := x"00";
    signal rd_tb: std_logic := '0';
    signal full_tb: std_logic;
    signal rd_data_tb: std_logic_vector(7 downto 0);
    signal empty_tb: std_logic;

begin

    clk_tb <= not clk_tb after 5 ns; -- periodo de 10 ns
    rst_tb <= '0' after 20 ns;

    -- orden de escritura
    wr_tb <= '1' after 30 ns,  '0' after 60 ns,   -- escribo H, O, L
             '1' after 120 ns, '0' after 130 ns,  -- junto con una lectura
             '1' after 190 ns, '0' after 200 ns,  -- junto con una lectura, estando vacia
             '1' after 220 ns, '0' after 390 ns,  -- escribo hasta llenarla y sigo
             '1' after 410 ns, '0' after 420 ns;  -- junto con una lectura, estando llena

    -- byte a escribir
    wr_data_tb <= x"48" after 30 ns,   -- H
                  x"4F" after 40 ns,   -- O
                  x"4C" after 50 ns,   -- L
                  x"41" after 120 ns,  -- A
                  x"5A" after 190 ns,  -- Z
                  x"55" after 220 ns,  -- relleno
                  x"EE" after 370 ns;  -- llega con la FIFO llena: no se tiene que guardar

    -- orden de lectura
    rd_tb <= '1' after 80 ns,  '0' after 100 ns,  -- leo dos bytes
             '1' after 120 ns, '0' after 130 ns,  -- junto con una escritura
             '1' after 150 ns, '0' after 170 ns,  -- vacio la FIFO y leo una vez de mas
             '1' after 190 ns, '0' after 200 ns,  -- junto con una escritura, estando vacia
             '1' after 410 ns, '0' after 420 ns,  -- junto con una escritura, estando llena
             '1' after 440 ns, '0' after 620 ns;  -- vacio la FIFO y sigo leyendo

    DUT: fifo
        port map(
            clk_i => clk_tb,
            rst_i => rst_tb,
            wr_i => wr_tb,
            wr_data_i => wr_data_tb,
            rd_i => rd_tb,
            full_o => full_tb,
            rd_data_o => rd_data_tb,
            empty_o => empty_tb
        );

end;
