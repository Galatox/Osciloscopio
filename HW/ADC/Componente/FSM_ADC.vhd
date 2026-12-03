----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 16:14:59
-- Design Name: 
-- Module Name: FSM_ADC - Behavioral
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

entity FSM_ADC is
    Generic( NBITS_COUNT: integer := 5
            );
    Port ( clk100 : in STD_LOGIC;
           clk20 : in STD_LOGIC;
           cntData : in unsigned(NBITS_COUNT-1 downto 0);
           nRST: in STD_LOGIC;
           START : in STD_LOGIC;
           DRDY : out STD_LOGIC;
           SCLK : out STD_LOGIC;
           CS : out STD_LOGIC);
end FSM_ADC;

architecture Behavioral of FSM_ADC is

--Maquina de estados
type FSM is (HOLD,FPORCH,SHIFTING,BPORCH);
signal act_s: FSM := HOLD;
signal next_s: FSM := HOLD;

-- Logica interna
signal TC_LIM: integer := 1;
signal ENABLE_COUNT100: STD_LOGIC := '0';
signal ENABLE_COUNT300: STD_LOGIC := '0';
signal RST: STD_LOGIC := '0';
signal cnt100MHz: unsigned(1 downto 0) := (others => '0');
signal cnt300MHz: unsigned(1 downto 0) := (others => '0');
signal DRDY_ila: STD_LOGIC_VECTOR(0 downto 0) := (others => '0');
signal act_s_ILA: STD_LOGIC_VECTOR(1 downto 0) := (others => '0');
signal next_s_ILA: STD_LOGIC_VECTOR(1 downto 0) := (others => '0');
    
    
component ila_0 IS
PORT (
clk : IN STD_LOGIC;
probe0 : IN STD_LOGIC_VECTOR(1 DOWNTO 0)
);

end component;
     
component Counter_UP_DOWN is 

generic (N_BITS: integer := 2;
         TC_LIM:  integer := 3
         );
             
    Port ( Enable : in STD_LOGIC;
           UP_DOWN : in STD_LOGIC; -- '0' UP
           CLK : in STD_LOGIC;
           RST : in STD_LOGIC;
           TC : out STD_LOGIC;
           Count : out unsigned (N_BITS-1 downto 0)
           );
    end component;



begin

ila2: ila_0

PORT MAP (
clk => clk100,
    probe0 => act_s_ILA
);


--Contador de pulsos
cnt100: Counter_UP_DOWN
generic map(N_BITS => 2,
            TC_LIM => 1
            )
             
port map( ENABLE => ENABLE_COUNT100,
          UP_DOWN => '0',
          CLK => clk100,
          RST => RST,
          TC => open,
          Count => cnt100MHz
          );
          
cnt300: Counter_UP_DOWN
generic map(N_BITS => 2,
            TC_LIM => 3
            )
             
port map( ENABLE => ENABLE_COUNT300,
          UP_DOWN => '0',
          CLK => clk100,
          RST => RST,
          TC => open,
          Count => cnt300MHz
          );
--Transicion de estados
SEQ_FSM:process(nRST,clk100)
begin
    if nRST = '0' then
        act_s <= HOLD;
     elsif rising_edge(clk100) then
        act_s <= next_s;
        
        end if;
end process;

--Maquina de estados
COMB_FSM: process(act_s, next_s ,START,cnt100MHz,cnt300MHz,cntData)
begin 

next_s <= act_s;
case act_s is
    when HOLD =>
        CS <= '1'; 
        DRDY <= '0'; 
        SCLK <= '0';
        
        
        if START = '1' then
         next_s <= FPORCH;
         end if;
    
     when FPORCH =>
        CS <= '0'; 
        DRDY <= '0'; 
        SCLK <= '0';
        

        if cnt300MHz = 3 then
         next_s <= SHIFTING;
         end if;
         
      when SHIFTING =>
        CS <= '0'; 
        DRDY <= '0'; 
        SCLK <= '1';

        if cntData = 16 then
         next_s <= BPORCH;
         end if;
      
      when BPORCH =>
        CS <= '0'; 
        DRDY <= '1'; 
        SCLK <= '0';

        if cnt100MHz = 1 then
         next_s <= HOLD;
         end if;
      
      end case;
end process;

with act_s select
    act_s_ILA <= "00" when HOLD,
                 "01" when FPORCH,
                 "10" when SHIFTING,
                 "11" when BPORCH;
                 
--Logica interna
ENABLE_COUNT300 <= '1' when act_s = FPORCH  else '0';
ENABLE_COUNT100 <= '1' when act_s = BPORCH else '0';
RST <= not(nRST);

 

end Behavioral;
