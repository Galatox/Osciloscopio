----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 19:20:46
-- Design Name: 
-- Module Name: RAM - Behavioral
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

entity RAM is
    Generic( addr_width: integer;
             d_width: integer
             );
    Port ( clk100 : in STD_LOGIC;
           WR_EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR(d_width-1 downto 0);
           WR_ADDR : in STD_LOGIC_VECTOR(addr_width-1 downto 0);
           DATA_OUT : out STD_LOGIC_VECTOR(d_width-1 downto 0);
           RD_ADDR : in STD_LOGIC_VECTOR(addr_width-1 downto 0)
           );
end RAM;

architecture logic of RAM is

type memory is array(2**(addr_width-1) downto 0) of  std_logic_vector(d_width-1 downto 0);
signal mem: memory;

begin
    process(clk100)
    begin
        if rising_edge(clk100) then
            if WR_EN = '1' then
                mem(to_integer(unsigned(WR_ADDR))) <= DATA_IN;
            else
                DATA_OUT <= mem(to_integer(unsigned(RD_ADDR)));
            end if;
        end if;
   end process;

end logic;
