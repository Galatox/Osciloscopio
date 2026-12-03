----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 18.11.2026 12:45:08
-- Design Name: 
-- Module Name: MAV_TB - Behavioral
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

entity MAV_TB is
--  Port ( );
end MAV_TB;

architecture Behavioral of MAV_TB is

    -- Parámetros de simulación
    constant N_BITS_DATA_TB : integer := 12;
    constant CLK100_PERIOD  : time    := 10 ns; -- Reloj de 100 MHz

    -- Declaración del componente bajo prueba (UUT)
    component MAV is
        Generic (
            N_BITS_DATA : integer
        );
        Port (
            clk100  : in  STD_LOGIC;
            nRST    : in  STD_LOGIC;
            EN      : in  STD_LOGIC;
            DATA_IN : in  STD_LOGIC_VECTOR (N_BITS_DATA-1 downto 0);
            MAV     : out unsigned (N_BITS_DATA-1 downto 0)
        );
    end component;

    -- Señales de estímulo y observación
    signal clk100  : std_logic := '0';
    signal nRST    : std_logic := '0';
    signal EN      : std_logic := '0';
    signal DATA_IN : std_logic_vector(N_BITS_DATA_TB-1 downto 0) := (others => '0');
    signal MAV_out : unsigned(N_BITS_DATA_TB-1 downto 0);

begin

    -- Instanciación de la Unidad Bajo Prueba (UUT)
    uut: MAV
        generic map (
            N_BITS_DATA => N_BITS_DATA_TB
        )
        port map (
            clk100  => clk100,
            nRST    => nRST,
            EN      => EN,
            DATA_IN => DATA_IN,
            MAV     => MAV_out
        );

    -- Generador de reloj de 100 MHz (periodo 10 ns)
    clk100_process : process
    begin
        clk100 <= '0';
        wait for CLK100_PERIOD / 2;
        clk100 <= '1';
        wait for CLK100_PERIOD / 2;
    end process;

    -- Proceso de estímulos: Dos tramos consecutivos de 128 muestras
    stim_proc: process
    begin
        -- 1. Reset inicial activo en bajo
        nRST    <= '0';
        EN      <= '0';
        DATA_IN <= (others => '0');
        wait for 50 ns;

        -- Liberar Reset sincronizado con el flanco de subida de clk100
        wait until rising_edge(clk100);
        nRST <= '1';
        wait for CLK100_PERIOD * 4;

        ------------------------------------------------------------------
        -- TRAMO 1: 128 muestras con valor constante = 1000
        -- Verifica el llenado inicial de ram_buffer (0..127) y subida
        -- progresiva de MAV_out desde 0 hasta 1000.
        ------------------------------------------------------------------
        for i in 0 to 127 loop
            wait until rising_edge(clk100);
            DATA_IN <= std_logic_vector(to_unsigned(1000, N_BITS_DATA_TB));
            EN      <= '1';
            -- Pulso EN de 2 ciclos (20 ns), igual que DRDY en tu ADC real,
            -- para comprobar que el detector de flanco solo suma 1 vez
            wait for CLK100_PERIOD * 2;
            EN      <= '0';
            wait for CLK100_PERIOD * 3;
        end loop;

        -- Pausa breve entre tramos para observar MAV_out estable en 1000
        wait for CLK100_PERIOD * 10;

        ------------------------------------------------------------------
        -- TRAMO 2: 128 muestras con valor constante = 3000
        -- Verifica el vaciado circular (resta 1000, suma 3000) y subida
        -- progresiva de MAV_out desde 1000 hasta estabilizarse en 3000.
        ------------------------------------------------------------------
        for i in 0 to 127 loop
            wait until rising_edge(clk100);
            DATA_IN <= std_logic_vector(to_unsigned(3000, N_BITS_DATA_TB));
            EN      <= '1';
            wait for CLK100_PERIOD * 2;
            EN      <= '0';
            wait for CLK100_PERIOD * 3;
        end loop;

        -- Espera final para verificar la estabilización completa en 3000
        wait for CLK100_PERIOD * 20;

        -- Detener simulación
        wait;
    end process;

end Behavioral;
