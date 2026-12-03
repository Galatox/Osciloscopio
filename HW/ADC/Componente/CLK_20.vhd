----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 17:18:58
-- Design Name: 
-- Module Name: CLK_20 - Behavioral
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

entity CLK_20 is
    Port ( ENABLE : in STD_LOGIC;
           nRST: in STD_LOGIC;
           clk100 : in STD_LOGIC;
           clk20 : out STD_LOGIC);
end CLK_20;

architecture Behavioral of CLK_20 is
signal ENABLE_REG: STD_LOGIC := '0';

component Prescaler is
    Generic(N_BITS: integer ; 
            N_DIV: integer);-- N división de la frecuencia de entrada. Va a contar N pulsos para emitir un pulso 
    
    Port ( clk : in STD_LOGIC;
           nRST : in STD_LOGIC; -- Activo bajo
           clkDiv : out STD_LOGIC);
end component;

begin

PSC: Prescaler
    generic map( N_BITS => 3,
                 N_DIV => 5
                 )
    port map(clk => ENABLE_REG,
             nRST => nRST,
             clkDiv => clk20
             );

ENABLE_REG <= clk100 when ENABLE = '1' else '0';

end Behavioral;
