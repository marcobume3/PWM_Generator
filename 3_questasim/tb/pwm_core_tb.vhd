library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.pwm_pkg.all;
entity pwm_core_tb is end entity;
architecture sim of pwm_core_tb is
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
 dut: entity work.pwm_core port map(clk=>clk,rst=>rst,duty_req=>duty_req,freq_req=>freq_req,apply_req=>apply_req,duty_active=>duty_active,pwm_out=>pwm_out);
 process
   type periods_t is array(0 to 3) of time;
   constant periods : periods_t := (1 sec,100 ms,10 ms,1 ms);
   procedure request(d : natural; f : natural) is
   begin
     wait until falling_edge(clk); duty_req<=d; freq_req<=f; apply_req<='1';
     wait until falling_edge(clk); apply_req<='0';
   end procedure;
   procedure measure(d : natural; p : time) is
     variable start_t : time;
   begin
     wait until pwm_out='1' for p+20 ns;
     assert pwm_out='1' report "missing rising edge" severity failure;
     start_t:=now;
     wait until pwm_out='0' for p+20 ns;
     assert pwm_out='0' and now-start_t=(p/100)*d report "wrong high duration" severity failure;
     wait until pwm_out='1' for p+20 ns;
     assert pwm_out='1' and now-start_t=p report "wrong period" severity failure;
   end procedure;
   procedure activate(d : natural; f : natural; old_p : time) is
   begin
     request(d,f);
     if duty_active/=d then wait until duty_active=d for old_p+40 ns; end if;
     assert duty_active=d report "parameter update timeout" severity failure;
   end procedure;
 begin
   duty_req<=0; freq_req<=0; apply_req<='0';
   wait until falling_edge(clk); rst<='0';
   -- First boundary is at 1 second, not 1 millisecond.
   request(50,0);
   wait for 500 ms;
   assert duty_active=0 and pwm_out='0' report "early apply" severity failure;
   wait until duty_active=50 for 501 ms;
   assert duty_active=50 report "initial boundary missing" severity failure;
   measure(50,periods(0));
   for f in 1 to 3 loop
     activate(50+f,f,periods(f-1));
     measure(50+f,periods(f));
   end loop;
   activate(1,3,1 ms); measure(1,1 ms);
   activate(99,3,1 ms); measure(99,1 ms);
   activate(0,3,1 ms);
   wait until pwm_out/='0' for 2 ms;
   assert pwm_out='0' report "0 percent not constant low" severity failure;
   activate(100,3,1 ms);
   wait until pwm_out/='1' for 2 ms;
   assert pwm_out='1' report "100 percent not constant high" severity failure;
   activate(50,3,1 ms); measure(50,1 ms);
   -- measure returns at a rising edge (period boundary).
   request(20,3); request(30,3);
   wait for 100 us;
   assert duty_active=50 report "mid-period update" severity failure;
   wait until duty_active=30 for 1 ms;
   assert duty_active=30 report "latest request did not win" severity failure;
   -- duty_active just changed at a period boundary; next is 1 ms later.
   request(40,3);
   -- request returns at the second falling edge (30 ns after boundary).
   wait for 1 ms-40 ns;
   duty_req<=60; freq_req<=3; apply_req<='1';
   wait until rising_edge(clk); wait for 1 ns;
   assert duty_active=60 report "same-boundary request must win" severity failure;
   apply_req<='0';
   rst<='1'; wait until rising_edge(clk); wait for 1 ns;
   assert duty_active=0 and pwm_out='0' report "reset during operation failed" severity failure;
   report "PASS pwm_core_tb"; passed <= true; wait for 1 ns; stop; wait;
 end process;
end architecture;
