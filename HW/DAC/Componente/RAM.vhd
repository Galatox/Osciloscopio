----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 14:38:02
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
    Generic(
            d_width: integer := 8; -- LONGITUD DE CADA PALABRA
            addr_width : integer := 14);
    Port ( clk50 : in STD_LOGIC;
           WR_EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (d_width-1 downto 0);
           ADDR_WR : in STD_LOGIC_VECTOR (addr_width-1 downto 0);
           DATA_OUT : out STD_LOGIC_VECTOR (d_width-1 downto 0);
           ADDR_RD : in STD_LOGIC_VECTOR (addr_width-1 downto 0));
end RAM;

architecture logic of RAM is --logic es lo mismo que Behavioral

TYPE memory IS ARRAY((2**addr_width)-1 DOWNTO 0) OF STD_LOGIC_VECTOR(d_width-1 DOWNTO 0); -- Creacion de una matriz de 2^longitud_direct. de vector de 8 bits
SIGNAL ram : memory;

begin

process (clk50)
    begin 
        if rising_edge (clk50) then 
        
            if WR_EN = '1' then --Escritura
                ram(TO_INTEGER(UNSIGNED(addr_WR))) <= data_in;
            end if;
            
            data_out <= ram(TO_INTEGER(UNSIGNED(ADDR_RD)));
        end if;
end process;
end logic;
