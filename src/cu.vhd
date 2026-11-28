library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;
use work.image_filter_package.all; 

--------------------------------------------------------------------------------------
-- Description: Image Filter Control Unit.
--------------------------------------------------------------------------------------

entity cu is
	port(
		clk, rst	:	in	std_logic;	-- clock and reset
		start		:	in	std_logic;	-- start operation status
		start_ram	: 	in	std_logic;	-- start RAM accumilation
		stop_rom	:	in 	std_logic;	-- stop ROM accumilation
		end_flag	:	in 	std_logic;	-- full RAM status
		clear		: 	out	std_logic;  -- reset ROM and RAM address counters
		rom_en		:	out	std_logic;  -- enable ROM read
		ram_en		:	out	std_logic;	-- enable RAM write
		done		:	out	std_logic	-- operation done status
	);
end entity cu;

--------------------------------------------------------------------------------------
architecture arc_cu of cu is
	type state_type is (Y0, Y1, Y2, Y3);
	signal cs:	state_type;				-- current state
	
begin
	State_Process: process(clk,rst) is
	begin
		if (rst= RESET_ACTIVE) then
			cs			<= Y0;
			done		<= '0';
			
		elsif rising_edge(clk) then
			case cs is
				when Y0 =>
					done	<= '0';
					if (start = '1') then
						cs		<= Y1;
					end if;
					
				when Y1 =>
					if (start_ram = '1') then
						cs		<= Y2;
					end if;
					
				when Y2 =>
					if (stop_rom = '1') then
						cs		<= Y3;
					end if;
					
				when Y3 =>
					if (end_flag = '1')	then
						cs		<= Y0;
						done	<= '1';
					end if;
			end case;
		end if;
	end process State_Process;
	
	Control_Process: process(cs, start) is
	begin
		case cs is
			when Y0 =>
				if (start = '0') then
					clear	<= '0';
					rom_en 	<= '0';
					ram_en 	<= '0';
				else
					clear	<= '1';
					rom_en 	<= '0';
					ram_en 	<= '0';
				end if;

			when Y1 =>
				clear	<= '0';
				rom_en 	<= '1';
				ram_en 	<= '0';
			
			when Y2 =>
				clear	<= '0';
				rom_en 	<= '1';
				ram_en 	<= '1';
				
			when Y3 =>
				clear	<= '0';
				rom_en 	<= '0';
				ram_en 	<= '1';
		end case;
	end process Control_Process;
	
end architecture arc_cu;