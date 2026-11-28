
% ============================================================
% MODELSIM PACKED BINARY RGB MEM -> RAW IMAGE CONVERTER
% ============================================================
%
% DESCRIPTION:
% This MATLAB script converts three ModelSim memory export
% files (Red, Green, Blue) into a standard interleaved RGB
% RAW image file.
%
% The script supports PACKED BINARY memory data, where multiple
% pixels are stored continuously within each memory address.
%
% FEATURES:
%   - Supports configurable image width and height.
%   - Supports configurable pixel bit depth.
%   - Reads ModelSim binary memory files with address markers.
%   - Automatically ignores ModelSim comment headers.
%   - Reconstructs the RGB image.
%   - Converts input pixel values to 8-bit RGB.
%   - Displays the reconstructed image in MATLAB.
%   - Exports an interleaved RGB RAW file.
%   - Checks that the input contains the expected number of bits.
%
% ============================================================
% HOW TO USE:
% ============================================================
%
% 1. Run your FPGA filter simulation in ModelSim.
%
% 2. Export the three output memories:
%       R_mem.mem  - Red channel
%       G_mem.mem  - Green channel
%       B_mem.mem  - Blue channel
%
% 3. Place all three MEM files in the same folder as this
%    MATLAB script.
%
% 4. Configure the parameters in SECTION 1 below:
%
%       width       = Image width in pixels
%       height      = Image height in pixels
%       pixel_bits  = Bits per pixel/channel
%       pixel_lsb   = Bit offset (normally 0 for packed data)
%       output_bits = Output channel depth (normally 8)
%
% 5. Run the MATLAB script.
%
% 6. MATLAB reconstructs and displays the RGB image and
%    generates:
%
%       denoised_rgb.raw
%
% ============================================================
% MODELSIM EXPORT SETTINGS:
% ============================================================
%
% Export each RGB memory separately using:
%
%   Address range : 0 to (number of memory words - 1)
%   File format   : Verilog Binary
%   No addresses  : UNCHECKED
%
% The exported file should contain:
%
%   - ModelSim comment headers (automatically ignored).
%   - Hexadecimal address markers beginning with @.
%   - Binary data following each address marker.
%
% Example:
%
%   // memory data file
%   // format=bin addressradix=h dataradix=b
%   @0 010100101001010001100101...
%   @1 010100101001001010010100...
%   @2 010010100001001010010100...
%
% IMPORTANT:
% The binary data is interpreted as a continuous stream.
% Pixels are extracted in groups of pixel_bits, with no
% padding between consecutive pixels.
%
% Addresses must be sequential and data must be stored in
% the intended image pixel order.
%
% ============================================================
% RAW OUTPUT FORMAT:
% ============================================================
%
%   Format       : RGB24 (8 bits per channel)
%   Channel order: R, G, B
%   Pixel order  : Left to right, top to bottom
%   Header       : None
%
% Expected file size:
%
%   width x height x 3 bytes
%
% Examples:
%
%   16x16   -> 768 bytes
%   128x128 -> 49,152 bytes
%   256x256 -> 196,608 bytes
%   512x512 -> 786,432 bytes
%
% ============================================================
% IMPORTANT NOTES:
% ============================================================
%
% - Each RGB MEM file must contain one complete color channel.
% - All three files must have the same dimensions and format.
% - pixel_bits must match the actual pixel precision.
% - The binary stream must not contain padding between pixels.
% - The first binary bit is interpreted as the MSB of the
%   first pixel.
% - This script assumes row-major image ordering.
% - The output is scaled to the full 8-bit intensity range.
%
% ============================================================
% AUTHORING / MAINTENANCE:
% ============================================================
%
% To change image resolution or pixel precision, modify ONLY
% the USER SETTINGS section of this script.
%
% The parsing, reconstruction and RAW export sections should
% not require modification when changing these parameters,
% provided the memory organization assumptions remain valid.
%
% ============================================================
clc;
clear;
close all;

%% ===========================================================
% 1. USER SETTINGS - CHANGE ONLY THIS SECTION
% ============================================================

% Input files
r_file = 'R_mem.mem';
g_file = 'G_mem.mem';
b_file = 'B_mem.mem';

% Output file
out_raw = 'denoised_rgb.raw';

% Image dimensions
width  = 256;
height = 256;

% Number of bits per pixel/channel
pixel_bits = 5;

% Position of pixel inside each packed word.
% For continuous packing, use 0.
pixel_lsb = 0;

% Output channel depth (standard RGB RAW = 8)
output_bits = 8;

% Address configuration
start_address = 0;

% Pixel ordering
% true = row-major (left to right, top to bottom)
row_major = true;

% Binary data ordering
% true = first 5 bits represent the first pixel
% false = reverse bit order inside each pixel
msb_first = true;

%% ===========================================================
% 2. READ PACKED BINARY FILES
% ============================================================

num_pixels = width * height;

