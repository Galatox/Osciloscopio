----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 23.11.2026 15:59:56
-- Design Name: 
-- Module Name: PROCESSING_HW - Behavioral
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

entity PROCESSING_HW is
    Generic( NBITS_DATA: integer;
             NBITS_Nf: integer;
             NBITS_M_MAV: integer
            );
    Port ( clk100 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (NBITS_DATA-1 downto 0);
           MAV_OUT : out unsigned(NBITS_DATA-1 downto 0);
           Nf : out unsigned(NBITS_Nf-1 downto 0);
           FIR_DATA: out signed(NBITS_DATA-1 downto 0)
           );
end PROCESSING_HW;

architecture Behavioral of PROCESSING_HW is

signal MAV_out_reg: unsigned(NBITS_DATA-1 downto 0);
signal FIR_reg: std_logic_vector(NBITS_DATA-1 downto 0);

component MAV is 
    Generic(N_BITS_DATA: integer := NBITS_DATA;
            NBITS_M: integer:=  NBITS_M_MAV
         );
    
     Port (clk100: in STD_LOGIC;
           nRST : in STD_LOGIC;
           EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (N_BITS_DATA-1 downto 0);
           MAV : out unsigned (N_BITS_DATA-1 downto 0)
           );
           
end component;


component f_estimator is
    Generic( NBITS_DATA: integer;
             NBITS_CNT: integer
            );
    Port ( clk100 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (NBITS_DATA-1 downto 0);
           N_f : out unsigned (NBITS_CNT-1 downto 0));
end component;

component FIR is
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
end component; 

begin

FIR_Filter: FIR 
Generic map( NBITS_DATA => NBITS_DATA,
             FILTER_TAPS => 64,
             NBITS_COEFF => 16
             )
Port map( nRST => nRST,
          clk100 => clk100,
          ENABLE => EN,
          DATA_IN => DATA_IN,
          FIR => FIR_reg
          );
             

MAV_HW: MAV 
    Generic map (N_BITS_DATA  => NBITS_DATA,
                 NBITS_M => NBITS_M_MAV
                )
    Port map (clk100  => clk100,
               nRST  => nRST,
               EN  => EN,
               DATA_IN  => DATA_IN,
               MAV  => MAV_OUT_reg
    );
N_f: f_estimator
    Generic map(NBITS_DATA => NBITS_DATA,
                NBITS_CNT => NBITS_Nf
                )
    port map(clk100 => clk100,
             nRST => nRST,
             EN => EN,
             DATA_IN => DATA_IN,
             N_f => Nf
             );

MAV_OUT <= MAV_OUT_reg;
FIR_DATA <= signed(FIR_reg);

end Behavioral;

