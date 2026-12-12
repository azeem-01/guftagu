%% analyze features

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
if ~isfolder(cfg.paths.results), mkdir(cfg.paths.results); end

%% filter response
[~, sos, g] = bandpass_filter(zeros(1000, 1), cfg);
[h, f] = freqz(sos, 8192, cfg.audio.fs);
h    = h * prod(g);
magS = 20 * log10(abs(h) + eps);
magF = 2 * magS;

figure('Name', 'Filter response', 'Position', [100 100 800 650]);
subplot(2, 1, 1);
semilogx(f(2:end), magS(2:end), 'LineWidth', 1.5); hold on
semilogx(f(2:end), magF(2:end), '--', 'LineWidth', 1.5);
line([20 8000], [-3 -3], 'Color', [0.6 0.6 0.6], 'LineStyle', ':');
line([20 8000], [-6 -6], 'Color', [0.6 0.6 0.6], 'LineStyle', ':');
xlim([20 8000]); ylim([-60 5]); grid on
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
legend('single pass (-3 dB edges)', 'filtfilt (-6 dB edges)', 'Location', 'south');
title(sprintf('Butterworth band-pass %d-%d Hz', cfg.filter.lowHz, cfg.filter.highHz));

subplot(2, 1, 2);
semilogx(f(2:end), unwrap(angle(h(2:end))), 'LineWidth', 1.5);
xlim([20 8000]); grid on
xlabel('Frequency (Hz)'); ylabel('Phase (rad)');
title('Single-pass phase (cancelled by forward-backward filtering)');
saveas(gcf, fullfile(cfg.paths.results, 'filter_response.png'));

%% feature distributions
D = load(fullfile(cfg.paths.features, 'features_train.mat'));
labels = string(cfg.dataset.labels);
classIds = unique(D.y)';
show   = {'zcr_mean', 'rms_std', 'centroid_mean', 'f0_mean', 'voiced_frac', 'mfcc1_mean'};

figure('Name', 'Feature distributions', 'Position', [100 100 1100 650]);
for i = 1:numel(show)
    subplot(2, 3, i); hold on
    col = find(strcmp(D.featNames, show{i}));
    for k = classIds
        histogram(D.X(D.y == k, col), 30, 'Normalization', 'probability');
    end
    title(strrep(show{i}, '_', '\_')); grid on
    if i == 1, legend(cellstr(labels(classIds))); end
end
saveas(gcf, fullfile(cfg.paths.results, 'feature_distributions.png'));
fprintf('Saved figures to %s\n', cfg.paths.results);
