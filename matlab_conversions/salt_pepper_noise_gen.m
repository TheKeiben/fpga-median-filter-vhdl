
% ============================================================
% RGB RAW IMAGE - SALT & PEPPER NOISE GENERATOR
% ============================================================
%
% DESCRIPTION:
% Adds configurable salt and pepper noise to an RGB RAW image.
%
% Salt noise   = White pixels (255,255,255)
% Pepper noise = Black pixels (0,0,0)
%
% FEATURES:
%   - Configurable image width and height.
%   - Configurable noise percentage.
%   - Configurable salt/pepper distribution.
%   - Independent R, G and B noise.
%   - Supports RGB RAW images.
%   - Displays original and noisy images.
%   - Exports noisy image as RGB RAW.
%
% INPUT FORMAT:
%   Interleaved RGB, 8 bits per channel.
%   Pixel order: R1 G1 B1 R2 G2 B2 ...
%
% ============================================================
% 1. USER SETTINGS - CHANGE ONLY THIS SECTION
% ============================================================

% Input RAW image
input_raw = 'original_rgb.raw';

% Output RAW image
output_raw = 'noisy_rgb.raw';

% Image dimensions
width  = 256;
height = 256;

% Input channel bit depth
input_bits = 8;

% Noise percentage
% Example: 5 means 5% of all pixels will be noisy
noise_percent = 5;

% Salt and pepper distribution
salt_percent = 50;    % Percentage of noisy pixels that are white
pepper_percent = 50;  % Percentage of noisy pixels that are black

% Enable/disable noise for each channel
noise_R = true;
noise_G = true;
noise_B = true;

% Random seed
% Use [] for different noise every execution.
% Use a fixed number (e.g. 42) for reproducible noise.
random_seed = 42;

%% ===========================================================
% 2. READ ORIGINAL RAW IMAGE
% ============================================================

fprintf('\nReading original RAW image...\n');

fid = fopen(input_raw, 'rb');

assert(fid ~= -1, 'Cannot open input RAW file.');

raw_data = fread(fid, inf, 'uint8=>uint8');

fclose(fid);

num_pixels = width * height;

expected_bytes = num_pixels * 3 * (input_bits / 8);

assert(numel(raw_data) == expected_bytes, ...
    'RAW file size does not match configured image dimensions.');

% Separate RGB channels
pixels = reshape(raw_data, 3, []).';

R = pixels(:,1);
G = pixels(:,2);
B = pixels(:,3);

% Reconstruct original image
R_img = reshape(R, [width, height]).';
G_img = reshape(G, [width, height]).';
B_img = reshape(B, [width, height]);

% Correct blue channel dimensions
B_img = reshape(B, [width, height]).';

original_img = cat(3, R_img, G_img, B_img);

%% ===========================================================
% 3. VALIDATE NOISE SETTINGS
% ============================================================

assert(noise_percent >= 0 && noise_percent <= 100, ...
    'Noise percentage must be between 0 and 100.');

assert(salt_percent >= 0 && pepper_percent >= 0, ...
    'Salt and pepper percentages cannot be negative.');

assert(abs(salt_percent + pepper_percent - 100) < 1e-9, ...
    'Salt and pepper percentages must add up to 100.');

%% ===========================================================
% 4. GENERATE SALT AND PEPPER NOISE
% ============================================================

if isempty(random_seed)
    rng('shuffle');
else
    rng(random_seed);
end

% Number of noisy pixels
num_noisy = round(num_pixels * noise_percent / 100);

% Number of salt and pepper pixels
num_salt = round(num_noisy * salt_percent / 100);
num_pepper = num_noisy - num_salt;

% Randomly select unique pixel positions
random_positions = randperm(num_pixels, num_noisy);

salt_positions = random_positions(1:num_salt);

pepper_positions = random_positions(num_salt+1:end);

% Convert image to a pixel matrix
noisy_pixels = pixels;

% Apply salt noise (white pixels)
noisy_pixels(salt_positions, :) = 255;

% Apply pepper noise (black pixels)
noisy_pixels(pepper_positions, :) = 0;

%% ===========================================================
% 5. APPLY INDEPENDENT CHANNEL NOISE
% ============================================================

noisy_img = original_img;

max_value = uint8(2^input_bits - 1);

% Statistics
salt_count = zeros(1,3);
pepper_count = zeros(1,3);

enabled_channels = [noise_R, noise_G, noise_B];

for channel = 1:3

    if ~enabled_channels(channel)
        continue;
    end

    % Select current channel
    channel_data = noisy_img(:,:,channel);

    % Number of corrupted pixels in this channel
    num_noisy = round(num_pixels * noise_percent / 100);

    num_salt = round(num_noisy * salt_percent / 100);
    num_pepper = num_noisy - num_salt;

    % Select random positions without repetition
    positions = randperm(num_pixels, num_noisy);

    salt_positions = positions(1:num_salt);
    pepper_positions = positions(num_salt+1:end);

    % Convert channel to vector
    channel_vector = channel_data(:);

    % Apply salt
    channel_vector(salt_positions) = max_value;

    % Apply pepper
    channel_vector(pepper_positions) = 0;

    % Reconstruct channel
    noisy_img(:,:,channel) = reshape(channel_vector, ...
        [height, width]);

    % Save statistics
    salt_count(channel) = num_salt;
    pepper_count(channel) = num_pepper;

end

%% ===========================================================
% 6. DISPLAY ORIGINAL AND NOISY IMAGES
% ============================================================

figure('Name', 'Salt and Pepper Noise Generator');

subplot(1,2,1);
imshow(original_img);
title('Original RGB Image');

subplot(1,2,2);
imshow(noisy_img);

title(sprintf('Noisy Image - %.2f%% Noise', noise_percent));

%% ===========================================================
% 7. EXPORT NOISY RGB RAW FILE
% ============================================================

% Convert image to interleaved RGB
output_pixels = reshape(permute(noisy_img, [3, 2, 1]), ...
    3, []).';

output_data = reshape(output_pixels.', [], 1);

fid = fopen(output_raw, 'wb');

assert(fid ~= -1, 'Cannot create output RAW file.');

fwrite(fid, output_data, 'uint8');

fclose(fid);

%% ===========================================================
% 8. DISPLAY RESULTS
% ============================================================

fprintf('\n====================================\n');
fprintf('   SALT & PEPPER NOISE GENERATED\n');
fprintf('====================================\n');

fprintf('Image dimensions : %d x %d\n', width, height);
fprintf('Noise percentage: %.2f%%\n', noise_percent);

fprintf('Salt pixels      : %d\n', num_salt);
fprintf('Pepper pixels    : %d\n', num_pepper);
fprintf('Total noisy      : %d\n', num_noisy);

fprintf('Output file      : %s\n', output_raw);
fprintf('Output size      : %d bytes\n', numel(output_data));

fprintf('\nNoise generation completed successfully!\n');
