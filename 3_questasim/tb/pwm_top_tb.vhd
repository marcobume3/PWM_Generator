library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.pwm_pkg.all;
entity pwm_top_tb is end entity;
architecture sim of pwm_top_tb is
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
 dut: entity work.pwm_top port map(clk=>clk,duty_set=>duty_set,freq_sel=>freq_sel,apply_n=>apply_n,reset_n=>reset_n,pwm_out=>pwm_out,hex_out=>hex_out);
 process
 begin
 reset_n<='0'; wait for 45 ns; reset_n<='1';
 duty_set<=to_unsigned(100,7); freq_sel<=to_unsigned(3,2);
 for i in 1 to 10 loop wait until rising_edge(clk); end loop;
 wait until falling_edge(clk); apply_n<='0';
 for i in 1 to 8 loop wait until rising_edge(clk); end loop;
 wait until falling_edge(clk); apply_n<='1';
 wait until pwm_out='1' for 1 sec+1 ms;
 wait for 1 ns;
 assert pwm_out='1' report "top-level 100% PWM not high" severity failure;
 assert hex_out="111100110000001000000" report "display not 100" severity failure;
 reset_n<='0'; wait for 100 ns;
 assert pwm_out='0' and hex_out="100000010000001000000" report "top reset failed" severity failure;
 report "PASS pwm_top_tb"; passed <= true; wait for 1 ns; stop; wait;
 end process;
end architecture;
