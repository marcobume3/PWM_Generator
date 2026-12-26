-- PWM Generator | DE10-Lite | Advanced RTL Design
-- Shared constants and constrained subtypes (SD-DD / DS-05).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package pwm_pkg is
    constant c_clk_freq  : positive := 50_000_000;
    constant c_pwm_steps : positive := 100;
    constant c_duty_max  : natural  := 100;

    subtype t_duty_set  is unsigned(6 downto 0);
    subtype t_freq_sel  is unsigned(1 downto 0);
    subtype t_duty      is natural range 0 to c_duty_max;
    subtype t_freq_code is natural range 0 to 3;
    subtype t_phase_cnt is natural range 0 to c_pwm_steps - 1;
    subtype t_hex_out   is std_ulogic_vector(20 downto 0);

    -- Nominal system-clock cycles per one-percent section.
    constant c_step_ticks_1hz   : positive := c_clk_freq / (c_pwm_steps * 1);
    constant c_step_ticks_10hz  : positive := c_clk_freq / (c_pwm_steps * 10);
    constant c_step_ticks_100hz : positive := c_clk_freq / (c_pwm_steps * 100);
    constant c_step_ticks_1khz  : positive := c_clk_freq / (c_pwm_steps * 1000);

    subtype t_tick_cnt is natural range 0 to c_step_ticks_1hz - 1;
    subtype t_step_ticks is natural range c_step_ticks_1khz to c_step_ticks_1hz;
    type t_step_ticks_table is array (t_freq_code) of t_step_ticks;
    constant c_step_ticks : t_step_ticks_table := (
        0 => c_step_ticks_1hz,
        1 => c_step_ticks_10hz,
        2 => c_step_ticks_100hz,
        3 => c_step_ticks_1khz
    );

    constant c_duty_reset : t_duty := 0;
    constant c_freq_reset : t_freq_code := 0;
end package pwm_pkg;
