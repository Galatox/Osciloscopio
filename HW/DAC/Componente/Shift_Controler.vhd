----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 10:52:14
-- Design Name: Shift_Controler
-- Module Name: Shift_Controler - Behavioral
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

entity Shift_Controller is
    Generic( N_BITS: integer := 12;
             N_BITS_SHIFT: integer:= 16;
            N_BITS_COUNTER: integer := 4);
    
    Port ( Clk : in STD_LOGIC;
           Data : in STD_LOGIC_VECTOR ((N_BITS-1) downto 0); -- Datos de entrada
           Load_Data : in STD_LOGIC; -- Carga de Datos
           enShift : in STD_LOGIC; -- Rotación izq
           Shift_Counter : out unsigned ((N_BITS_COUNTER-1) downto 0); -- Numero de conteo de la rotación 
           D1 : out STD_LOGIC -- Registro de salida con los datos rotados.
           );
           
end Shift_Controller;

architecture Behavioral of Shift_Controller is

signal Shift_reg :  STD_LOGIC_VECTOR ((N_BITS_SHIFT-1) downto 0) := (others => '0');
signal shift_counter_reg :  unsigned ((N_BITS_COUNTER-1) downto 0) := (others => '0');


begin

Shift_Control: process(clk)

begin 

    if rising_edge(clk) then -- Proceso sincrono
    
        if Load_Data = '1' then -- Carga de datos
            Shift_reg(N_BITS-1 downto 0) <= Data(11 downto 0);
            Shift_reg(N_BITS_SHIFT-1 downto N_BITS_SHIFT-4) <= "0000"; -- Modo de operación + bits de unknown necesarios para la transmisión
            shift_counter_reg <= (others => '0'); -- Rst del contador para carga nueva carga de datos
            
        elsif enShift = '1' then  -- Desplazamiento a la izq.
            shift_reg(N_BITS_SHIFT-1 downto 1) <= shift_reg(N_BITS_SHIFT-2 downto 0);
            shift_reg(0) <= shift_reg(N_BITS_SHIFT-1);
            shift_counter_reg<= shift_counter_reg + 1;
                
        end if;
end if;
end process;

shift_counter <= shift_counter_reg;
D1 <= shift_reg(N_BITS_SHIFT-1);
end Behavioral;
