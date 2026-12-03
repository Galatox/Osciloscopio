----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 23.11.2026 16:13:06
-- Design Name: 
-- Module Name: MAV - Behavioral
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

entity MAV is
    Generic(N_BITS_DATA: integer;
            NBITS_M: integer
       );
    
     Port (clk100: in STD_LOGIC;
           nRST : in STD_LOGIC;
           EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (N_BITS_DATA-1 downto 0);
           MAV : out unsigned (N_BITS_DATA-1 downto 0));
end MAV;

architecture Behavioral of MAV is

-- Ancho de cada acumulador 
--W = N_BITS_DATOS + log_2(M_MUESTRAS_SUMADAS) = 12 +log_2(2) = 13 bits de almacen para cada sumador/ acumulador
-- Suma ls bits de salida de la memoria junto a los bits del acumulador
-- Realiza la resta entre sum1 y los datos de salida de lal shift_reg. Sum2 entra al desplzamiento de 12 bits luego
constant NBITS_ACUM: integer := N_BITS_DATA + NBITS_M; -- Vamos a sumar un total de 518 muestras 
constant ADDR_WIDTH: integer := NBITS_M; 
signal acum: unsigned(NBITS_ACUM-1 downto 0):= (others => '0'); -- Acumulador a la salida de sum2

TYPE memory IS ARRAY (2**ADDR_WIDTH - 1 downto 0) OF STD_LOGIC_VECTOR(N_BITS_DATA-1 downto 0);

signal ram_buffer: memory := (others => (others => '0'));
signal ptr: unsigned(ADDR_WIDTH-1 downto 0) :=(others => '0');

signal en_prev   : STD_LOGIC := '0';


begin             

sum: process(clk100, nRST)
begin
    if nRST = '0' then
        acum       <= (others => '0');
        ptr        <= (others => '0');
        en_prev    <= '0';
        ram_buffer <= (others => (others => '0'));

    elsif rising_edge(clk100) then
        if (EN = '1' and en_prev = '0') then
            acum <= acum + resize(unsigned(DATA_IN), acum'length) - resize(unsigned(ram_buffer(to_integer(ptr))), acum'length);
            ram_buffer(to_integer(ptr)) <= DATA_IN;
            ptr <= ptr + 1;
        end if;

        en_prev <= EN; 
    end if;
end process;

MAV <= acum(NBITS_ACUM - 1 downto NBITS_M);
 
end Behavioral;