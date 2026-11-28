library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;
use std.textio.all;
use ieee.std_logic_textio.all;
use ieee.numeric_std.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description:
--				ImageFilter State-Machine Testbench
-- 				Testing whole state machine flow with buffer,
-- 				read/write from ROM to RAM, and timing.
--------------------------------------------------------------------------------------

entity image_filter_tb is
end entity image_filter_tb;

--------------------------------------------------------------------------------------
architecture arc_image_filter_tb of image_filter_tb is
	signal clk		: 	std_logic						:= '0';				-- clock signal
	signal rst		:	std_logic						:= '1';				-- reset signal
	signal start	:	std_logic						:= '0';
	signal done		:	std_logic;
	
		
begin
	top_level_DUT: entity work.top_level		
		port map(
			clk 	=> clk,
			rst 	=> rst,
			start 	=> start,
			done	=> done
		);
		
	rst <= '0' after 50 ns;
	clk <= not clk after 5 ns;
	 
	WaveGen_Process: process is		
	begin
		wait until falling_edge(rst);
		wait until rising_edge(clk);
		
		
		start <= '1';
		wait until rising_edge(clk);
		start <= '0';
		wait until falling_edge(done);
		wait;
	end process WaveGen_Process;
		
end architecture arc_image_filter_tb;