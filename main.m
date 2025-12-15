%% Digital Signal Processing Project: Frequency Domain Filtering
% Topic 4: Frequency Domain Filtering and Enhancement
% 
% Requirements:
% 1. Spectrum Analysis
% 2. Filter Design (Ideal vs Butterworth, LP vs HP)
% 3. Periodic Noise Removal (Notch Filter)

clear; clc; close all;

%% ========================================================================
%% Part 1: Initialization & Spectrum Analysis
%% ========================================================================
disp('Running Part 1: Loading Image and Computing Spectrum...');

% 1. Read Image
% Replace 'cameraman.tif' with your own image file name (e.g., 'lena.png')
filename = 'beauty.png'; 
try
    img = imread(filename);
catch
    error('Image file not found. Please make sure the file exists.');
end

% 2. Preprocessing
if size(img, 3) == 3
    img_gray = rgb2gray(img);
else
    img_gray = img;
end
img_double = double(img_gray); % Convert to double for calculation

[M, N] = size(img_double);

% 3. Compute 2D DFT
F = fft2(img_double);
F_shifted = fftshift(F); % Shift zero frequency to center

% 4. Compute Magnitude Spectrum (Log Scale)
spectrum = log(1 + abs(F_shifted));

% Display Figure 1: Original Image & Spectrum
figure('Name', 'Fig 1: Original Image and Spectrum', 'NumberTitle', 'off');
subplot(1, 2, 1); imshow(img_gray); title('Original Image');
subplot(1, 2, 2); imshow(spectrum, []); title('Magnitude Spectrum (Log)');
colormap(gca, 'jet'); colorbar;
saveas(gcf, 'Fig1.png');

%% ========================================================================
%% Part 2: Filter Design & Application (Low Pass & High Pass)
%% ========================================================================
disp('Running Part 2: Applying Low-pass and High-pass Filters...');

% Define Cutoff Frequency and Order
D0 = 30; % Cutoff frequency (Try changing this to 10 or 60 to see effects)
n = 2;   % Butterworth filter order

% Create Distance Matrix D(u,v)
u = 0:(M-1);
v = 0:(N-1);
idx = find(u > M/2); u(idx) = u(idx) - M;
idy = find(v > N/2); v(idy) = v(idy) - N;
[V, U] = meshgrid(v, u);
D = sqrt(U.^2 + V.^2); % Distance from center (0,0 in unshifted freq domain)

% --- Design Filters (H) ---
% Note: Calculation is done in unshifted domain for easier formula application,
% or shifted domain. Here we use unshifted D, so we don't need to shift H later.

% 1. Ideal Low Pass Filter (ILPF)
H_ILPF = double(D <= D0);

% 2. Butterworth Low Pass Filter (BLPF)
H_BLPF = 1 ./ (1 + (D ./ D0).^(2*n));

% 3. Ideal High Pass Filter (IHPF)
H_IHPF = 1 - H_ILPF;

% 4. Butterworth High Pass Filter (BHPF)
H_BHPF = 1 - H_BLPF;

% --- Apply Filters in Frequency Domain ---
% G(u,v) = F(u,v) * H(u,v)
G_ILPF = F .* H_ILPF;
G_BLPF = F .* H_BLPF;
G_IHPF = F .* H_IHPF;
G_BHPF = F .* H_BHPF;

% --- Inverse DFT to get Spatial Domain Results ---
g_ILPF = real(ifft2(G_ILPF));
g_BLPF = real(ifft2(G_BLPF));
g_IHPF = real(ifft2(G_IHPF));
g_BHPF = real(ifft2(G_BHPF));

