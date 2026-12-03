----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 17:51:08
-- Design Name: 
-- Module Name: ADC_CTRL - Behavioral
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

entity ADC_CTRL is
    Port ( clk100 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           A0 : in STD_LOGIC;
           START : in STD_LOGIC;
           CS : out STD_LOGIC;
           clk20 : out STD_LOGIC;
           DATA : out STD_LOGIC_VECTOR (12-1 downto 0);
           DRDY : out STD_LOGIC);
end ADC_CTRL;

architecture Behavioral of ADC_CTRL is

constant NBITS_COUNT: integer:= 5;
constant NBITS_DATA: integer:= 12;

signal cnt_data_reg: unsigned(NBITS_COUNT-1 downto 0) := (others => '0');
signal SCLK_reg: STD_LOGIC := '0';
signal clk20_reg: STD_LOGIC := '0';
signal CS_reg: STD_LOGIC := '0';


component FSM_ADC is
    Generic( NBITS_COUNT: integer := NBITS_COUNT
            );
    Port ( clk100 : in STD_LOGIC;
           cntData : in unsigned(NBITS_COUNT-1 downto 0);
           nRST: in STD_LOGIC;
           START : in STD_LOGIC;
           DRDY : out STD_LOGIC;
           SCLK : out STD_LOGIC;
           CS : out STD_LOGIC
           );
end component;

component Shift_Register is

    Generic( NBITS_DATA: integer := NBITS_DATA;
            NBITS_COUNT: integer := NBITS_COUNT
            );

    Port ( clk20 : in STD_LOGIC;
           A0 : in STD_LOGIC;
           RST : in STD_LOGIC;
           cnt_data : out unsigned( NBITS_COUNT-1 downto 0);
           DATA : out STD_LOGIC_VECTOR( NBITS_DATA-1 downto 0)
           );
           
end component;

component CLK_20 is
    Port ( ENABLE : in STD_LOGIC;
           nRST: in STD_LOGIC;
           clk100 : in STD_LOGIC;
           clk20 : out STD_LOGIC);
end component;


begin

FSM: FSM_ADC 
generic map( NBITS_COUNT => NBITS_COUNT
            )
port map( clk100 => clk100,
          cntData => cnt_data_reg,
          nRST => nRST,
          START => START, --Arranque
          CS => CS_reg,
          SCLK => SCLK_reg,
          DRDY => DRDY
          );
          
 CLKOUT: CLK_20
 
 port map( ENABLE=> SCLK_reg,
            nRST => nRST,
           clk100 => clk100,
           clk20 => clk20_reg
           );
           
 SHIF_REG: Shift_Register 
 Generic map( NBITS_DATA=> NBITS_DATA, -- datos de salida
              NBITS_COUNT => NBITS_COUNT
            )
            
 port map(clk20 => clk20_reg,
          A0 => A0,
          RST => CS_reg,
          cnt_data => cnt_data_reg,
          DATA => DATA
          );
          
CS <= CS_reg;          
clk20 <= clk20_reg;          
end Behavioral;
