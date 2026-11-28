library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description: Insert 3 rows simultaniously into a buffer for the filter operation
--   			on a full row.
--------------------------------------------------------------------------------------

entity buf is
port( 
		clk     : in std_logic;
		reset   : in std_logic;
		din     : in padded_row;
		dout	: out padded_row_arr(2 downto 0)
     );
end entity buf;

--------------------------------------------------------------------------------------
architecture arc_buf of buf is
    signal buffer_rows : padded_row_arr(2 downto 0);

begin
    dout <= buffer_rows;

    Buffer_Process: process(clk,reset) is
    begin
        if rising_edge(clk) then
            if reset = RESET_ACTIVE then
                buffer_rows <= (others => (others => (others => '0')));
            else
                buffer_rows(2) <= buffer_rows(1);
                buffer_rows(1) <= buffer_rows(0);
                buffer_rows(0) <= din;   
            end if;
        end if;
    end process Buffer_Process;
end architecture arc_buf;	 