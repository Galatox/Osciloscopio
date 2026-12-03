----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 06.11.2026 21:29:26
-- Design Name: 
-- Module Name: ADC_ASSEMBLED_TB - Behavioral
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

entity ADC_ASSEMBLED_TB is
--  Port ( );
end ADC_ASSEMBLED_TB;

architecture Behavioral of ADC_ASSEMBLED_TB is

-- Constantes genéricas de prueba (coinciden con ADC_ASSEMBLED)
    constant ADDR_WIDTH_TB : integer := 14;
    constant D_WIDTH_TB    : integer := 12;

    -- Declaración del componente bajo prueba (UUT)
    component ADC_ASSEMBLED
        generic ( 
            addr_width : integer := 14;
            d_width    : integer := 12
        );
        Port ( 
            A0       : in  STD_LOGIC;
            START    : in  STD_LOGIC;
            nRST     : in  STD_LOGIC;
            clk100   : in  STD_LOGIC;
            ADDR_RD  : in  STD_LOGIC_VECTOR(addr_width-1 downto 0);
            DATA_OUT : out STD_LOGIC_VECTOR(d_width-1 downto 0);
            CS       : out STD_LOGIC;
            CLK20    : out STD_LOGIC
        );
    end component;

    -- Señales de interfaz con el UUT
    signal A0       : std_logic := '0';
    signal START    : std_logic := '0';
    signal nRST     : std_logic := '0';
    signal clk100   : std_logic := '0';
    signal ADDR_RD  : std_logic_vector(ADDR_WIDTH_TB-1 downto 0) := (others => '0');

    signal DATA_OUT : std_logic_vector(D_WIDTH_TB-1 downto 0);
    signal CS       : std_logic;
    signal CLK20    : std_logic;

    -- Reloj principal de 100 MHz (Periodo = 10 ns)
    constant CLK100_PERIOD : time := 10 ns;

begin

    -- Instanciación de ADC_ASSEMBLED
    uut: ADC_ASSEMBLED
        generic map (
            addr_width => ADDR_WIDTH_TB,
            d_width    => D_WIDTH_TB
        )
        port map (
            A0       => A0,
            START    => START,
            nRST     => nRST,
            clk100   => clk100,
            ADDR_RD  => ADDR_RD,
            DATA_OUT => DATA_OUT,
            CS       => CS,
            CLK20    => CLK20
        );

    -- Generador del reloj de 100 MHz
    clk100_process : process
    begin
        clk100 <= '0';
        wait for CLK100_PERIOD / 2;
        clk100 <= '1';
        wait for CLK100_PERIOD / 2;
    end process;

    -- Proceso de estímulos con 3 pulsos START consecutivos
    stim_proc: process
    begin
        -- ------------------------------------------------------------------
        -- 1. SECUENCIA DE RESET INICIAL
        -- ------------------------------------------------------------------
        nRST    <= '0';
        START   <= '0';
        A0      <= '0';
        ADDR_RD <= (others => '0');
        wait for 40 ns;

        -- Liberación de Reset (sistema en reposo, CS en '1')
        wait until rising_edge(clk100);
        nRST <= '1';
        wait for 30 ns;

        -- ------------------------------------------------------------------
        -- 2. PRIMERA CONVERSIÓN (START 1 -> Trama alternada -> Dirección 0)
        -- ------------------------------------------------------------------
        wait until rising_edge(clk100);
        START <= '1';                -- Pulso 1 de START (10 ns)
        wait for CLK100_PERIOD;
        START <= '0';

        wait until falling_edge(CS);  -- Esperar activación de la FSM

        -- Inyectar trama serie de 16 bits en A0 cambiando en rising_edge(CLK20)
        for i in 0 to 15 loop
            wait until rising_edge(CLK20);
            if (i mod 2 = 0) then
                A0 <= '1';
            else
                A0 <= '0';
            end if;
        end loop;

        -- Esperar a que CS vuelva a '1' solo si sigue en '0'
        if CS = '0' then
            wait until rising_edge(CS);
        end if;
        A0 <= '0';
        wait for 100 ns;

        -- ------------------------------------------------------------------
        -- 3. SEGUNDA CONVERSIÓN (START 2 -> Trama todo a '1' -> Dirección 1)
        -- ------------------------------------------------------------------
        wait until rising_edge(clk100);
        START <= '1';                -- Pulso 2 de START (10 ns)
        wait for CLK100_PERIOD;
        START <= '0';

        wait until falling_edge(CS);

        for i in 0 to 15 loop
            wait until rising_edge(CLK20);
            A0 <= '1';
        end loop;

        if CS = '0' then
            wait until rising_edge(CS);
        end if;
        A0 <= '0';
        wait for 100 ns;

        -- ------------------------------------------------------------------
        -- 4. TERCERA CONVERSIÓN (START 3 -> 4 bits a '1', resto a '0' -> Dirección 2)
        -- ------------------------------------------------------------------
        wait until rising_edge(clk100);
        START <= '1';                -- Pulso 3 de START (10 ns)
        wait for CLK100_PERIOD;
        START <= '0';

        wait until falling_edge(CS);

        for i in 0 to 15 loop
            wait until rising_edge(CLK20);
            if (i < 4) then
                A0 <= '1';
            else
                A0 <= '0';
            end if;
        end loop;

        if CS = '0' then
            wait until rising_edge(CS);
        end if;
        A0 <= '0';
        wait for 100 ns;

        -- ------------------------------------------------------------------
        -- 5. VERIFICACIÓN DE LECTURA RAM (Direcciones 0, 1 y 2)
        -- ------------------------------------------------------------------
        -- Lectura de Dirección 0
        wait until rising_edge(clk100);
        ADDR_RD <= std_logic_vector(to_unsigned(0, ADDR_WIDTH_TB));
        wait for 50 ns;

        -- Lectura de Dirección 1
        wait until rising_edge(clk100);
        ADDR_RD <= std_logic_vector(to_unsigned(1, ADDR_WIDTH_TB));
        wait for 50 ns;

        -- Lectura de Dirección 2
        wait until rising_edge(clk100);
        ADDR_RD <= std_logic_vector(to_unsigned(2, ADDR_WIDTH_TB));
        wait for 50 ns;

        wait;
    end process;

end Behavioral;

