library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pwm_pkg.all;

entity de10_lite_top is
    port (
        MAX10_CLK1_50 : in  std_ulogic;
        SW            : in  std_ulogic_vector(9 downto 0);
        KEY           : in  std_ulogic_vector(1 downto 0);
        LEDR          : out std_ulogic_vector(9 downto 0);
        HEX0          : out std_ulogic_vector(7 downto 0);
        HEX1          : out std_ulogic_vector(7 downto 0);
        HEX2          : out std_ulogic_vector(7 downto 0);
        HEX3          : out std_ulogic_vector(7 downto 0);
        HEX4          : out std_ulogic_vector(7 downto 0);
        HEX5          : out std_ulogic_vector(7 downto 0)
    );
end entity de10_lite_top;

architecture rtl of de10_lite_top is

    signal pwm_signal : std_ulogic;
    signal hex_signal : t_hex_out;

begin

    i_pwm_top : entity work.pwm_top
        port map (
            clk      => MAX10_CLK1_50,
            duty_set => unsigned(SW(6 downto 0)),
            freq_sel => unsigned(SW(9 downto 8)),
            apply_n  => KEY(0),
            reset_n  => KEY(1),
            pwm_out  => pwm_signal,
            hex_out  => hex_signal
        );

    -- PWM output and unused LEDs
    LEDR(0)          <= pwm_signal;
    LEDR(9 downto 1) <= (others => '0');

    -- Active-low seven-segment displays
    -- Bit 7: decimal point disabled
    HEX0 <= '1' & hex_signal(6 downto 0);
    HEX1 <= '1' & hex_signal(13 downto 7);
    HEX2 <= '1' & hex_signal(20 downto 14);

    -- Disable unused displays
    HEX3 <= (others => '1');
    HEX4 <= (others => '1');
    HEX5 <= (others => '1');

end architecture rtl;
