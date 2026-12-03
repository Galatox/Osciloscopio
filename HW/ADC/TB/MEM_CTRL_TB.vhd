----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 05.11.2026 19:54:59
-- Design Name: 
-- Module Name: MEM_CTRL_TB - Behavioral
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

entity MEM_CTRL_TB is
--  Port ( );
end MEM_CTRL_TB;

architecture Behavioral of MEM_CTRL_tb is

    -- Constantes para genéricos del UUT
    constant ADDR_WIDTH_TB : integer := 14;

    -- Declaración del componente a probar (UUT)
    component MEM_CTRL
        Generic ( 
            addr_width : integer := 14
        );
        Port ( 
            DRDY      : in  STD_LOGIC;
            clk100    : in  STD_LOGIC;
            nRST      : in  STD_LOGIC;
            ADDR_WR   : out STD_LOGIC_VECTOR(addr_width - 1 downto 0);
            WR_ENABLE : out STD_LOGIC
        );
    end component;

    -- Señales de entrada del UUT
    signal DRDY   : std_logic := '0';
    signal clk100 : std_logic := '0';
    signal nRST   : std_logic := '0';

    -- Señales de salida del UUT
    signal ADDR_WR   : std_logic_vector(ADDR_WIDTH_TB - 1 downto 0);
    signal WR_ENABLE : std_logic;

    -- Reloj principal de 100 MHz (Periodo = 10 ns)
    constant CLK100_PERIOD : time := 10 ns;

begin

    -- Instanciación de la Unidad Bajo Prueba (UUT)
    uut: MEM_CTRL 
        generic map (
            addr_width => ADDR_WIDTH_TB
        )
        port map (
            DRDY      => DRDY,
            clk100    => clk100,
            nRST      => nRST,
            ADDR_WR   => ADDR_WR,
            WR_ENABLE => WR_ENABLE
        );

    -- Proceso de generación de reloj (100 MHz)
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
        -- 1. Reset inicial (activo en '0')
        nRST <= '0';
        DRDY <= '0';
        wait for 40 ns;

        -- Desactivar Reset
        wait until falling_edge(clk100);
        nRST <= '1';
        wait for 30 ns;

        -- 2. Primer pulso de DRDY (Simulación de llegada del primer dato de lectura del ADC)
        wait until falling_edge(clk100);
        DRDY <= '1';
        wait for CLK100_PERIOD * 4; -- Mantener DRDY activo durante unos ciclos
        DRDY <= '0';

        wait for 100 ns;

        -- 3. Segundo pulso de DRDY (Dirección debería incrementar a 1)
        wait until falling_edge(clk100);
        DRDY <= '1';
        wait for CLK100_PERIOD * 2;
        DRDY <= '0';

        wait for 100 ns;

        -- 4. Ráfaga de pulsos de DRDY para observar el incremento consecutivo de ADDR_WR
        for i in 1 to 5 loop
            wait until falling_edge(clk100);
            DRDY <= '1';
            wait for CLK100_PERIOD * 2;
            DRDY <= '0';
            wait for CLK100_PERIOD * 5;
        end loop;

        -- Espera final y terminación de simulación
        wait for 500 ns;
        wait;
    end process;

end Behavioral;
