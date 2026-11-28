library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description: Remove edges of a padded row for debugging without the filter operation. 
--				*To restore original row size.
--------------------------------------------------------------------------------------

entity row_unpad is
port(
		din		: in padded_row_arr(2 downto 0);
		dout	: out row
     );
end entity row_unpad;

--------------------------------------------------------------------------------------
architecture arc_row_unpad of row_unpad is
    signal row : row;

begin		
	dout <= row;

	RowUnPad_Process: process(din) is 
	begin
		for i in 0 to ROW_PIXELS-1 loop		-- copy row pixels without edges
			row(i) <= din(1)(i+1);
		end loop;
	end process RowUnPad_Process;
	
end architecture arc_row_unpad;	 