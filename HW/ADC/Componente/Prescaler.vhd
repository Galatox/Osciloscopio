----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 11:59:42
-- Design Name: 
-- Module Name: Prescaler - Behavioral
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

entity Prescaler is
    Generic(N_BITS: integer ; 
            N_DIV: integer);-- N división de la frecuencia de entrada. Va a contar N pulsos para emitir un pulso 
    
    Port ( clk : in STD_LOGIC;
           nRST : in STD_LOGIC; -- Activo bajo
           clkDiv : out STD_LOGIC);
end Prescaler;

architecture Behavioral of Prescaler is

signal counting: unsigned (N_BITS-1 downto 0) := (others => '0'); 
signal TC: std_logic := '0'; 
signal clkDiv_reg: std_logic := '0';


begin

FrecuencyDivider: process(clk, nRST)
    begin
        if nRST = '0' then -- Reset activo en bajo
            counting <= (others => '0');
        elsif rising_edge(clk) then 
            if TC = '1' then 
                counting <= (others => '0');
                clkDiv_reg <= not(clkDiv_reg);
                    clkDiv <= clkDiv_reg;
            else 
                counting <= counting + 1;
            end if;
        end if;
    end process FrecuencyDivider;

    
    TC <= '1' when counting = to_unsigned((N_DIV-1), N_BITS) else '0';

    
    
end Behavioral;
