----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 10:38:03
-- Design Name: 
-- Module Name: DAC_Controller - Behavioral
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

entity DAC_Controller is
    Port ( clk50 : in STD_LOGIC;
           nRST : in STD_LOGIC;
           DATA1 : in STD_LOGIC_VECTOR (11 downto 0);
           START : in STD_LOGIC;
           DONE : out STD_LOGIC;
           nSYNC : out STD_LOGIC;
           D1 : out STD_LOGIC;
           CLK_OUT : out STD_LOGIC);
end DAC_Controller;

architecture Behavioral of DAC_Controller is

signal shiftCounter_reg: unsigned (3 downto 0) := (others => '0'); -- Cuenta de desplazamientos
signal clkDiv: std_logic := '0'; --Salida del prescaler
signal LD_reg: std_logic := '0'; -- Carga de datos FSM
signal enShift_reg: std_logic := '0'; -- Enable del shift controller





-- PRESCALER
    component Prescaler is
        Generic ( 
            N_BITS : integer := 3;
            N_DIV  : integer := 4 -- 100Mhz / 4 = 25 MHz (Max. DAC f. = 30 MHz)
        );
        Port ( 
            clk    : in  STD_LOGIC;
            nRST   : in  STD_LOGIC;
            clkDiv : out STD_LOGIC
        );
    end component;
-- SHIFT REGISTER
    component Shift_Controller is
        Generic ( 
            N_BITS         : integer := 12; --Valores por defecto
            N_BITS_COUNTER : integer := 4
        );
        Port ( 
            Clk            : in  STD_LOGIC;
            Data           : in  STD_LOGIC_VECTOR ((N_BITS-1) downto 0);
            Load_Data      : in  STD_LOGIC;
            enShift        : in  STD_LOGIC;
            Shift_Counter  : out unsigned ((N_BITS_COUNTER-1) downto 0);
            D1 : out STD_LOGIC
        );
    end component;
-- FINITE STATE MACHINE (MEALY)
    component FSM is
        Port ( 
            START        : in  STD_LOGIC;
            nRST         : in  STD_LOGIC;
            clkDiv       : in  STD_LOGIC;
            shiftCounter : in  unsigned (3 downto 0);
            Load_Data    : out STD_LOGIC;
            enShift      : out STD_LOGIC;
            Done         : out STD_LOGIC;
            nSYNC        : out STD_LOGIC
        );
    end component;

begin

FSM_DAC: FSM 
    port map( START => START, 
              nRST => nRST,
              clkDiv => clkDiv,
              shiftCounter => shiftCounter_reg,
              Load_Data => LD_Reg,
              enShift => enShift_reg,
              Done => DONE,
              nSYNC => nSYNC);

Shift_ContrDAC: Shift_Controller
    port map( Clk => clkDiv,
              Data => DATA1, -- Procedente de la memoria
              Load_Data => LD_reg,
              enShift => enShift_reg,
              Shift_Counter => shiftCounter_reg,
              D1 => D1 --Salida hacia el DAC
              );
              
  Psc_DAC: Prescaler
    port map( clk => clk50,
              nRST => nRST,
              clkDiv => clkDiv --Reloj con f_out = f_in / 4
              );
              
 
clk_Out <= clkDiv;
end Behavioral;
