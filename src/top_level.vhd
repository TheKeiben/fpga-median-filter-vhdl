library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all; 
use work.image_filter_package.all; 

-- ====================================================
-- Median of Median Image Filter Simulation
-- Testing whole state machine flow with buffer,
-- read/write from ROM to RAM, and timing.
-- ====================================================


entity top_level is
    port(
        clk         : in std_logic;
        rst         : in std_logic;		--('1' = Reset)
        start       : in std_logic;
        done        : out std_logic  
	);

    attribute altera_chip_pin_lc: string;
    attribute altera_chip_pin_lc of clk  : signal is "Y2";
    attribute altera_chip_pin_lc of rst  : signal is "AB28";
	attribute altera_chip_pin_lc of start: signal is "AC28";
    attribute altera_chip_pin_lc of done : signal is "E21";
	
end entity top_level;

--------------------------------------------------------------------------------------
architecture arc_top_level of top_level is

    -- Internal Signals
    signal s_clear      : std_logic;
    signal s_rom_en     : std_logic;
    signal s_ram_en     : std_logic;
    signal s_start_ram  : std_logic;
    signal s_stop_rom   : std_logic;
    signal s_end_flag   : std_logic;
    signal s_rst_n      : std_logic; 
    signal s_rom_addr   : std_logic_vector(7 downto 0);
    signal s_ram_addr   : std_logic_vector(7 downto 0);
    
    -- Data Pipeline Signals
    signal s_rom_data_out_vec_R : std_logic_vector(ROW_BITS-1 downto 0);
	signal s_rom_data_out_vec_G : std_logic_vector(ROW_BITS-1 downto 0);
	signal s_rom_data_out_vec_B : std_logic_vector(ROW_BITS-1 downto 0);
	
    signal s_rom_row_R        	: row;
	signal s_rom_row_G        	: row;
	signal s_rom_row_B        	: row;
	
    signal s_padded_row_R     	: padded_row;
	signal s_padded_row_G    	: padded_row;
	signal s_padded_row_B     	: padded_row;
	
    signal s_unpadded_row_R     : row;	-- unpad signal for debugging pipe without filter
	signal s_unpadded_row_G     : row;	-- unpad signal for debugging pipe without filter
	signal s_unpadded_row_B     : row;	-- unpad signal for debugging pipe without filter

    signal s_buffer_out_R   	: padded_row_arr(2 downto 0);
	signal s_buffer_out_G   	: padded_row_arr(2 downto 0); 
    signal s_buffer_out_B   	: padded_row_arr(2 downto 0); 
	
	signal s_filtered_row_R     : row;
	signal s_filtered_row_G     : row;
	signal s_filtered_row_B     : row;
	
    signal s_ram_data_in_vec_R  : std_logic_vector(ROW_BITS-1 downto 0);
	signal s_ram_data_in_vec_G  : std_logic_vector(ROW_BITS-1 downto 0);
	signal s_ram_data_in_vec_B  : std_logic_vector(ROW_BITS-1 downto 0);
	

begin

    -- 1. Control Unit (CU)
    U_CU : entity work.CU
    port map(
        clk       => clk,
        rst       => rst,
        start     => start,
        start_ram => s_start_ram,
        stop_rom  => s_stop_rom,
        end_flag  => s_end_flag,
        clear     => s_clear,
        rom_en    => s_rom_en,
        ram_en    => s_ram_en,
        done      => done
    );

    -- 2. Operational Unit (OU)
    U_OU : entity work.ou
    port map(
        clk       => clk,
        rst       => rst,
        clear     => s_clear,
        rom_en    => s_rom_en,
        ram_en    => s_ram_en,
        start_ram => s_start_ram,
        stop_rom  => s_stop_rom,
        end_flag  => s_end_flag,
        rom_addr  => s_rom_addr,
        ram_addr  => s_ram_addr
    );
	
