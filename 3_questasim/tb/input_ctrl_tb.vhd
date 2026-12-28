library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
use work.pwm_pkg.all;
entity input_ctrl_tb is end entity;
architecture sim of input_ctrl_tb is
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
 dut: entity work.input_ctrl port map(clk=>clk,rst=>rst,duty_set=>duty_set,freq_sel=>freq_sel,apply_n=>apply_n,duty_req=>duty_req,freq_req=>freq_req,apply_req=>apply_req);
 process
   procedure cycles(n : positive) is
   begin
     for i in 1 to n loop wait until rising_edge(clk); wait for 1 ns; end loop;
   end procedure;
   variable pulses : natural;
 begin
   cycles(3); rst<='0'; cycles(8);
   for f in 0 to 3 loop
     for d in 0 to 127 loop
       duty_set<=to_unsigned(d,7); freq_sel<=to_unsigned(f,2);
       for i in 1 to 8 loop
         cycles(1); assert apply_req='0' report "unsolicited apply" severity failure;
       end loop;
       apply_n<='0'; pulses:=0;
       for i in 1 to 8 loop
         cycles(1);
         if apply_req='1' then
           pulses:=pulses+1;
           if d>100 then assert duty_req=100 severity failure;
           else assert duty_req=d severity failure; end if;
           assert freq_req=f severity failure;
         end if;
       end loop;
       assert pulses=1 report "expected exactly one apply pulse" severity failure;
       apply_n<='1'; cycles(8);
     end loop;
   end loop;
   report "PASS input_ctrl_tb"; passed <= true; wait for 1 ns; stop; wait;
 end process;
end architecture;
