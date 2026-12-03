----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.10.2026 12:39:45
-- Design Name: 
-- Module Name: FSM - Behavioral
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

entity FSM is
    Port ( START : in STD_LOGIC;
           nRST : in STD_LOGIC;
           clkDiv : in STD_LOGIC;
           shiftCounter : in unsigned (3 downto 0);
           Load_Data : out STD_LOGIC;
           enShift : out STD_LOGIC;
           Done : out STD_LOGIC;
           nSYNC : out STD_LOGIC);
end FSM;

architecture Behavioral of FSM is

type states_DAC is (SyncData, IDLE, ShiftOut);
signal curr_s, next_s: states_DAC; --Mealy 
-- curr_s : current state
-- next_s: next state
signal act_state_ila: STD_LOGIC_VECTOR(1 downto 0);

component ila_5 is 

port(clk: IN STD_LOGIC;
     probe0: IN STD_LOGIC_VECTOR(1 downto 0)
     );
end component;

begin

 ila1: ila_5
 port map (clk=>clkDiv,
           probe0=> act_state_ila
           );  


FSM_DAC_SEQ: process ( clkDiv, nRST) -- Actualización de cada estado.
    begin 
        if nRST = '0' then
            curr_s <= IDLE; -- IDLE Estado Inicial
        elsif rising_edge(clkDiv) then
          curr_s <= next_s;
     end if;
end process FSM_DAC_SEQ;

FSM_DAC_COMB: process ( curr_s, next_s, START, ShiftCounter) -- Condiciones de transición de cada estado

begin 
    next_s <= curr_s;
    case curr_s is 
        when SyncData =>
               enShift <= '0';
               DONE <= '0';
               nSYNC <= '1';
               Load_Data <= '0';
               
               act_state_ila <= "00";
               --Cond de transicion
               if(START = '0') then
                next_s <= IDLE;
               end if;
              
         when IDLE => 
               enShift <= '0';
               DONE <= '1';
               nSYNC <= '1';
               Load_Data <= '1';
               
               act_state_ila <= "01";
               --Cond de transicion
               if START = '1' then 
                  next_s <= ShiftOut;
               end if;
               
         when ShiftOut =>
               enShift <= '1';
               DONE <= '0';
               nSYNC <= '0';
               Load_Data <= '0';
               act_state_ila <= "10";
               
               --Cond de transicion
               if ShiftCounter = "1111"  then 
                next_s <= SyncData;
               end if;
    end case;
  end process FSM_DAC_COMB;


end Behavioral;