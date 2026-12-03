----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01.12.2026 17:06:51
-- Design Name: 
-- Module Name: FIR - Behavioral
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

entity FIR is
Generic( NBITS_DATA: integer:= 12;
         FILTER_TAPS: integer := 64;
         NBITS_COEFF : integer := 16
         
        );
Port (nRST: in std_logic;
      clk100: in std_logic;
      ENABLE: in std_logic;      
      DATA_IN: in STD_LOGIC_VECTOR(NBITS_DATA -1 downto 0) ;
      FIR: out STD_LOGIC_VECTOR(NBITS_DATA - 1 downto 0)
      );
end FIR;

architecture Behavioral of FIR is

constant NBITS_SUM: integer := NBITS_DATA + NBITS_COEFF;
type coefficient_register is ARRAY(FILTER_TAPS - 1 downto 0) OF signed(NBITS_COEFF - 1  downto 0);
type input_register is ARRAY(FILTER_TAPS - 1 downto 0) OF signed(NBITS_DATA - 1  downto 0);
type multiplier_register is ARRAY(FILTER_TAPS - 1 downto 0) OF signed(NBITS_SUM - 1  downto 0);
type sum_register is ARRAY (FILTER_TAPS - 1 downto 0) of signed((NBITS_SUM-1) downto 0);
type output_register is ARRAY(FILTER_TAPS - 1 downto 0) OF signed((NBITS_DATA+NBITS_COEFF) - 1  downto 0);

signal arg_in: input_register := (others =>(others => '0'));
signal arg_mtpl: multiplier_register:= (others => (others => '0'));
signal arg_sum: sum_register:= (others => (others => '0'));
signal arg_out: output_register:= (others => (others => '0'));
signal ENABLE_prev: std_logic := '0';
signal FIR_reg: std_logic_vector(NBITS_DATA-1 downto 0) := (others => '0');
signal arg_sum_reg: std_logic_vector(NBITS_SUM-1 downto 0) := (others => '0');

constant COEFFS : coefficient_register := (
    to_signed( -148, NBITS_COEFF), to_signed( -156, NBITS_COEFF), to_signed( -164, NBITS_COEFF), to_signed( -171, NBITS_COEFF),
    to_signed( -177, NBITS_COEFF), to_signed( -181, NBITS_COEFF), to_signed( -183, NBITS_COEFF), to_signed( -182, NBITS_COEFF),
    to_signed( -178, NBITS_COEFF), to_signed( -170, NBITS_COEFF), to_signed( -158, NBITS_COEFF), to_signed( -141, NBITS_COEFF),
    to_signed( -119, NBITS_COEFF), to_signed(  -92, NBITS_COEFF), to_signed(  -60, NBITS_COEFF), to_signed(  -22, NBITS_COEFF),
    to_signed(   21, NBITS_COEFF), to_signed(   69, NBITS_COEFF), to_signed(  121, NBITS_COEFF), to_signed(  176, NBITS_COEFF),
    to_signed(  233, NBITS_COEFF), to_signed(  292, NBITS_COEFF), to_signed(  351, NBITS_COEFF), to_signed(  409, NBITS_COEFF),
    to_signed(  465, NBITS_COEFF), to_signed(  517, NBITS_COEFF), to_signed(  565, NBITS_COEFF), to_signed(  607, NBITS_COEFF),
    to_signed(  642, NBITS_COEFF), to_signed(  669, NBITS_COEFF), to_signed(  687, NBITS_COEFF), to_signed(  696, NBITS_COEFF),
    to_signed(  696, NBITS_COEFF), to_signed(  687, NBITS_COEFF), to_signed(  669, NBITS_COEFF), to_signed(  642, NBITS_COEFF),
    to_signed(  607, NBITS_COEFF), to_signed(  565, NBITS_COEFF), to_signed(  517, NBITS_COEFF), to_signed(  465, NBITS_COEFF),
    to_signed(  409, NBITS_COEFF), to_signed(  351, NBITS_COEFF), to_signed(  292, NBITS_COEFF), to_signed(  233, NBITS_COEFF),
    to_signed(  176, NBITS_COEFF), to_signed(  121, NBITS_COEFF), to_signed(   69, NBITS_COEFF), to_signed(   21, NBITS_COEFF),
    to_signed(  -22, NBITS_COEFF), to_signed(  -60, NBITS_COEFF), to_signed(  -92, NBITS_COEFF), to_signed( -119, NBITS_COEFF),
    to_signed( -141, NBITS_COEFF), to_signed( -158, NBITS_COEFF), to_signed( -170, NBITS_COEFF), to_signed( -178, NBITS_COEFF),
    to_signed( -182, NBITS_COEFF), to_signed( -183, NBITS_COEFF), to_signed( -181, NBITS_COEFF), to_signed( -177, NBITS_COEFF),
    to_signed( -171, NBITS_COEFF), to_signed( -164, NBITS_COEFF), to_signed( -156, NBITS_COEFF), to_signed( -148, NBITS_COEFF)
);



--COMPONENT ila_0

--PORT (
--	clk : IN STD_LOGIC;



--	probe0 : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
--	probe1 : IN STD_LOGIC_VECTOR(11 DOWNTO 0)
--);
--END COMPONENT  ;
begin

--ila : ila_0
--PORT MAP (
--	clk => clk100,
--	probe0 => FIR_reg,
--	probe1 => arg_sum_reg
--);

FIR_arg: process(clk100)
begin
  
    if (nRST = '0') then
        for i in 0 to FILTER_TAPS-1 loop
            arg_in(i) <=(others=> '0');
            arg_mtpl(i) <=(others=> '0');
            arg_out(i) <=(others=> '0');
        end loop;
  
    elsif rising_edge(clk100) then   
    -- El for declara 64 acumuladores que van a realizar las operaciones de cada if y juntar los 
    -- datos finales en la posición 0 de arg_sum
    if(ENABLE = '0' and ENABLE_prev = '1') then
            for i in 0 to FILTER_TAPS-1 loop
                arg_in(i) <= signed(DATA_IN); 
                
                if (i < FILTER_TAPS-1) then -- arg_sum = coeff*data_in(i)+data_in (i+1)
                    arg_mtpl(i) <= arg_in(i)*COEFFS(i);         
                    arg_sum(i) <= arg_mtpl(i) + arg_sum(i+1);
                              
                elsif (i = FILTER_TAPS-1) then
                    arg_mtpl(i) <= arg_in(i)*COEFFS(i); 
                    arg_sum(i)<= arg_mtpl(i);
                end if;
            end loop; 
        end if;
        
        ENABLE_prev <= ENABLE;
    end if;
 
end process;
-- Salen valores que van alrededor de 0.
 FIR <= STD_LOGIC_VECTOR(arg_sum(0)(NBITS_SUM-2 downto NBITS_COEFF-1));
   -- Menos dos por el bit de acarreo del complemento a dos. Nos sobraría un bit de signo.

 --ILA
 FIR_reg <= STD_LOGIC_VECTOR(arg_sum(0)(NBITS_SUM-2 downto NBITS_COEFF-1));
 arg_sum_reg <= STD_LOGIC_VECTOR(arg_sum(0));
   
end Behavioral;
