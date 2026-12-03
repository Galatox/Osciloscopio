----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 17:10:13
-- Design Name: 
-- Module Name: DAC_Assembled - Behavioral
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

entity DAC_Assembled is
    Port ( clk50 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           START : in STD_LOGIC;
           ENABLE_DAC : in STD_LOGIC;
           data_in : in STD_LOGIC_VECTOR (11 downto 0);
           addr_wr : in STD_LOGIC_VECTOR (13 downto 0);
           wr_en : in STD_LOGIC;
           nSYNC : out STD_LOGIC;
           CLK_OUT : out STD_LOGIC;
           D1 : out STD_LOGIC);
end DAC_Assembled;

architecture Behavioral of DAC_Assembled is

signal data_out : STD_LOGIC_VECTOR (11 downto 0) := (others => '0');
signal addr_rd : STD_LOGIC_VECTOR (13 downto 0) := (others => '0');
signal DONE : STD_LOGIC := '0';
signal enShift_reg : STD_LOGIC := '0';
signal START_reg : STD_LOGIC := '0';
signal START_AUTO : STD_LOGIC := '0';
signal START_ila : STD_LOGIC_VECTOR(0 downto 0) := "0";
signal START_reg_ILA : STD_LOGIC_VECTOR(0 downto 0) := "0";
signal DONE_ILA : STD_LOGIC_VECTOR(0 downto 0) := "0";
signal DATA_OUT_ILA : STD_LOGIC_VECTOR(11 downto 0);



component ila_1 IS
PORT (
clk : IN STD_LOGIC;


    probe0 : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
    probe1 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    probe2 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    probe4 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    probe3 : IN STD_LOGIC_VECTOR(11 DOWNTO 0)
);
end component;


component DAC_Controller is
    Port ( clk50 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           DATA1 : in STD_LOGIC_VECTOR (11 downto 0);
           START : in STD_LOGIC;
           DONE : out STD_LOGIC;
           nSYNC : out STD_LOGIC;
           D1 : out STD_LOGIC;
           CLK_OUT : out STD_LOGIC);
end component DAC_Controller;

component AddrCtrl is
    Generic ( N_width_addr : integer := 14);
    
    Port ( DONE : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clk50 : in STD_LOGIC;
           START : out STD_LOGIC;
           addr_rd : out STD_LOGIC_VECTOR (N_width_addr-1 downto 0)
           );
end component AddrCtrl;

component RAM is
    Generic(
            d_width: integer := 12; -- LONGITUD DE CADA PALABRA
            addr_width : integer := 14);
    Port ( clk50 : in STD_LOGIC;
           WR_EN : in STD_LOGIC;
           DATA_IN : in STD_LOGIC_VECTOR (d_width-1 downto 0);
           ADDR_WR : in STD_LOGIC_VECTOR (addr_width-1 downto 0);
           DATA_OUT : out STD_LOGIC_VECTOR (d_width-1 downto 0);
           ADDR_RD : in STD_LOGIC_VECTOR (addr_width-1 downto 0));
end component RAM;





begin



RAM1: RAM 
    generic map ( d_width => 12,
              addr_width => 14)
              
    port map ( clk50 => clk50,
           WR_EN => wr_en,
           DATA_IN => data_in,
           ADDR_WR => addr_WR,
           data_out => data_out,
           addr_rd => addr_rd
           );
           
ADDR_CTRL1: AddrCtrl
    port map (DONE => DONE, 
              START => START_AUTO,
              clk50=> clk50,
              nRST => nRST,
              addr_rd => addr_rd
              );
              
DAC_Ctrl1: DAC_Controller
    port map( clk50 => clk50,
           nRST => nRST,
           DATA1 =>data_out,
           START => START_REG,
           DONE =>DONE,
           nSYNC =>nSYNC,
           D1 =>D1,
           CLK_OUT => CLK_OUT
           );
           
           
 ila1: ila_1
 port map (clk=>clk50,
           probe0=> data_in,
           probe1=> START_ILA,
           probe2=> DONE_ILA,
           probe3 => DATA_OUT_ILA,
           probe4 => START_REG_ILA
           );  
           
  DONE_ILA(0) <= DONE;
  START_ILA(0) <=START;
  START_REG_ILA(0) <=START_REG;
  DATA_OUT_ILA <= DATA_OUT;
                   
 START_REG <= START or START_AUTO when ENABLE_DAC = '1' else '0';
 
end Behavioral;
