----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.10.2026 19:20:00
-- Design Name: 
-- Module Name: D_ff - Behavioral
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

--Entradas/salidas
entity D_ff is
    Port ( D : in STD_LOGIC;
           RST : in STD_LOGIC;
           CLK : in STD_LOGIC;
           Q : out STD_LOGIC);
end D_ff;

architecture Behavioral of D_ff is
begin
--Parametros de entrada
    process(rst, clk)
    begin
    --Reset asincrono
        if rst = '1' then
        q <= '0';
        --Actualización de la salida del ff
        elsif clk'event and clk='1' then
        Q <= d;
        end if;
 end process;
  
end Behavioral;
