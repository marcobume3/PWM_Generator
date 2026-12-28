-- PWM Generator | DE10-Lite | DS-05
-- Structural top-level: no additional functional logic.
library ieee;
use ieee.std_logic_1164.all;
use work.pwm_pkg.all;

entity pwm_top is
    port (
        clk      : in  std_ulogic;
        duty_set : in  t_duty_set;
        freq_sel : in  t_freq_sel;
        apply_n  : in  std_ulogic;
        reset_n  : in  std_ulogic;
        pwm_out  : out std_ulogic;
        hex_out  : out t_hex_out
    );
end entity pwm_top;

architecture rtl of pwm_top is
    component reset_sync is
        port (
            clk     : in  std_ulogic;
            reset_n : in  std_ulogic;
            rst     : out std_ulogic
        );
    end component;

    component input_ctrl is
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
    end component;

    component pwm_core is
        port (
            clk         : in  std_ulogic;
            rst         : in  std_ulogic;
            duty_req    : in  t_duty;
            freq_req    : in  t_freq_code;
            apply_req   : in  std_ulogic;
            duty_active : out t_duty;
            pwm_out     : out std_ulogic
        );
    end component;

    component display_ctrl is
        port (
            duty_active : in  t_duty;
            hex_out     : out t_hex_out
        );
    end component;

    signal rst         : std_ulogic;
    signal duty_req    : t_duty;
    signal freq_req    : t_freq_code;
    signal apply_req   : std_ulogic;
    signal duty_active : t_duty;
begin
    i_reset_sync : reset_sync
        port map (
            clk     => clk,
            reset_n => reset_n,
            rst     => rst
        );

    i_input_ctrl : input_ctrl
        port map (
            clk       => clk,
            rst       => rst,
            duty_set  => duty_set,
            freq_sel  => freq_sel,
            apply_n   => apply_n,
            duty_req  => duty_req,
            freq_req  => freq_req,
            apply_req => apply_req
        );

    i_pwm_core : pwm_core
        port map (
            clk         => clk,
            rst         => rst,
            duty_req    => duty_req,
            freq_req    => freq_req,
            apply_req   => apply_req,
            duty_active => duty_active,
            pwm_out     => pwm_out
        );

    i_display_ctrl : display_ctrl
        port map (
            duty_active => duty_active,
            hex_out     => hex_out
        );
end architecture rtl;
