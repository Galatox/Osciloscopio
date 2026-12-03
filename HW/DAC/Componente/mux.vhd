----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 08.10.2026 17:42:34
-- Design Name: 
-- Module Name: mux - Behavioral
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
use IEEE.NUMERIC_STD.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity mux is

    Port (
           S0 : in STD_LOGIC;        -- Entrada de datos 0 
           S1 : in STD_LOGIC;        -- Entrada de datos 1 
           S_out : out STD_LOGIC;    -- Salida del MUX    
           sel : in STD_LOGIC
           );
end mux;

architecture Behavioral of mux is

begin

S_out <= S0 when sel = '0' else S1;

end Behavioral;
