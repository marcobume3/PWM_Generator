-- PWM Generator | DE10-Lite | DS-04
library ieee;
use ieee.std_logic_1164.all;
use work.pwm_pkg.all;

entity display_ctrl is
    port (
        duty_active : in  t_duty;
        hex_out     : out t_hex_out
    );
end entity display_ctrl;

architecture rtl of display_ctrl is
    subtype t_digit is natural range 0 to 9;
    subtype t_segments is std_ulogic_vector(6 downto 0);

    -- Active-low segment encoding, bit order gfedcba.
    function decode_digit(digit : t_digit) return t_segments is
    begin
        case digit is
            when 0 => return "1000000";
            when 1 => return "1111001";
            when 2 => return "0100100";
            when 3 => return "0110000";
            when 4 => return "0011001";
            when 5 => return "0010010";
            when 6 => return "0000010";
            when 7 => return "1111000";
            when 8 => return "0000000";
            when 9 => return "0010000";
        end case;
    end function decode_digit;
begin
    p_display : process (duty_active)
        variable v_hundreds : t_digit;
        variable v_tens     : t_digit;
        variable v_ones     : t_digit;
        variable v_rest     : natural range 0 to 99;
    begin
        if duty_active = 100 then
            v_hundreds := 1;
            v_rest := 0;
        else
            v_hundreds := 0;
            v_rest := duty_active;
        end if;

        -- Decimal conversion with fixed thresholds.
        if v_rest >= 90 then v_tens := 9;
        elsif v_rest >= 80 then v_tens := 8;
        elsif v_rest >= 70 then v_tens := 7;
        elsif v_rest >= 60 then v_tens := 6;
        elsif v_rest >= 50 then v_tens := 5;
        elsif v_rest >= 40 then v_tens := 4;
        elsif v_rest >= 30 then v_tens := 3;
        elsif v_rest >= 20 then v_tens := 2;
        elsif v_rest >= 10 then v_tens := 1;
        else v_tens := 0;
        end if;
        v_ones := v_rest - 10 * v_tens;

        hex_out <= decode_digit(v_hundreds) &
                   decode_digit(v_tens) & decode_digit(v_ones);
    end process p_display;
end architecture rtl;
