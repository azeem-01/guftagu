%% run demo

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);
M   = load(fullfile(cfg.paths.results, 'model.mat'));

clipPath = '';
if isempty(clipPath)
    meta = readtable(fullfile(cfg.paths.processed, 'metadata.csv'), 'TextType', 'string');
    T = meta(meta.split == "val" & meta.label == "speech", :);
    if isempty(T)
        error('run_demo:NoSpeechClip', 'No validation speech clip is available');
    end
    clipPath = char(fullfile(cfg.paths.processed, T.path(randi(height(T)))));
end
[x, fs] = audioread(clipPath);
x = x(:, 1);
fprintf('Clip: %s\n', clipPath);
%sound(x, fs)

xf = bandpass_filter(x, cfg);
f0 = pitch_track(xf, cfg);
hop = round(cfg.frame.hopMs * 1e-3 * fs);
fl  = round(cfg.pitch.frameMs * 1e-3 * fs);
tf  = ((0:numel(f0) - 1) * hop + fl / 2) / fs;

classify = @(sig) M.netA(((extract_features(sig, cfg) - M.mu) ./ M.sg)');
pClean = classify(x);
rng(1);
xFade  = apply_channel(x, 'rayleigh', 5, 1, cfg);
pFade  = classify(xFade);

[~, i1] = max(pClean);  [~, i2] = max(pFade);
fprintf('Clean clip          -> %s (%.0f%%)\n', M.labels(i1), 100 * pClean(i1));
fprintf('Rayleigh fading 5 dB -> %s (%.0f%%)\n', M.labels(i2), 100 * pFade(i2));

figure('Name', 'Demo', 'Position', [100 100 1150 750]);
t = (0:numel(x) - 1) / fs;
subplot(2, 2, 1); plot(t, x); xlabel('time (s)'); title('Waveform'); grid on

subplot(2, 2, 2);
[p1, f] = pwelch(x,  512, 256, 1024, fs);
p2      = pwelch(xf, 512, 256, 1024, fs);
plot(f, 10 * log10(p1), f, 10 * log10(p2)); grid on
xlabel('Frequency (Hz)'); ylabel('dB'); legend('raw', 'band-pass filtered');
title('Power spectrum');

subplot(2, 2, 3);
spectrogram(xf, hamming(512), 384, 1024, fs, 'yaxis'); hold on
plot(tf, f0 / 1000, 'r.', 'MarkerSize', 8);
ylim([0 1.2]); title('Spectrogram with pitch track (kHz)');

subplot(2, 2, 4);
bar(categorical(cellstr(M.labels), cellstr(M.labels)), [pClean pFade] * 100);
ylabel('probability (%)'); legend('clean', 'Rayleigh 5 dB'); title('Classifier output'); grid on
