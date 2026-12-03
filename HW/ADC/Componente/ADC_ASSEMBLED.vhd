----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 20:05:24
-- Design Name: 
-- Module Name: ADC_ASSEMBLED - Behavioral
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

entity ADC_ASSEMBLED is
    generic( addr_width : integer := 14;
             d_width: integer := 12
            );
    Port ( A0 : in STD_LOGIC;
           START : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clk100 : in STD_LOGIC;
           ADDR_RD : in STD_LOGIC_VECTOR (addr_width-1 downto 0);
           DATA_OUT : out STD_LOGIC_VECTOR (d_width-1 downto 0);
           CS : out STD_LOGIC;
           DRDY : out STD_LOGIC;
           CLK20 : out STD_LOGIC);
end ADC_ASSEMBLED;

architecture Behavioral of ADC_ASSEMBLED is

signal WR_EN_reg: STD_LOGIC := '0';
signal DRDY_reg: STD_LOGIC := '0';
signal ADDR_WR_reg: STD_LOGIC_VECTOR(addr_width-1 downto 0) := (others=>'0');
signal DATA_IN: STD_LOGIC_VECTOR(d_width-1 downto 0) := (others=>'0');

signal DRDY_ILA: STD_LOGIC_VECTOR(1-1 downto 0);
signal START_ILA: STD_LOGIC_VECTOR(1-1 downto 0);
signal nRST_ILA: STD_LOGIC_VECTOR(1-1 downto 0);

component ila_1 is 
Port( 
      clk: IN STD_LOGIC;
      probe0: IN STD_LOGIC_VECTOR(0 DOWNTO 0);
      probe1: IN STD_LOGIC_VECTOR(0 DOWNTO 0);
      probe2: IN STD_LOGIC_VECTOR(0 DOWNTO 0)
      );
   end component;
   
   
component ADC_CTRL is
    Port ( clk100 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           A0 : in STD_LOGIC;
           START : in STD_LOGIC;
           CS : out STD_LOGIC;
           clk20 : out STD_LOGIC;
           DATA : out STD_LOGIC_VECTOR (12-1 downto 0);
           DRDY : out STD_LOGIC);
end component;

component RAM is
    Generic( addr_width: integer;
             d_width: integer
             );
    Port ( clk100 : in STD_LOGIC;
           WR_EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR(d_width-1 downto 0);
           WR_ADDR : in STD_LOGIC_VECTOR(addr_width-1 downto 0);
           DATA_OUT : out STD_LOGIC_VECTOR(d_width-1 downto 0);
           RD_ADDR : in STD_LOGIC_VECTOR(addr_width-1 downto 0)
           );
end component;

component MEM_CTRL is
    Generic( addr_width: integer
            );
    
    Port ( DRDY : in STD_LOGIC;
           clk100: in STD_LOGIC;
           nRST: in STD_LOGIC;
           ADDR_WR : out STD_LOGIC_VECTOR(addr_width -1 downto 0);
           WR_ENABLE : out STD_LOGIC
           );
           
end component;


begin

ila3: ila_1
port map( clk => clk100,
          probe0 => DRDY_ILA,
          probe1 => START_ILA,
          probe2 => nRST_ILA
          );

MEMORY_CTRL: MEM_CTRL --Control de direcciones + de escritura del dato

generic map( addr_width => addr_width
           )
port map ( DRDY => DRDY_reg,
           clk100=> clk100,
           nRST => nRST,
           ADDR_WR => ADDR_WR_reg,
           WR_ENABLE => WR_EN_reg
           );
           
MEMORY : RAM --Memory para el AXI

generic map( addr_width => addr_width,
             d_width => d_width
            )
port map (clk100 => clk100,
          WR_EN => WR_EN_reg,
          DATA_IN => DATA_IN,
          WR_ADDR => ADDR_WR_reg,
          DATA_OUT => DATA_OUT,
          RD_ADDR => ADDR_RD
          );
ADC: ADC_CTRL

port map( clk100 => clk100,
          nRST => nRST,
          A0 => A0,
          START => START,
          CS => CS,
          clk20 => CLK20,
          DATA => DATA_IN, --Salida del ADC controller 
          DRDY => DRDY_REG
          );          

nRST_ILA (0) <= nRST;
DRDY_ILA (0) <= DRDY_reg;
START_ILA (0) <= START;

DRDY <= DRDY_reg;

end Behavioral;
