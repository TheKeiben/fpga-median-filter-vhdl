library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description: Pad edge pixels of a row. *For operating filter on edge pixels.
--------------------------------------------------------------------------------------

entity row_pad is
port(
		din		: in row;
		dout	: out padded_row
     );
end entity row_pad;

--------------------------------------------------------------------------------------
architecture arc_row_pad of row_pad is
    signal padded_row: padded_row;

begin		
		dout <= padded_row;

		RowPad_Process: process(din) is 
		begin
			 padded_row(0) <= din(0);								-- pad first pixel

			 for i in 0 to ROW_PIXELS-1 loop						-- copy row pixels
				  padded_row(i+1) <= din(i);
			 end loop;
			 
			 padded_row(PADDED_ROW_PIXELS-1) <= din(ROW_PIXELS-1);	-- pad last pixel
		end process RowPad_Process;
		
end architecture arc_row_pad;	 