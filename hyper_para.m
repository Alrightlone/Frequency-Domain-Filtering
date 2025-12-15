%% Digital Signal Processing Project: Parameter Analysis (D0 and n)
% Objectives:
% 1. Analyze the effect of Cutoff Frequency (D0) on Blurring and Ringing.
% 2. Analyze the effect of Butterworth Order (n) on Filter sharpness and Artifacts.

clear; clc; close all;

%% ========================================================================
%% Part 0: Load and Prepare Image
%% ========================================================================
filename = 'beauty.png'; % Ensure this file exists
try
    img = imread(filename);
catch
    error('Image file not found!');
end

if size(img, 3) == 3
    img_gray = rgb2gray(img);
else
    img_gray = img;
end
img_double = double(img_gray);
[M, N] = size(img_double);

% Compute FFT
F = fft2(img_double);

% Create Distance Matrix D(u,v) - Calculated once for efficiency
u = 0:(M-1); v = 0:(N-1);
idx = find(u > M/2); u(idx) = u(idx) - M;
idy = find(v > N/2); v(idy) = v(idy) - N;
[V, U] = meshgrid(v, u);
D = sqrt(U.^2 + V.^2); 

%% ========================================================================
%% Part 1: Experiment A - Effect of Cutoff Frequency (D0)
%  Fix Order n=2, Vary D0. Compare Ideal vs Butterworth.
%% ========================================================================
disp('Running Experiment A: Varying Cutoff Frequency D0...');

D0_list = [10, 40, 80]; % Three different cutoff frequencies
n_fixed = 2;

figure('Name', 'Exp A: Effect of Cutoff Frequency D0', 'NumberTitle', 'off');
set(gcf, 'Position', [100, 100, 1200, 600]); % Make window wider

for i = 1:length(D0_list)
    D0 = D0_list(i);
    
    % 1. Ideal Low Pass (ILPF)
    H_ILPF = double(D <= D0);
    g_ILPF = real(ifft2(F .* H_ILPF));
    
    % 2. Butterworth Low Pass (BLPF)
    H_BLPF = 1 ./ (1 + (D ./ D0).^(2*n_fixed));
    g_BLPF = real(ifft2(F .* H_BLPF));
    
    % --- Plotting ---
    % Top Row: Ideal Filter Results
    subplot(2, 3, i); 
    imshow(g_ILPF, []); 
    title(['Ideal LPF, D_0 = ' num2str(D0)]);
    
    % Bottom Row: Butterworth Filter Results
    subplot(2, 3, i+3); 
    imshow(g_BLPF, []); 
    title(['Butterworth LPF, D_0 = ' num2str(D0)]);
end
saveas(gcf, 'Exp_A_Cutoff_Analysis.png');

%% ========================================================================
%% Part 2: Experiment B - Effect of Filter Order (n)
%  Fix Cutoff D0=40, Vary n. Only for Butterworth (Ideal has no 'n').
%% ========================================================================
disp('Running Experiment B: Varying Filter Order n...');

n_list = [1, 5, 20]; % Low order, Medium order, High order
D0_fixed = 40;

figure('Name', 'Exp B: Effect of Filter Order n', 'NumberTitle', 'off');
set(gcf, 'Position', [150, 150, 1200, 400]);

for i = 1:length(n_list)
    n_val = n_list(i);
    
    % Create Butterworth Mask
    H_BLPF = 1 ./ (1 + (D ./ D0_fixed).^(2*n_val));
    
    % Apply Filter
    g_BLPF = real(ifft2(F .* H_BLPF));
    
    % Plot Result
    subplot(1, 4, i); % 1-3 for images, 4 for profile
    imshow(g_BLPF, []);
    title(['Butterworth n = ' num2str(n_val)]);
end

% Plot the Cross-section of the Filter Transfer Functions to visualize sharpness
subplot(1, 4, 4); hold on;
freq_axis = 0:100; % Distance vector
for i = 1:length(n_list)
    n_val = n_list(i);
    profile = 1 ./ (1 + (freq_axis ./ D0_fixed).^(2*n_val));
    plot(freq_axis, profile, 'LineWidth', 2, 'DisplayName', ['n=' num2str(n_val)]);
end
xline(D0_fixed, '--k', 'Cutoff');
title('Filter Profiles'); xlabel('Frequency D'); ylabel('H(u,v)');
legend; grid on; axis([0 100 0 1.1]);

saveas(gcf, 'Exp_B_Order_Analysis.png');

disp('Experiments Complete. Figures Saved.');