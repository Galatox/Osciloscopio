----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 19.11.2026 15:08:17
-- Design Name: 
-- Module Name: SHIFT_REGISTER_NORMAL_TB - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity SHIFT_REGISTER_NORMAL_TB is
--  Port ( );
end SHIFT_REGISTER_NORMAL_TB;

architecture Behavioral of SHIFT_REGISTER_NORMAL_tb is

    constant N_BITS_TB : integer := 12;

    component SHIFT_REGISTER_NORMAL is
        Generic (
            N_BITS : integer := 12
        );
        Port (
            clk20    : in  STD_LOGIC;
            nRST     : in  STD_LOGIC;
            DATA_IN  : in  STD_LOGIC_VECTOR(N_BITS-1 downto 0);
            DATA_OUT : out STD_LOGIC_VECTOR(N_BITS-1 downto 0)
        );
    end component;

    signal clk20    : STD_LOGIC := '0';
    signal nRST     : STD_LOGIC := '0';
    signal DATA_IN  : STD_LOGIC_VECTOR(N_BITS_TB-1 downto 0) := (others => '0');
    signal DATA_OUT : STD_LOGIC_VECTOR(N_BITS_TB-1 downto 0);

    constant CLK_PERIOD : time := 50 ns; -- 20 MHz

begin

    uut: SHIFT_REGISTER_NORMAL
        generic map (
            N_BITS => N_BITS_TB
        )
        port map (
            clk20    => clk20,
            nRST     => nRST,
            DATA_IN  => DATA_IN,
            DATA_OUT => DATA_OUT
        );

    clk_process : process
    begin
        clk20 <= '0';
        wait for CLK_PERIOD / 2;
        clk20 <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc: process
    begin
        -- 1. Reset inicial activo en bajo
        nRST    <= '0';
        DATA_IN <= (others => '0');
        wait for 100 ns;

        -- Liberar reset
        wait until falling_edge(clk20);
        nRST <= '1';
        wait for CLK_PERIOD;

        -- 2. Inyección de palabras de 12 bits en cada ciclo de clk20
        wait until falling_edge(clk20);
        DATA_IN <= x"ABC";

        wait until falling_edge(clk20);
        DATA_IN <= x"123";

        wait until falling_edge(clk20);
        DATA_IN <= x"7FF";

        wait until falling_edge(clk20);
        DATA_IN <= x"FFF";

        wait until falling_edge(clk20);
        DATA_IN <= (others => '0');

        -- 3. Espera final
        wait for CLK_PERIOD * 5;
        wait;
    end process;

end Behavioral;
