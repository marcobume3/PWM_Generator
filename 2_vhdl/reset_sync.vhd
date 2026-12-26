-- PWM Generator | DE10-Lite | DS-01
-- Asynchronous assertion, synchronous deassertion.
library ieee;
use ieee.std_logic_1164.all;

entity reset_sync is
    port (
        clk     : in  std_ulogic;
        reset_n : in  std_ulogic;
        rst     : out std_ulogic
    );
end entity reset_sync;

architecture rtl of reset_sync is
    
    signal rst_ff1 : std_ulogic := '1';
    signal rst_ff2 : std_ulogic := '1';
begin
    p_reset_sync : process (clk, reset_n)
    begin
        if reset_n = '0' then
            rst_ff1 <= '1';
            rst_ff2 <= '1';
        elsif rising_edge(clk) then
            rst_ff1 <= '0';
            rst_ff2 <= rst_ff1;
        end if;
    end process p_reset_sync;

    rst <= rst_ff2;
end architecture rtl;
