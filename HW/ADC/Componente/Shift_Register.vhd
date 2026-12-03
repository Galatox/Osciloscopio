----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 15:23:25
-- Design Name: 
-- Module Name: Shift_Register - Behavioral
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

entity Shift_Register is

    Generic( NBITS_DATA: integer := 12;
            NBITS: integer := 5
            );

    Port ( clk20 : in STD_LOGIC;
           A0 : in STD_LOGIC;
           RST : in STD_LOGIC;
           cnt_data : out unsigned( NBITS-1 downto 0);
           DATA : out STD_LOGIC_VECTOR( NBITS_DATA-1 downto 0)
           );
end Shift_Register;

architecture Behavioral of Shift_Register is

signal cnt_shift: unsigned(NBITS-1 downto 0):= (others => '0');
signal data_reg: STD_LOGIC_VECTOR(NBITS_DATA-1 downto 0):= (others => '0');

begin

SHIFT: process(clk20,RST)
    begin
        if RST = '1' then 
            cnt_shift <= (others => '0');
            
       elsif falling_edge(clk20) then

               cnt_shift <= cnt_shift + 1;
               
               if cnt_shift >= 4 and cnt_shift <= 15 then
                  data_reg(15-to_integer(cnt_shift)) <= A0;
               end if;
                
        end if;

    end process;
    
    DATA <= data_reg;
    cnt_data <= cnt_shift;

end Behavioral;