library IEEE;
use IEEE.numeric_std.all;
use IEEE.std_logic_1164.all;


--------------------------------------------------
-- Package Declaration
--------------------------------------------------
package image_filter_package is

	constant RESET_ACTIVE : std_logic :=  '1';
	
	-- Constants --
    constant PIXEL_DEPTH		: integer := 5;								-- grayscale bit depth
    constant NUM_OF_ROWS   		: integer := 256;							-- num of rows
    constant ROW_PIXELS  		: integer := 256;							-- num of pixels in row
    constant ROW_BITS 			: integer := (PIXEL_DEPTH * ROW_PIXELS); 	-- num of bits in row (1280)
    constant PADDED_ROW_PIXELS 	: integer := ROW_PIXELS + 2;				-- num of pixels in padded row (258)
    constant BUFFER_ROWS 		: integer := 3; 	
	
	-- Types --
    subtype pixel 		is std_logic_vector(PIXEL_DEPTH-1 downto 0);
	type row			is array(ROW_PIXELS-1 downto 0) 		of pixel;
	type padded_row 	is array(PADDED_ROW_PIXELS-1 downto 0)	of pixel;
	type pixel_arr		is array(natural range<>) of pixel;
	type padded_row_arr is array(natural range<>) of padded_row;

	-- Functions --
	function median_of_3 		(d : pixel_arr(2 downto 0))					return pixel;
	function median_of_median	(d : pixel_arr(8 downto 0)) 				return pixel;
	function stdlogic_rowtype 	(d : std_logic_vector(ROW_BITS-1 downto 0)) return row;
	function rowtype_stdlogic	(row : row) 								return std_logic_vector; 
	
end package image_filter_package;


--------------------------------------------------
-- Package Body
--------------------------------------------------
package body image_filter_package is

    function median_of_3 (d : pixel_arr(2 downto 0)) return pixel is
        variable i0, i1, i2 : integer;
        variable middle_i : integer;
		
	begin
        i0 := to_integer(unsigned(d(0)));
        i1 := to_integer(unsigned(d(1)));
        i2 := to_integer(unsigned(d(2)));

        if ((i1 < i0 and i0 < i2) or (i2 < i0 and i0 < i1)) then
            middle_i := i0;
        elsif ((i0 < i1 and i1 < i2) or (i2 < i1 and i1 < i0)) then
            middle_i := i1;
        else
            middle_i := i2;
        end if;

        return pixel(to_unsigned(middle_i, PIXEL_DEPTH));
    end function median_of_3;


	function median_of_median (d : pixel_arr(8 downto 0)) return pixel is
        variable middle_pixel : pixel_arr(2 downto 0);
        variable result : pixel;
		
	begin
        -- compute median of each group of 3
        middle_pixel(0) := median_of_3(d(2 downto 0));
        middle_pixel(1) := median_of_3(d(5 downto 3));
        middle_pixel(2) := median_of_3(d(8 downto 6));
        
        -- compute median of medians
        result := median_of_3(middle_pixel(2 downto 0));
        
        return result;
    end function median_of_median;
	
	
	function stdlogic_rowtype (d : std_logic_vector(ROW_BITS-1 downto 0)) return row is
		variable row : row;
		
	begin
		for i in 0 to 255 loop
			-- Slices 5 bits and casts to pixel type
			row(i) := pixel(d((i*5)+4 downto (i*5)));
		end loop;
		
		return row;
	end function;


	function rowtype_stdlogic (row : row) return std_logic_vector is
		-- Variable for the final result: 256 pixels * 5 bits = 1280 bits
		variable vector : std_logic_vector(ROW_BITS-1 downto 0);
		
	begin
		for i in 0 to 255 loop
			-- Map the i-th pixel into the corresponding 5-bit slice of the vector.
			-- We cast 'row(i)' to std_logic_vector in case 'pixel' is a custom type.
			vector((i*5)+4 downto (i*5)) := std_logic_vector(row(i));
		end loop;
		
		return vector;
	end function;

end package body image_filter_package;