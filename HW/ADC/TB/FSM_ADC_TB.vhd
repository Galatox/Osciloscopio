----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 16:49:04
-- Design Name: 
-- Module Name: FSM_ADC_TB - Behavioral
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

entity FSM_ADC_TB is
--  Port ( );
end FSM_ADC_TB;

architecture Behavioral of FSM_ADC_tb is

    -- Declaración del componente bajo prueba (UUT)
    component FSM_ADC
        Port ( 
            clk100  : in  STD_LOGIC;
            clk20  : in  STD_LOGIC;
            cntData : in  STD_LOGIC_VECTOR(3 downto 0);
            nRST    : in  STD_LOGIC;
            START   : in  STD_LOGIC;
            DRDY    : out STD_LOGIC;
            SCLK    : out STD_LOGIC;
            CS      : out STD_LOGIC
        );
    end component;

    -- Señales de entrada del UUT
    signal clk100  : std_logic := '0';
    signal clk20  : std_logic := '0';
    signal cntData : std_logic_vector(3 downto 0) := (others => '0');
    signal nRST    : std_logic := '0';
    signal START   : std_logic := '0';

    -- Señales de salida del UUT
    signal DRDY    : std_logic;
    signal SCLK    : std_logic;
    signal CS      : std_logic;

    -- Reloj de 100 MHz (Periodo = 10 ns)
    constant CLK_PERIOD100 : time := 10 ns;
    constant CLK_PERIOD20 : time := 50 ns;

begin

    -- Instanciación de la Unidad Bajo Prueba (UUT)
    uut: FSM_ADC 
        port map (
            clk100  => clk100,
            clk20  => clk20,
            cntData => cntData,
            nRST    => nRST,
            START   => START,
            DRDY    => DRDY,
            SCLK    => SCLK,
            CS      => CS
        );

    -- Proceso de generación de reloj (100 MHz)
    clk100_process : process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD100/2;
        clk100 <= '1';
        wait for CLK_PERIOD100/2;
    end process;

    clk200_process : process
    begin
        clk100 <= '0';
        wait for CLK_PERIOD20/2;
        clk100 <= '1';
        wait for CLK_PERIOD20/2;
    end process;

    -- Proceso de estímulos
    stim_proc: process
    begin
        -- 1. Reset inicial (activo en '0')
        nRST <= '0';
        START <= '0';
        cntData <= "0000";
        wait for 30 ns;

        -- Desactivar Reset
        nRST <= '1';
        wait for 20 ns;

        -- 2. Iniciar secuencia enviando pulso en START
        START <= '1';
        wait for CLK_PERIOD20;
        START <= '0';

        -- La FSM debería pasar a FPORCH y contar hasta cnt100MHz = 3
        wait for CLK_PERIOD100 * 5;

        -- 3. Simular la llegada progresiva de datos en estado SHIFTING
        -- El contador externo cntData va subiendo hasta llegar a 15 ("1111")
        for i in 0 to 14 loop
            cntData <= std_logic_vector(to_unsigned(i, 4));
            wait for CLK_PERIOD20 * 2;
        end loop;

        -- Alcanzar la condición de parada de SHIFTING (cntData = "1111")
        cntData <= "1111";
        wait for CLK_PERIOD100 * 4;

        -- Resetear el contador de datos a 0 para ciclos posteriores
        cntData <= "0000";

        -- Esperar transición por BPORCH y vuelta a HOLD
        wait for CLK_PERIOD100 * 10;

        -- Finalizar simulación
        wait;
    end process;

end Behavioral;