---------------------------ROM-----------------------------------
    U_ROM_R : entity work.ROM_R
    port map(
        address => s_rom_addr,
        clock   => clk,
        q       => s_rom_data_out_vec_R,
        aclr    => rst 
    );
	s_rom_row_R <= stdlogic_rowtype(s_rom_data_out_vec_R);
	 
    U_ROM_G : entity work.ROM_G
    port map(
        address => s_rom_addr,
        clock   => clk,
        q       => s_rom_data_out_vec_G,
        aclr    => rst 
    );
    s_rom_row_G <= stdlogic_rowtype(s_rom_data_out_vec_G);

    U_ROM_B : entity work.ROM_B
    port map(
        address => s_rom_addr,
        clock   => clk,
        q       => s_rom_data_out_vec_B,
        aclr    => rst
    );
    s_rom_row_B <= stdlogic_rowtype(s_rom_data_out_vec_B);
	
 ------------------------Row Pad-------------------------------------   
    U_ROW_PAD_R : entity work.row_pad
    port map(
        din   => s_rom_row_R,
        dout  => s_padded_row_R
    );
	 
	 U_ROW_PAD_G : entity work.row_pad
    port map(
        din   => s_rom_row_G,
        dout  => s_padded_row_G
    );
	 
	 U_ROW_PAD_B : entity work.row_pad
    port map(
        din   => s_rom_row_B,
        dout  => s_padded_row_B
    );
	 
------------------------Buffer-------------------------------------  
    U_BUFFER_R : entity work.buf
    port map(
        clk     => clk,
        reset   => rst,
        din     => s_padded_row_R,
        dout    => s_buffer_out_R
    );
	 
	U_BUFFER_G : entity work.buf
    port map(
        clk     => clk,
        reset   => rst,
        din     => s_padded_row_G,
        dout    => s_buffer_out_G
    );
	 
	U_BUFFER_B : entity work.buf
    port map(
        clk     => clk,
        reset   => rst,
        din     => s_padded_row_B,
        dout    => s_buffer_out_B
    );
    
------------------------Filter------------------------------------- 	 
    U_FILTER_R : entity work.filter
    port map(
        padded_rows     => s_buffer_out_R,
        filltered_row   => s_filtered_row_R
    );
	
	U_FILTER_G : entity work.filter
    port map(
        padded_rows     => s_buffer_out_G,
        filltered_row   => s_filtered_row_G
    );
	
	U_FILTER_B : entity work.filter
    port map(
        padded_rows     => s_buffer_out_B,
        filltered_row   => s_filtered_row_B
    );

 ------------------------ Row Unpad -------------------------------------   
--	For debugging pipe without filter

	-- U_ROW_UNPAD_R : entity work.row_unpad
	-- port map(
       -- din   => s_buffer_out_R,
       -- dout  => s_unpadded_row_R
	-- );
	 
	-- U_ROW_UNPAD_G : entity work.row_unpad
	-- port map(
       -- din   => s_buffer_out_G,
       -- dout  => s_unpadded_row_G
	-- );
	
	-- U_ROW_UNPAD_B : entity work.row_unpad
	-- port map(
       -- din   => s_buffer_out_B,
       -- dout  => s_unpadded_row_B
	-- );
	
------------------------RAM-------------------------------------
--	For debugging pipe without filter
--  s_ram_data_in_vec_R <= rowtype_stdlogic(s_unpadded_row_R);
--	s_ram_data_in_vec_G <= rowtype_stdlogic(s_unpadded_row_G);
--	s_ram_data_in_vec_B <= rowtype_stdlogic(s_unpadded_row_B);

--	Comment out when debugging pipe without filter
    s_ram_data_in_vec_R <= rowtype_stdlogic(s_filtered_row_R);
	s_ram_data_in_vec_G <= rowtype_stdlogic(s_filtered_row_G);
	s_ram_data_in_vec_B <= rowtype_stdlogic(s_filtered_row_B);
	 
    U_RAM_R : entity work.RAM_R
    port map(
        address => s_ram_addr,
        clock   => clk,
        data    => s_ram_data_in_vec_R,
        wren    => s_ram_en,
        q       => open, 
        aclr    => rst
    );
	 
	 U_RAM_G : entity work.RAM_G
    port map(
        address => s_ram_addr,
        clock   => clk,
        data    => s_ram_data_in_vec_G,
        wren    => s_ram_en,
        q       => open, 
        aclr    => rst 
    );
	 
	 U_RAM_B : entity work.RAM_B
    port map(
        address => s_ram_addr,
        clock   => clk,
        data    => s_ram_data_in_vec_B,
        wren    => s_ram_en,
        q       => open, 
        aclr    => rst
    );
    
end architecture arc_top_level;