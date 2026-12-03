----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 25.11.2026 18:57:45
-- Design Name: 
-- Module Name: f_estimator_TB - Behavioral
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

entity f_estimator_TB is
--  Port ( );
end f_estimator_TB;

architecture Behavioral of f_estimator_TB is

    -- Parámetros de simulación
    constant NBITS_DATA_TB : integer := 12;
    constant NBITS_CNT_TB  : integer := 28;
    constant CLK100_PERIOD : time    := 10 ns; -- Reloj de 100 MHz

    -- Declaración del componente bajo prueba (UUT)
    component f_estimator is
        Generic (
            NBITS_DATA : integer;
            NBITS_CNT  : integer
        );
        Port (
            clk100  : in  STD_LOGIC;
            nRST    : in  STD_LOGIC;
            EN      : in  STD_LOGIC;
            DATA_IN : in  STD_LOGIC_VECTOR (NBITS_DATA-1 downto 0);
            ENABLE  : in  STD_LOGIC;
            N_f     : out unsigned (NBITS_CNT-1 downto 0)
        );
    end component;

    -- Señales de estímulo y observación
    signal clk100  : std_logic := '0';
    signal nRST    : std_logic := '0';
    signal EN      : std_logic := '0';
    signal DATA_IN : std_logic_vector(NBITS_DATA_TB-1 downto 0) := (others => '0');
    signal ENABLE  : std_logic := '0';
    signal N_f     : unsigned(NBITS_CNT_TB-1 downto 0);

    -- Secuencia de 10 muestras simulando una onda periódica que cruza UP_TH (3000) y LOW_TH (2500)
    -- Período = 10 muestras * 100 ns/muestra = 1000 ns (1 MHz) -> N_f esperado = 100 ticks de clk100
    type wave_array is array (0 to 9) of integer;
    constant TEST_WAVE : wave_array := (
        2000, -- 0: Debajo de LOW_TH (EN_CNT = '0')
        2600, -- 1: Subiendo (en histéresis, mantiene '0')
        3100, -- 2: Supera UP_TH (3000) -> Flanco de subida en EN_CNT (inicia/captura período)
        3500, -- 3: Pico superior
        3100, -- 4: Bajando sobre UP_TH
        2700, -- 5: Bajando (en histéresis, mantiene '1')
        2400, -- 6: Baja de LOW_TH (2500) -> EN_CNT pasa a '0'
        1800, -- 7: Valle inferior
        2100, -- 8: Subiendo bajo LOW_TH
        2450  -- 9: Fin de ciclo (mantiene '0')
    );

begin

    -- Instanciación de la Unidad Bajo Prueba (UUT)
    uut: f_estimator
        generic map (
            NBITS_DATA => NBITS_DATA_TB,
            NBITS_CNT  => NBITS_CNT_TB
        )
        port map (
            clk100  => clk100,
            nRST    => nRST,
            EN      => EN,
            DATA_IN => DATA_IN,
            ENABLE  => ENABLE,
            N_f     => N_f
        );

    -- Generador de reloj de 100 MHz (periodo 10 ns)
    clk100_process : process
    begin
        clk100 <= '0';
        wait for CLK100_PERIOD / 2;
        clk100 <= '1';
        wait for CLK100_PERIOD / 2;
    end process;

    -- Proceso de estímulos: Simula 4 períodos completos de la onda periódica
    stim_proc: process
    begin
        -- 1. Reset inicial activo en bajo
        nRST    <= '0';
        ENABLE  <= '0';
        EN      <= '0';
        DATA_IN <= (others => '0');
        wait for 50 ns;

        -- Liberar Reset y habilitar el estimador
        wait until rising_edge(clk100);
        nRST   <= '1';
        ENABLE <= '1';
        wait for CLK100_PERIOD * 3;

        ------------------------------------------------------------------
        -- Inyección de 4 ciclos completos (10 muestras por ciclo)
        -- Cada muestra dura 10 ciclos de clk100 (100 ns) con pulso EN de 20 ns
        ------------------------------------------------------------------
        for ciclo in 0 to 3 loop
            for idx in 0 to 9 loop
                wait until rising_edge(clk100);
                DATA_IN <= std_logic_vector(to_unsigned(TEST_WAVE(idx), NBITS_DATA_TB));
                EN      <= '1';
                wait for CLK100_PERIOD * 2; -- Pulso DRDY de 20 ns
                EN      <= '0';
                wait for CLK100_PERIOD * 8; -- Completa 100 ns por muestra
            end loop;
        end loop;

        -- 3. Deshabilitar ENABLE para comprobar el reseteo limpio de N_f
        wait for CLK100_PERIOD * 10;
        ENABLE <= '0';
        wait for CLK100_PERIOD * 10;

        -- Finalizar simulación
        wait;
    end process;

end Behavioral;