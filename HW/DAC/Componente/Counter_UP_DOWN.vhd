----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 15.10.2026 16:31:24
-- Design Name: 
-- Module Name: Counter_UP_DOWN - Behavioral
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
use IEEE.NUMERIC_STD.ALL;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity Counter_UP_DOWN is
    generic (N_BITS: integer := 4;
             TC_LIM:  integer := 9);
             
    Port ( Enable : in STD_LOGIC;
           UP_DOWN : in STD_LOGIC; -- '0' UP
           CLK : in STD_LOGIC;
           RST : in STD_LOGIC;
           TC : out STD_LOGIC;
           Count : out unsigned (N_BITS-1 downto 0));
end Counter_UP_DOWN;

architecture Behavioral of Counter_UP_DOWN is
signal count_reg: unsigned (N_BITS-1 downto 0):= (others => '0');
begin

Counter_up_down: process (rst,clk)
begin 

if rst = '1' then 
    Count_reg <= (others => '0');
    
elsif rising_edge(clk) then

    if ENABLE = '1' then 
--Elección del modo de conteo
        if UP_DOWN = '0' then 
            if Count_reg = TC_LIM then 
                Count_Reg <= (others => '0');
            else 
             count_reg <= count_reg + 1;
             
            end if;
            elsif UP_DOWN = '1' then 
              if Count_reg = 0 then 
                Count_reg <= to_unsigned (TC_LIM, N_BITS); -- Integer a unsigned
              else 
                count_reg <= count_reg -1;
              end if;
       end if;
   end if;
end if;


end process Counter_up_down;

TC <= '1' when count_reg = TC_LIM and enable = '1' and UP_DOWN = '0' else
       '1' when count_reg = 0 and enable = '1' and UP_DOWN = '1' else '0';
       
Count <= count_reg;
end Behavioral;
