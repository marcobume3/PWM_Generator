library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.pwm_pkg.all;
entity display_ctrl_tb is end entity;
architecture sim of display_ctrl_tb is
 signal clk : std_ulogic := '0';
 signal rst : std_ulogic := '1';
 signal reset_n : std_ulogic := '1';
 signal apply_n : std_ulogic := '1';
 signal duty_set : t_duty_set := (others => '0');
 signal freq_sel : t_freq_sel := (others => '0');
 signal duty_req : t_duty;
 signal freq_req : t_freq_code;
 signal apply_req : std_ulogic;
 signal duty_active : t_duty;
 signal pwm_out : std_ulogic;
 signal hex_out : t_hex_out;

 signal passed : boolean := false;
begin
 clk <= not clk after 10 ns;
 dut: entity work.display_ctrl port map(duty_active=>duty_active,hex_out=>hex_out);
 process
   subtype seg_t is std_ulogic_vector(6 downto 0);
   type table_t is array(0 to 9) of seg_t;
   constant digits : table_t := ("1000000","1111001","0100100","0110000","0011001","0010010","0000010","1111000","0000000","0010000");
 begin
   for i in 0 to 100 loop
     duty_active<=i; wait for 1 ns;
     assert hex_out = (digits(i/100) & digits((i/10) mod 10) & digits(i mod 10))
       report "incorrect display for " & integer'image(i) severity failure;
   end loop;
   report "PASS display_ctrl_tb"; passed <= true; wait for 1 ns; stop; wait;
 end process;
end architecture;
