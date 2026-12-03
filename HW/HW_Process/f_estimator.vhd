----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 25.11.2026 18:11:55
-- Design Name: 
-- Module Name: f_estimator - Behavioral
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

entity f_estimator is
    Generic(
        NBITS_DATA : integer := 12;
        NBITS_CNT  : integer := 28
    );
    Port (
        clk100  : in  STD_LOGIC;
        nRST    : in  STD_LOGIC;
        EN      : in  STD_LOGIC; -- Conectado directamente a DRDY del ADC
        DATA_IN : in  STD_LOGIC_VECTOR (NBITS_DATA-1 downto 0);
        N_f     : out unsigned (NBITS_CNT-1 downto 0)
    );
end f_estimator;

architecture Behavioral of f_estimator is
    -- Umbrales centrados alrededor de 2048 (1.65 V) con histéresis de 600 cuentas
    constant UP_TH  : integer := 2200;
    constant LOW_TH : integer := 1900;

    signal tick        : unsigned(NBITS_CNT-1 downto 0) := (others => '0');
    signal N_f_reg     : unsigned(NBITS_CNT-1 downto 0) := (others => '0');
    signal DATA_IN_reg : unsigned(NBITS_DATA-1 downto 0);

    signal EN_prev     : std_logic := '0';
    signal EN_CNT      : std_logic := '0';
    signal EN_CNT_prev : std_logic := '0';

begin

    DATA_IN_reg <= unsigned(DATA_IN);

    CNT_TICK: process(nRST, clk100)
    begin
        if (nRST = '0') then
            EN_CNT      <= '0';
            EN_CNT_prev <= '0';
            EN_prev     <= '0';
            tick        <= (others => '0');
            N_f_reg     <= (others => '0');

        elsif rising_edge(clk100) then
            -- 1. Schmitt Trigger en cada flanco de bajada de EN (DRDY)
            if (EN = '0' and EN_prev = '1') then
                if (DATA_IN_reg >= UP_TH and EN_CNT = '0') then
                    EN_CNT <= '1';
                elsif (DATA_IN_reg <= LOW_TH and EN_CNT = '1') then
                    EN_CNT <= '0';
                end if;
            end if;

            -- 2. Cuenta ciclos de clk100 entre dos flancos de subida de EN_CNT (período completo)
            if (EN_CNT = '1' and EN_CNT_prev = '0') then
                N_f_reg <= tick;                        -- Guarda el total de ticks del período
                tick    <= to_unsigned(1, NBITS_CNT);   -- Reinicia en 1 para no perder este ciclo
            else
                tick <= tick + 1;
            end if;

            EN_CNT_prev <= EN_CNT;
            EN_prev     <= EN;
        end if;
    end process;

    -- Salida estable con los ticks del último período completo medido
    N_f <= N_f_reg;

end Behavioral;
