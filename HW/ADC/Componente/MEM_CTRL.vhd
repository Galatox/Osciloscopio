----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 17:43:54
-- Design Name: 
-- Module Name: MEM_CTRL - Behavioral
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

entity MEM_CTRL is
    Generic( addr_width: integer
            );
    
    Port ( DRDY : in STD_LOGIC;
           clk100: in STD_LOGIC;
           nRST: in STD_LOGIC;
           ADDR_WR : out STD_LOGIC_VECTOR(addr_width -1 downto 0);
           WR_ENABLE : out STD_LOGIC
           );
end MEM_CTRL;


architecture Behavioral of MEM_CTRL is

signal RST: STD_LOGIC := '0';
signal Enable_Addr: STD_LOGIC := '0';
signal ADDR_WR_reg: unsigned(addr_width-1 downto 0) := (others => '0');


component Detec_Flancos is
    Port (S_in : in STD_LOGIC;      -- Entrada asíncrona a detectar
          CLK : in STD_LOGIC;       -- Reloj del sistema
          RST : in STD_LOGIC;       -- Reset del sistema
          S_out : out STD_LOGIC   -- Pulso de detecciónde flanco
          );
end component;


component Counter_UP_DOWN is

    generic (N_BITS: integer := 4;
             TC_LIM:  integer := 9);
             
    Port ( Enable : in STD_LOGIC;
           UP_DOWN : in STD_LOGIC; -- '0' UP
           CLK : in STD_LOGIC;
           RST : in STD_LOGIC;
           TC : out STD_LOGIC;
           Count : out unsigned (N_BITS-1 downto 0));
end component;


begin
DFF: Detec_Flancos
    port map( S_in => DRDY,
              CLK => clk100,
              RST => RST,
              S_out => Enable_Addr
              );

CNT_ADDR: Counter_UP_DOWN
    generic map (N_BITS => addr_width,
             TC_LIM => ((2**addr_width)-1)
             )
             
    port map ( Enable => Enable_Addr,
           UP_DOWN => '0', -- '0' UP
           CLK => clk100,
           RST => RST,
           TC => open,
           count => ADDR_WR_reg
           );

RST <= not(nRST);

ADDR_WR <= std_logic_vector(ADDR_WR_reg);

WR_Enable <= Enable_Addr;

end Behavioral;
