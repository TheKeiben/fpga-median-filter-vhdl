library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;
use std.textio.all;
use ieee.std_logic_textio.all;
use ieee.numeric_std.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description: Image Filter Operational Unit.
--------------------------------------------------------------------------------------

entity ou is
	port(
		clk, rst	:	in	std_logic;						-- clock and reset
		clear		: 	in	std_logic;  					-- reset ROM and RAM counters
		rom_en		:	in	std_logic;  					-- enable ROM read 
		ram_en		:	in	std_logic;						-- enable RAM write				
		start_ram	: 	out	std_logic;  					-- start RAM accumilation
		stop_rom	:	out std_logic;						-- stop ROM accumilation
		end_flag	:	out	std_logic;						-- full RAM status
		rom_addr	:	out std_logic_vector(7 downto 0);  	-- ROM current address
		ram_addr	:	out std_logic_vector(7 downto 0)  	-- RAM current address
	);
end entity ou;

--------------------------------------------------------------------------------------
architecture arc_ou of ou is
	signal rom_acc	: std_logic_vector(7 downto 0);			-- ROM address counter
	signal ram_acc	: std_logic_vector(7 downto 0);			-- RAM address counter
	
begin
	rom_addr	<= rom_acc;
	ram_addr	<= ram_acc;
	start_ram	<= '1' when rom_acc = x"03" else '0';
	stop_rom	<= '1' when rom_acc = std_logic_vector(to_unsigned(ROW_PIXELS-2, 8)) else '0';
	end_flag	<= '1' when ram_acc = std_logic_vector(to_unsigned(ROW_PIXELS-1, 8)) else '0';

	Operation_Process: process(clk,rst) is
	begin
		if (rst=RESET_ACTIVE) then
			rom_acc		<= (others => '0');
			ram_acc		<= (others => '0');
			
		elsif rising_edge(clk) then

			if (clear = '1') then
				rom_acc		<= x"01";
				ram_acc		<= (others => '0');
			end if;
			
			if (rom_en = '1') then
				rom_acc <= rom_acc + 1;
			end if;
			
			if (ram_en = '1') then
				ram_acc <= ram_acc + 1;
			end if;
		end if;
	end process Operation_Process;
end architecture arc_ou;