R_raw = read_packed_binary(r_file, pixel_bits, num_pixels);
G_raw = read_packed_binary(g_file, pixel_bits, num_pixels);
B_raw = read_packed_binary(b_file, pixel_bits, num_pixels);

%% ===========================================================
% 3. EXTRACT PIXEL VALUES
% ============================================================

pixel_mask = uint32(2^pixel_bits - 1);

R = uint8(bitand(bitshift(R_raw, -pixel_lsb), pixel_mask));
G = uint8(bitand(bitshift(G_raw, -pixel_lsb), pixel_mask));
B = uint8(bitand(bitshift(B_raw, -pixel_lsb), pixel_mask));

%% ===========================================================
% 4. SCALE TO OUTPUT BIT DEPTH
% ============================================================

max_input = double(2^pixel_bits - 1);
max_output = double(2^output_bits - 1);

R = uint8(round(double(R) * max_output / max_input));
G = uint8(round(double(G) * max_output / max_input));
B = uint8(round(double(B) * max_output / max_input));

%% ===========================================================
% 5. RESHAPE IMAGE CHANNELS
% ============================================================

if row_major

    R_img = reshape(R, [width, height]).';
    G_img = reshape(G, [width, height]).';
    B_img = reshape(B, [width, height]).';

else

    R_img = reshape(R, [height, width]);
    G_img = reshape(G, [height, width]);
    B_img = reshape(B, [height, width]);

end

%% ===========================================================
% 6. COMBINE RGB CHANNELS
% ============================================================

rgb_img = cat(3, R_img, G_img, B_img);

%% ===========================================================
% 7. DISPLAY IMAGE
% ============================================================

figure;
imshow(rgb_img);

title(sprintf('FPGA RGB Output - %dx%d - %d bits', ...
    width, height, pixel_bits));

%% ===========================================================
% 8. EXPORT INTERLEAVED RGB RAW
% ============================================================

% RGB RGB RGB RGB ...
interleaved_bytes = permute(rgb_img, [3, 2, 1]);

fid = fopen(out_raw, 'wb');

assert(fid ~= -1, 'Cannot create RAW output file');

fwrite(fid, interleaved_bytes, 'uint8');

fclose(fid);

%% ===========================================================
% 9. VERIFY OUTPUT
% ============================================================

file_info = dir(out_raw);

expected_size = width * height * 3;

fprintf('\n====================================\n');
fprintf('       CONVERSION COMPLETED\n');
fprintf('====================================\n');

fprintf('Image dimensions : %d x %d\n', width, height);
fprintf('Pixel depth      : %d bits\n', pixel_bits);
fprintf('Output depth     : %d bits\n', output_bits);
fprintf('RAW file         : %s\n', out_raw);
fprintf('RAW file size    : %d bytes\n', file_info.bytes);

assert(file_info.bytes == expected_size, ...
    'Unexpected RAW file size');

fprintf('File size verified successfully!\n');


%% ===========================================================
% 10. HELPER FUNCTION - READ PACKED BINARY MODELSIM FILE
% ============================================================

function vals = read_packed_binary(filename, pixel_bits, num_pixels)

    % Read entire file
    content = fileread(filename);

    % Remove comments
    content = regexprep(content, '//[^\n\r]*', '');

    % Split into tokens
    tokens = regexp(content, '\S+', 'match');

    % Store binary data in address order
    address_data = containers.Map('KeyType', 'double', ...
                                  'ValueType', 'char');

    current_address = [];

    for k = 1:numel(tokens)

        token = tokens{k};

        % Address marker, e.g. @0, @1, @A
        if startsWith(token, '@')

            current_address = hex2dec(token(2:end));

            if isKey(address_data, current_address)
                error('Duplicate address %X in %s', ...
                    current_address, filename);
            end

            address_data(current_address) = '';

        else

            % Validate binary characters
            if isempty(regexp(token, '^[01]+$', 'once'))
                error('Invalid binary data in %s: %s', ...
                    filename, token);
            end

            if isempty(current_address)
                error('Binary data found before address marker in %s', ...
                    filename);
            end

            % Append data belonging to current address
            address_data(current_address) = ...
                [address_data(current_address), token];

        end

    end

    % Sort addresses numerically
    addresses = sort(cell2mat(keys(address_data)));

    % Concatenate binary data in address order
    binary_data = '';

    for k = 1:numel(addresses)

        binary_data = [binary_data, ...
            address_data(addresses(k))];

    end

    % Verify total number of bits
    expected_bits = num_pixels * pixel_bits;

    if length(binary_data) ~= expected_bits

        error(['Incorrect binary data size in %s.\n' ...
               'Expected: %d bits\n' ...
               'Found: %d bits\n' ...
               'Expected pixels: %d\n' ...
               'Found equivalent pixels: %.2f'], ...
               filename, expected_bits, length(binary_data), ...
               num_pixels, length(binary_data)/pixel_bits);

    end

    % Split continuous binary stream into pixel groups
    binary_words = reshape(binary_data, pixel_bits, []).';

    % Convert each group to decimal
    vals = uint32(bin2dec(binary_words));

end
