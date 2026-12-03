----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 15:24:48
-- Design Name: 
-- Module Name: Start_Register - Behavioral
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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity Start_Register is
    Port ( enCNT : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clk : in STD_LOGIC;
           START : out STD_LOGIC);
end Start_Register;

architecture Behavioral of Start_Register is
    signal timer : unsigned(3 downto 0) := (others => '0');
    signal start_reg : std_logic := '0';
    
begin

    process(clk, nRST)
    begin
        if nRST = '0' then
            timer     <= (others => '0');
            start_reg <= '0';
        elsif rising_edge(clk) then
            -- Cuando llega la notificación de muestra completada (DONE)
            if enCNT = '1' then
                start_reg <= '1';
                timer     <= to_unsigned(8, 4); -- Extender el pulso a 8 ciclos a 100 MHz (80 ns)
            elsif timer > 0 then
                timer     <= timer - 1;
                start_reg <= '1'; -- Se mantiene en '1' durante 80 ns (2 ciclos completos de 25 MHz)
            else
                start_reg <= '0'; -- Retorna limpiamente a '0'
            end if;
        end if;
    end process;

    START <= start_reg;

end Behavioral;
