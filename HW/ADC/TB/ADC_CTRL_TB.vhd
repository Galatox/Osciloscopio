----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 18:14:01
-- Design Name: 
-- Module Name: ADC_CTRL_TB - Behavioral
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

entity ADC_CTRL_TB is
--  Port ( );
end ADC_CTRL_TB;

architecture Behavioral of ADC_CTRL_tb is

    -- Declaración del componente bajo prueba (UUT)
    component ADC_CTRL
        Port ( 
            clk100 : in  STD_LOGIC;
            nRST   : in  STD_LOGIC;
            A0     : in  STD_LOGIC;
            START  : in  STD_LOGIC;
            CS     : out STD_LOGIC;
            clk20  : out STD_LOGIC;
            DATA   : out STD_LOGIC_VECTOR(11 downto 0);
            DRDY   : out STD_LOGIC
        );
    end component;

    -- Señales para conectar al UUT
    signal clk100 : std_logic := '0';
    signal nRST   : std_logic := '0';
    signal A0     : std_logic := '0';
    signal START  : std_logic := '0';

    signal CS    : std_logic;
    signal clk20 : std_logic;
    signal DATA  : std_logic_vector(11 downto 0);
    signal DRDY  : std_logic;

    -- Reloj principal de 100 MHz (Periodo = 10 ns)
    constant CLK100_PERIOD : time := 10 ns;

begin

    -- Instanciación del módulo Top-Level (UUT)
    uut: ADC_CTRL
        port map (
            clk100 => clk100,
            nRST   => nRST,
            A0     => A0,
            START  => START,
            CS     => CS,
            clk20  => clk20,
            DATA   => DATA,
            DRDY   => DRDY
        );

    -- Proceso para generar el reloj principal de 100 MHz
    clk100_process : process
    begin
        clk100 <= '0';
        wait for CLK100_PERIOD / 2;
        clk100 <= '1';
        wait for CLK100_PERIOD / 2;
    end process;

    -- Proceso de estímulos
    stim_proc: process
    begin
        -- 1. Estado inicial y Reset
        nRST  <= '0';
        START <= '0';
        A0    <= '0';
        wait for 50 ns;

        -- Desactivar Reset (sistema activo)
        nRST <= '1';
        wait for 30 ns;

        -- 2. Enviar pulso de START para iniciar lectura del ADC
        START <= '1';
        wait for CLK100_PERIOD;
        START <= '0';

        -- 3. Inyección de datos serie en A0 sincronizados con los flancos del reloj generado (clk20)
        -- Simula un flujo de 16 bits serie que entra al registro de desplazamiento
        for i in 0 to 15 loop
            -- Esperar flanco descendente de clk20 para cambiar el dato entrante A0
            wait until falling_edge(clk20);
            if (i mod 2 = 0) then
                A0 <= '1';
            else
                A0 <= '0';
            end if;
        end loop;

        -- Mantener dato a 0 al terminar la trama
        wait until falling_edge(clk20);
        A0 <= '0';

        -- Esperar a que la FSM active DRDY y vuelva al estado HOLD
        wait for 500 ns;

        -- 4. Segundo pulso de START (opcional) para verificar ciclos repetidos
        START <= '1';
        wait for CLK100_PERIOD;
        START <= '0';

        for i in 0 to 15 loop
            wait until falling_edge(clk20);
            A0 <= '1'; -- Enviar ráfaga todo a '1'
        end loop;

        wait until falling_edge(clk20);
        A0 <= '0';

        wait for 500 ns;

        -- Finalizar simulación
        wait;
    end process;

end Behavioral;
