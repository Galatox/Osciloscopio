----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 23.11.2026 16:24:59
-- Design Name: 
-- Module Name: PROCESSING_HW_TB - Behavioral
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

entity PROCESSING_HW_TB is
--  Port ( );
end PROCESSING_HW_TB;

architecture Behavioral of PROCESSING_HW_TB is

    -- Constantes de simulación
    constant NBITS_DATA_TB : integer := 12;
    constant CLK100_PERIOD : time := 10 ns; -- 100 MHz

    -- Declaración del componente bajo prueba (UUT)
    component PROCESSING_HW is
        Generic( NBITS_DATA : integer );
        Port ( clk100  : in STD_LOGIC;
               nRST    : in STD_LOGIC;
               DATA_IN : in STD_LOGIC_VECTOR (31 downto 0);
               MAV_OUT : out unsigned(NBITS_DATA-1 downto 0)
             );
    end component;

    -- Señales internas de estímulo y observación
    signal clk100_tb  : std_logic := '0';
    signal nRST_tb    : std_logic := '0';
    signal DATA_IN_tb : std_logic_vector(31 downto 0) := (others => '0');
    signal MAV_OUT_tb : unsigned(NBITS_DATA_TB-1 downto 0);

begin

    -- Instanciación del diseño (UUT)
    UUT: PROCESSING_HW
        Generic map (
            NBITS_DATA => NBITS_DATA_TB
        )
        Port map (
            clk100  => clk100_tb,
            nRST    => nRST_tb,
            DATA_IN => DATA_IN_tb,
            MAV_OUT => MAV_OUT_tb
        );

    -- Generación del reloj de 100 MHz
    clk_process : process
    begin
        clk100_tb <= '0';
        wait for CLK100_PERIOD / 2;
        clk100_tb <= '1';
        wait for CLK100_PERIOD / 2;
    end process;

    -- Proceso de estímulos
    stim_proc : process
    begin
        -- 1. Estado inicial: Reset activo (en bajo)
        nRST_tb    <= '0';
        DATA_IN_tb <= (others => '0');
        wait for 100 ns; -- Esperamos 10 ciclos de clk100 (2 de clk20)

        -- 2. Liberamos el reset
        nRST_tb <= '1';
        wait for 50 ns;  -- Esperamos 1 ciclo de clk20 (50 ns)

        -- 3. Inyectamos muestras cada 50 ns (frecuencia de clk20 = 20 MHz)
        -- Nota: Solo se usan los 12 bits bajos (0 a 4095)
        DATA_IN_tb <= std_logic_vector(to_unsigned(100, 32));
        wait for 50 ns;

        DATA_IN_tb <= std_logic_vector(to_unsigned(200, 32));
        wait for 50 ns;

        DATA_IN_tb <= std_logic_vector(to_unsigned(300, 32));
        wait for 50 ns;

        DATA_IN_tb <= std_logic_vector(to_unsigned(400, 32));
        wait for 50 ns;

        DATA_IN_tb <= std_logic_vector(to_unsigned(500, 32));
        wait for 50 ns;

        DATA_IN_tb <= std_logic_vector(to_unsigned(0, 32));
        wait for 200 ns;

        -- 4. Prueba de reset en mitad de operación
        nRST_tb <= '0';
        wait for 50 ns;
        nRST_tb <= '1';
        wait for 100 ns;

        -- Fin de la simulación
        wait;
    end process;

end Behavioral;