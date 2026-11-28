library IEEE;
use IEEE.std_logic_1164.all;
use work.image_filter_package.all;

--------------------------------------------------------------------------------------
-- Description: Image Filter Median of Median Filter Unit.
--------------------------------------------------------------------------------------

entity filter is
    port (
        padded_rows     :   in  padded_row_arr(2 downto 0);
        filltered_row   :   out row
    );
end entity filter;

--------------------------------------------------------------------------------------
architecture arc_filter of filter is
    signal s_filltered_row :   row;

begin
    filltered_row <= s_filltered_row;

    gen_filter: for i in 0 to PADDED_ROW_PIXELS-3 generate
                s_filltered_row(i) <= median_of_median((padded_rows(0)(i),padded_rows(0)(i+1),padded_rows(0)(i+2),
                                                        padded_rows(1)(i),padded_rows(1)(i+1),padded_rows(1)(i+2),
                                                        padded_rows(2)(i),padded_rows(2)(i+1),padded_rows(2)(i+2)));
    end generate;
end architecture arc_filter;