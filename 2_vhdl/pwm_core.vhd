-- PWM Generator | DE10-Lite | DS-03
library ieee;
use ieee.std_logic_1164.all;
use work.pwm_pkg.all;

entity pwm_core is
    port (
        clk         : in  std_ulogic;
        rst         : in  std_ulogic;
        duty_req    : in  t_duty;
        freq_req    : in  t_freq_code;
        apply_req   : in  std_ulogic;
        duty_active : out t_duty;
        pwm_out     : out std_ulogic
    );
end entity pwm_core;

architecture rtl of pwm_core is
    signal tick_cnt      : t_tick_cnt;
    signal phase_cnt     : t_phase_cnt;
    signal step_ticks    : t_step_ticks;
    signal step_end      : std_ulogic;
    signal period_end    : std_ulogic;
    signal duty_active_r : t_duty;
    signal freq_active   : t_freq_code;
    signal duty_pending  : t_duty;
    signal freq_pending  : t_freq_code;
    signal pending_valid : std_ulogic;
begin
    step_ticks <= c_step_ticks(freq_active);
    step_end <= '1' when tick_cnt = step_ticks - 1 else '0';
    period_end <= '1' when rst = '0' and step_end = '1' and
                          phase_cnt = c_pwm_steps - 1 else '0';
    duty_active <= duty_active_r;

    p_pwm : process (clk, rst)
        variable v_phase : t_phase_cnt;
        variable v_duty  : t_duty;
        variable v_freq  : t_freq_code;
    begin
        if rst = '1' then
            tick_cnt      <= 0;
            phase_cnt     <= 0;
            duty_active_r <= c_duty_reset;
            freq_active   <= c_freq_reset;
            duty_pending  <= c_duty_reset;
            freq_pending  <= c_freq_reset;
            pending_valid <= '0';
            pwm_out       <= '0';
        elsif rising_edge(clk) then
            -- Default next state: retain current phase and active settings.
            v_phase := phase_cnt;
            v_duty  := duty_active_r;
            v_freq  := freq_active;

            -- Count exactly step_ticks clock cycles per section.
            if step_end = '1' then
                tick_cnt <= 0;
                if period_end = '1' then
                    v_phase := 0;
                else
                    v_phase := phase_cnt + 1;
                end if;
            else
                tick_cnt <= tick_cnt + 1;
            end if;

            -- Commit both settings together at the period boundary.
            -- A new request on that edge takes precedence over pending data.
            if period_end = '1' then
                if apply_req = '1' then
                    v_duty := duty_req;
                    v_freq := freq_req;
                elsif pending_valid = '1' then
                    v_duty := duty_pending;
                    v_freq := freq_pending;
                end if;
                pending_valid <= '0';
            elsif apply_req = '1' then
                duty_pending  <= duty_req;
                freq_pending  <= freq_req;
                pending_valid <= '1';
            end if;

            phase_cnt     <= v_phase;
            duty_active_r <= v_duty;
            freq_active   <= v_freq;

            -- Register the output using the NEXT state, not the old state.
            if v_phase < v_duty then
                pwm_out <= '1';
            else
                pwm_out <= '0';
            end if;
        end if;
    end process p_pwm;
end architecture rtl;