% Display Figure 2: Low Pass Comparison (Ringing Artifact Analysis)
figure('Name', 'Fig 2: Low Pass Filters (Ideal vs Butterworth)', 'NumberTitle', 'off');
subplot(2, 2, 1); imshow(g_ILPF, []); title(['Ideal Low Pass (D0=' num2str(D0) ')']);
subplot(2, 2, 2); imshow(g_BLPF, []); title(['Butterworth Low Pass (D0=' num2str(D0) ')']);
subplot(2, 2, 3); mesh(fftshift(H_ILPF)); title('Ideal Transfer Function'); axis tight;
subplot(2, 2, 4); mesh(fftshift(H_BLPF)); title('Butterworth Transfer Function'); axis tight;
% Note for Report: Observe the "ringing" (ripples) in the Ideal Low Pass image.
saveas(gcf, 'Fig2.png');
% Display Figure 3: High Pass Comparison (Edge Detection)
figure('Name', 'Fig 3: High Pass Filters', 'NumberTitle', 'off');
subplot(1, 2, 1); imshow(g_IHPF, []); title('Ideal High Pass');
subplot(1, 2, 2); imshow(g_BHPF, []); title('Butterworth High Pass');
saveas(gcf, 'Fig3.png');
%% ========================================================================
%% Part 3: Periodic Noise Removal (Notch Filtering)
%% ========================================================================
disp('Running Part 3: Notch Filter for Periodic Noise Removal...');

% 1. Add Periodic Noise
% Noise: Sinusoidal wave
x = 0:(M-1); y = 0:(N-1);
[Y, X] = meshgrid(y, x);
noise_freq_u = 40; % Frequency location of noise
noise_freq_v = 40;
P = size(img_double, 1); Q = size(img_double, 2);

% Add sinusoidal noise
noise_pattern = 50 * sin(2*pi*noise_freq_u*X/P + 2*pi*noise_freq_v*Y/Q);
img_noisy = img_double + noise_pattern;

% 2. Analyze Noisy Spectrum
F_noisy = fft2(img_noisy);
F_noisy_shifted = fftshift(F_noisy);
spec_noisy = log(1 + abs(F_noisy_shifted));

% 3. Design Notch Filter
% We need to block the frequencies where the noise spikes are.
% In shifted spectrum, center is (M/2, N/2).
% The noise spikes will appear at (M/2 + u0, N/2 + v0) and (M/2 - u0, N/2 - v0)
H_notch = ones(M, N);
center_u = floor(M/2) + 1;
center_v = floor(N/2) + 1;

% Define notch radius
r_notch = 5; 

% Identify spike locations (manually or by knowing the added frequency)
% Note: In real world, you inspect the spectrum to find these coordinates.
% Here we know them because we added them: (+40, +40) and (-40, -40) relative to center.
u_noise = [noise_freq_u, -noise_freq_u];
v_noise = [noise_freq_v, -noise_freq_v];

% Create the Notch Mask (Zero out the noise regions)
for k = 1:length(u_noise)
    % Coordinate in Shifted Domain
    u_loc = center_u + u_noise(k);
    v_loc = center_v + v_noise(k);
    
    % Draw a small circle (Ideal Notch) or Gaussian Notch
    % Using Ideal Notch (set region to 0)
    H_notch((u_loc-r_notch):(u_loc+r_notch), (v_loc-r_notch):(v_loc+r_notch)) = 0;
end

% 4. Apply Notch Filter
% Since H_notch was created based on SHIFTED coordinates, we apply it to shifted F
G_notch_shifted = F_noisy_shifted .* H_notch;
g_restored = real(ifft2(ifftshift(G_notch_shifted)));

% Display Figure 4: Noise Removal Results
figure('Name', 'Fig 4: Periodic Noise Removal', 'NumberTitle', 'off');
subplot(2, 2, 1); imshow(img_noisy, []); title('Image with Periodic Noise');
subplot(2, 2, 2); imshow(spec_noisy, []); title('Spectrum of Noisy Image');
% Highlight the Notch Filter mask
subplot(2, 2, 3); imshow(H_notch, []); title('Notch Filter Mask');
subplot(2, 2, 4); imshow(g_restored, []); title('Restored Image');
saveas(gcf, 'Fig4.png');
disp('Processing Complete. Check the generated figures.');