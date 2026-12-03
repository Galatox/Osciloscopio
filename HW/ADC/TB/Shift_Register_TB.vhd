----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 15:42:33
-- Design Name: 
-- Module Name: Shift_Register_TB - Behavioral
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

entity Shift_Register_TB is
--  Port ( );
end Shift_Register_TB;

architecture Behavioral of Shift_Register_tb is

    -- Constantes para genéricos del UUT
    constant NBITS_DATA_TB : integer := 12;
    constant NBITS_TB      : integer := 4;

    -- Declaración del componente a probar
    component Shift_Register
        Generic ( 
            NBITS_DATA : integer := 12;
            NBITS      : integer := 4
        );
        Port ( 
            clk20    : in  STD_LOGIC;
            A0       : in  STD_LOGIC;
            cnt_data : out STD_LOGIC_VECTOR(NBITS-1 downto 0);
            DATA     : out STD_LOGIC_VECTOR(NBITS_DATA-1 downto 0)
        );
    end component;

    -- Señales de conexión
    signal clk20    : std_logic := '0';
    signal A0       : std_logic := '0';
    signal cnt_data : std_logic_vector(NBITS_TB-1 downto 0);
    signal DATA     : std_logic_vector(NBITS_DATA_TB-1 downto 0);

    -- Periodo de reloj de 20 MHz (50 ns)
    constant CLK_PERIOD : time := 50 ns;

begin

    -- Instanciación de la Unidad Bajo Prueba (UUT)
    uut: Shift_Register 
        generic map (
            NBITS_DATA => NBITS_DATA_TB,
            NBITS      => NBITS_TB
        )
        port map (
            clk20    => clk20,
            A0       => A0,
            cnt_data => cnt_data,
            DATA     => DATA
        );

    -- Proceso de generación de la señal de reloj clk20
    clk_process : process
    begin
        clk20 <= '0';
        wait for CLK_PERIOD/2;
        clk20 <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Proceso de estimulación de la entrada A0
    stim_proc: process
    begin
        -- Espera inicial
        wait for 100 ns;

        -- Secuencia de 16 bits para completar un ciclo del contador (cnt_shift de 0 a 15)
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 0
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 1
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 2
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 3
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 4
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 5
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 6
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 7
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 8
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 9
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 10
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 11
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 12
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 13
        A0 <= '1'; wait for CLK_PERIOD; -- cnt_shift = 14
        A0 <= '0'; wait for CLK_PERIOD; -- cnt_shift = 15 (se resetea data_reg y cnt_shift)

        -- Mantener A0 a 0 y observar el comportamiento
        A0 <= '0';
        wait for CLK_PERIOD * 5;

        -- Final de la simulación
        wait;
    end process;

end Behavioral;