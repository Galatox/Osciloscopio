----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 06.10.2026 15:17:02
-- Design Name: 
-- Module Name: Detec_Flancos - Behavioral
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

entity Detec_Flancos is
    Port (S_in : in STD_LOGIC;      -- Entrada asíncrona a detectar
          CLK : in STD_LOGIC;       -- Reloj del sistema
          RST : in STD_LOGIC;       -- Reset del sistema
          S_out : out STD_LOGIC   -- Pulso de detecciónde flanco
          );
end Detec_Flancos;

--Declaración del componenete FF-D
architecture Behavioral of Detec_Flancos is
component D_ff is 
          Port(D : in STD_LOGIC;
               RST : in STD_LOGIC;
               CLK : in STD_LOGIC;
               Q : out STD_LOGIC);
end component;

--Señales internas de sincronización
signal Q0: std_logic :='0';     -- Valor de señal retrasada un ciclo de reloj
signal Q1: std_logic :='0';     -- Valor de señal retrasada dos ciclos de reloj

begin
    -- Primer FF-D: Sicroniza la entrada y almacena el estado
    D_ff_1: D_ff 
        port map(
        D=>S_in,
        RST=>RST,
        CLK=>clk,
        Q=>Q0   
        );
    -- Segundo FF-D: Retarda la señal un ciclo  de reloj adicional    
    D_ff_2: D_ff 
        port map(
        D=>Q0,
        RST=>RST,
        CLK=>clk,
        Q=>Q1
        );

    -- Lógica combinacional para detección de flanco de subida
    S_out <= Q0 and (not Q1);

end Behavioral;