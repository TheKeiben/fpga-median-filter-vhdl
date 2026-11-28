
% ============================================================
% RGB RAW -> THREE FPGA MEMORY INITIALIZATION FILES (MIF)
% ============================================================
%
% Converts an interleaved RGB RAW image into three separate
% Intel/Quartus MIF files:
%
%   R_out.mif  - Red channel
%   G_out.mif  - Green channel
%   B_out.mif  - Blue channel
%
% MEMORY ORGANIZATION:
%   One complete image row is stored in one memory address.
%   Each pixel is represented by pixel_bits bits.
%
%   MIF WIDTH = image width * pixel_bits
%   MIF DEPTH = image height
%
% Example: 256x256 image, 5-bit pixels:
%   WIDTH = 256 * 5 = 1280 bits
%   DEPTH = 256 addresses
%
% INPUT RAW FORMAT:
%   RGB24 (8 bits per channel)
%   Interleaved: R1 G1 B1 R2 G2 B2 ...
%
% OUTPUT MIF FORMAT:
%   ADDRESS_RADIX = BIN
%   DATA_RADIX = BIN
%
% ============================================================
% HOW TO USE:
% ============================================================
%
% 1. Place the RGB RAW file in the MATLAB working directory.
%
% 2. Configure the USER SETTINGS section.
%
% 3. Run the script.
%
% 4. Three MIF files will be generated, one for each channel.
%
% ============================================================
% IMPORTANT:
%   Pixels are packed continuously, MSB first.
%   The first pixel in each row occupies the most significant
%   pixel group of the MIF data word.
%
% ============================================================

clc;
clear;
close all;

%% ===========================================================
% 1. USER SETTINGS - CHANGE ONLY THIS SECTION
% ============================================================

% Input RAW image
input_raw = 'noisy_rgb.raw';

% Output MIF files
r_mif = 'R_out.mif';
g_mif = 'G_out.mif';
b_mif = 'B_out.mif';

% Image dimensions
width  = 256;
height = 256;

% Input RAW channel depth
input_bits = 8;

% FPGA output pixel depth per channel
pixel_bits = 5;

% Output pixel scaling
% true  = scale full input range to full output range
% false = keep the numerical pixel values unchanged
scale_pixels = true;

% Address starting value
start_address = 0;

%% ===========================================================
% 2. CALCULATE MIF MEMORY PARAMETERS
% ============================================================

num_pixels = width * height;

mif_width = width * pixel_bits;
mif_depth = height;

address_bits = max(1, ceil(log2(mif_depth)));

fprintf('\n====================================\n');
fprintf('       RAW TO MIF CONVERTER\n');
fprintf('====================================\n');

fprintf('Image dimensions : %d x %d\n', width, height);
fprintf('Input bits       : %d\n', input_bits);
fprintf('Pixel bits       : %d\n', pixel_bits);
fprintf('MIF WIDTH        : %d bits\n', mif_width);
fprintf('MIF DEPTH        : %d words\n', mif_depth);
fprintf('Address bits     : %d\n', address_bits);

%% ===========================================================
% 3. READ RGB RAW FILE
% ============================================================

fid = fopen(input_raw, 'rb');

assert(fid ~= -1, 'Cannot open RAW input file.');

raw_data = fread(fid, inf, 'uint8=>uint8');

fclose(fid);

% Verify input file size
expected_bytes = num_pixels * 3 * (input_bits / 8);

assert(numel(raw_data) == expected_bytes, ...
    'RAW file size does not match configured image dimensions.');

% Separate interleaved RGB channels
pixels = reshape(raw_data, 3, []).';

R = pixels(:, 1);
G = pixels(:, 2);
B = pixels(:, 3);

%% ===========================================================
% 4. SCALE PIXEL VALUES TO FPGA BIT DEPTH
% ============================================================

max_input = double(2^input_bits - 1);
max_output = double(2^pixel_bits - 1);

if scale_pixels

    R = uint32(round(double(R) * max_output / max_input));
    G = uint32(round(double(G) * max_output / max_input));
    B = uint32(round(double(B) * max_output / max_input));

else

    assert(max_output >= max_input, ...
        'Output pixel depth is too small for unscaled input.');

    R = uint32(R);
    G = uint32(G);
    B = uint32(B);

end

%% ===========================================================
% 5. RECONSTRUCT IMAGE CHANNELS
% ============================================================

R_img = reshape(R, [width, height]).';
G_img = reshape(G, [width, height]).';
B_img = reshape(B, [width, height]).';

%% ===========================================================
% 6. DISPLAY INPUT IMAGE
% ============================================================

figure;

rgb_preview = cat(3, ...
    uint8(round(double(R_img) * 255 / max_output)), ...
    uint8(round(double(G_img) * 255 / max_output)), ...
    uint8(round(double(B_img) * 255 / max_output)));

imshow(rgb_preview);

title(sprintf('RGB Input - %dx%d - %d-bit FPGA', ...
    width, height, pixel_bits));

%% ===========================================================
% 7. GENERATE THREE MIF FILES
% ===========================================================

write_mif(r_mif, R_img, mif_width, mif_depth, ...
    address_bits, start_address);

write_mif(g_mif, G_img, mif_width, mif_depth, ...
    address_bits, start_address);

write_mif(b_mif, B_img, mif_width, mif_depth, ...
    address_bits, start_address);

%% ===========================================================
% 8. DISPLAY RESULTS
% ============================================================

fprintf('\n====================================\n');
fprintf('       MIF GENERATION COMPLETE\n');
fprintf('====================================\n');

fprintf('Red MIF   : %s\n', r_mif);
fprintf('Green MIF : %s\n', g_mif);
fprintf('Blue MIF  : %s\n', b_mif);

fprintf('\nMIF configuration:\n');
fprintf('WIDTH : %d\n', mif_width);
fprintf('DEPTH : %d\n', mif_depth);

fprintf('\nAll three MIF files generated successfully!\n');


%% ===========================================================
% 9. HELPER FUNCTION - WRITE INTEL/QUARTUS MIF
% ============================================================

function write_mif(filename, image_channel, mif_width, ...
    mif_depth, address_bits, start_address)

    fid = fopen(filename, 'w');

    assert(fid ~= -1, ...
        'Cannot create MIF file: %s', filename);

    % MIF header
    fprintf(fid, 'WIDTH=%d;\n', mif_width);
    fprintf(fid, 'DEPTH=%d;\n', mif_depth);
    fprintf(fid, 'ADDRESS_RADIX=BIN;\n');
    fprintf(fid, 'DATA_RADIX=BIN;\n');
    fprintf(fid, 'CONTENT\n');
    fprintf(fid, 'BEGIN\n');

    % Write one complete image row per memory address
    for row = 1:mif_depth

        % Get all pixels in current image row
        pixel_values = image_channel(row, :);

        % Convert each pixel into a binary string
        binary_pixels = dec2bin(double(pixel_values), ...
            mif_width / numel(pixel_values));

        % Pack pixels into one continuous binary word
        binary_word = reshape(binary_pixels.', 1, []);

        % Calculate binary memory address
        address = start_address + row - 1;

        address_string = dec2bin(address, address_bits);

        % Write MIF entry
        fprintf(fid, '%s : %s;\n', ...
            address_string, binary_word);

    end

    % End MIF file
    fprintf(fid, 'END;\n');

    fclose(fid);

    fprintf('Generated: %s\n', filename);

end
