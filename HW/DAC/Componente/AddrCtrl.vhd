----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 14:35:52
-- Design Name: 
-- Module Name: AddrCtrl - Behavioral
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

entity AddrCtrl is
    Generic ( N_width_addr : integer := 14);
    
    Port ( DONE : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clk50 : in STD_LOGIC;
           START : out STD_LOGIC;
           addr_rd : out STD_LOGIC_VECTOR (N_width_addr-1 downto 0)
           );
end AddrCtrl;

architecture Behavioral of AddrCtrl is

signal enCount: STD_LOGIC := '0';
signal START_reg: STD_LOGIC := '0';
signal RST: STD_LOGIC := not(nRST);
constant  N_width_reg : integer:= N_width_addr;
signal addr_rd_reg: unsigned (N_width_addr -1 downto 0):= (others => '0');

-- Declaraciones
component Detec_Flancos is
    Port (S_in : in STD_LOGIC;      -- Entrada asíncrona a detectar
          CLK : in STD_LOGIC;       -- Reloj del sistema
          RST : in STD_LOGIC;       -- Reset del sistema
          S_out : out STD_LOGIC   -- Pulso de detecciónde flanco
          );
end component;

component Counter_UP_DOWN is
    generic (N_BITS: integer := 14; -- addr_width
             TC_LIM:  integer := (2**14 - 1)
             );
             
    Port ( Enable : in STD_LOGIC;
           UP_DOWN : in STD_LOGIC; -- '0' UP 
           CLK : in STD_LOGIC;
           RST : in STD_LOGIC;
           TC : out STD_LOGIC;
           Count : out unsigned (N_BITS-1 downto 0));
           
end component;


component Start_Register is
    Port ( enCNT : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clk : in STD_LOGIC;
           START : out STD_LOGIC);
           
end component;

begin

-- Instanciaciones

Detect_FF_IN: Detec_Flancos
    port map ( S_In => DONE,
               clk => clk50,
               rst => RST,
               S_Out => enCount
               );
Addr_Counter: COUNTER_UP_DOWN
    generic map (N_BITS => N_width_reg,
                 TC_LIM => (2**N_width_reg -1)
                 )
    port map( Enable => enCount, 
              UP_DOWN => '0',
              CLK => clk50,
              RST => RST,
              TC => open,
              Count => addr_rd_reg
              );
 Start_R: Start_Register 
 
 port map( enCNT => enCount,
           nRST => nRST,
           clk => clk50,
           START => START
           );
           

   
addr_rd <= std_logic_vector(addr_rd_reg);
end Behavioral;
