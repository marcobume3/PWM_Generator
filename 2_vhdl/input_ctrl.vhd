-- PWM Generator | DE10-Lite | DS-02
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pwm_pkg.all;

entity input_ctrl is
    port (
        clk       : in  std_ulogic;
        rst       : in  std_ulogic;
        duty_set  : in  t_duty_set;
        freq_sel  : in  t_freq_sel;
        apply_n   : in  std_ulogic;
        duty_req  : out t_duty;
        freq_req  : out t_freq_code;
        apply_req : out std_ulogic
    );
end entity input_ctrl;

architecture rtl of input_ctrl is
    signal duty_ff1, duty_ff2 : t_duty_set;
    signal freq_ff1, freq_ff2 : t_freq_sel;
    signal apply_ff1, apply_ff2 : std_ulogic;
    signal valid_ff1, valid_ff2 : std_ulogic;
    signal armed : std_ulogic;
begin
    -- Synchronize asynchronous board inputs. Switches must be stable
    -- before KEY0 is pressed; per-bit synchronization is not atomic.
    p_sync : process (clk)
    begin
        if rising_edge(clk) then
            duty_ff1 <= duty_set;
            duty_ff2 <= duty_ff1;
            freq_ff1 <= freq_sel;
            freq_ff2 <= freq_ff1;
            apply_ff1 <= apply_n;
            apply_ff2 <= apply_ff1;
        end if;
    end process p_sync;

    -- Allow both synchronization stages to fill after reset.
    p_valid : process (clk, rst)
    begin
        if rst = '1' then
            valid_ff1 <= '0';
            valid_ff2 <= '0';
        elsif rising_edge(clk) then
            valid_ff1 <= '1';
            valid_ff2 <= valid_ff1;
        end if;
    end process p_valid;

    -- Capture a coherent request on each qualified button press.
    p_capture : process (clk, rst)
    begin
        if rst = '1' then
            duty_req  <= c_duty_reset;
            freq_req  <= c_freq_reset;
            apply_req <= '0';
            armed     <= '0';
        elsif rising_edge(clk) then
            apply_req <= '0';
            if valid_ff2 = '1' then
                if apply_ff2 = '1' then
                    armed <= '1';
                elsif apply_ff2 = '0' and armed = '1' then
                    if duty_ff2 > to_unsigned(c_duty_max, duty_ff2'length) then
                        duty_req <= c_duty_max;
                    else
                        duty_req <= to_integer(duty_ff2);
                    end if;
                    freq_req  <= to_integer(freq_ff2);
                    apply_req <= '1';
                    armed     <= '0';
                end if;
            end if;
        end if;
    end process p_capture;
end architecture rtl;
