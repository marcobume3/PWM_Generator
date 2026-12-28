library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.pwm_pkg.all;
entity reset_sync_tb is end entity;
architecture sim of reset_sync_tb is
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
 signal rst_out : std_ulogic;
 signal passed : boolean := false;
begin
 clk <= not clk after 10 ns;
 dut: entity work.reset_sync port map(clk=>clk,reset_n=>reset_n,rst=>rst_out);
 process
 begin
 reset_n <= '0'; wait for 2 ns;
 assert rst_out='1' report "async assertion failed" severity failure;
 wait until falling_edge(clk); reset_n<='1';
 wait until rising_edge(clk); wait for 1 ns;
 assert rst_out='1' report "reset released too early" severity failure;
 wait until rising_edge(clk); wait for 1 ns;
 assert rst_out='0' report "reset not released after two clocks" severity failure;
 report "PASS reset_sync_tb"; passed <= true; wait for 1 ns; stop; wait;
 end process;
end architecture;
