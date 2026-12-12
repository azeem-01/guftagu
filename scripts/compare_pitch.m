%% compare pitch

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);
fs = cfg.audio.fs;
if ~isfolder(cfg.paths.results), mkdir(cfg.paths.results); end

%% synthetic tones
fprintf('\nA. Synthetic harmonic tones (1 s): median f0 error in %%\n');
fprintf('%6s %6s %12s %12s %12s\n', 'f0', 'SNR', 'autocorr', 'cepstrum', 'reference');
for f0 = [100 200 300]
    for snr = [20 10 0]
        y  = bandpass_filter(add_awgn(harmonic_tone(f0, fs), snr), cfg);
        fr = ref_pitch(y, cfg);
        eRef = NaN;
        if ~all(isnan(fr)), eRef = pitch_error(fr, f0); end
        fprintf('%6d %6d %12.1f %12.1f %12.1f\n', f0, snr, ...
            pitch_error(pitch_track(y, cfg, 'autocorr'), f0), ...
            pitch_error(pitch_track(y, cfg, 'cepstrum'), f0), eRef);
    end
end

%% dataset checks
metaFile = fullfile(cfg.paths.processed, 'metadata.csv');
if ~isfile(metaFile)
    fprintf('\nRun prepare_data first for parts B to D.\n');
    return
end
meta = readtable(metaFile, 'TextType', 'string');
val  = meta(meta.split == "val", :);

sp   = val(val.label == "speech", :);
if isempty(sp)
    fprintf('\nNo validation speech clips; skipping real-speech checks.\n');
    return
end

%% real speech clips
pick = sp(randperm(height(sp), min(30, height(sp))), :);
n = height(pick);
mA = nan(n, 1); mC = nan(n, 1); mR = nan(n, 1);
vA = zeros(n, 1); vC = zeros(n, 1); tA = zeros(n, 1); tC = zeros(n, 1);
for i = 1:n
    x = audioread(char(fullfile(cfg.paths.processed, pick.path(i))));
    y = bandpass_filter(x, cfg);
    tic; fa = pitch_track(y, cfg, 'autocorr'); tA(i) = toc;
    tic; fc = pitch_track(y, cfg, 'cepstrum'); tC(i) = toc;
    fr = ref_pitch(y, cfg);
    mA(i) = median(fa(~isnan(fa)));  vA(i) = mean(~isnan(fa));
    mC(i) = median(fc(~isnan(fc)));  vC(i) = mean(~isnan(fc));
    mR(i) = median(fr(~isnan(fr)));
end
fprintf('\nB. %d validation speech clips\n', n);
fprintf('mean voiced fraction : autocorr %.2f   cepstrum %.2f\n', mean(vA), mean(vC));
fprintf('mean runtime per clip: autocorr %.1f ms   cepstrum %.1f ms\n', 1e3 * mean(tA), 1e3 * mean(tC));
fprintf('median |difference| between clip medians:\n');
fprintf('  autocorr vs cepstrum : %.1f Hz\n', median(abs(mA - mC), 'omitnan'));
if ~all(isnan(mR))
    fprintf('  autocorr vs reference: %.1f Hz\n', median(abs(mA - mR), 'omitnan'));
    fprintf('  cepstrum vs reference: %.1f Hz\n', median(abs(mC - mR), 'omitnan'));
end

%% voicing threshold sweep
labels = string(cfg.dataset.labels);
thrs   = [0.2 0.3 0.4 0.5];
fprintf('\nC. Mean voiced fraction vs threshold (40 validation clips per class)\n');
fprintf('%-8s', 'class'); fprintf('%8.2f', thrs); fprintf('\n');
for k = 1:numel(labels)
    sub = val(val.label == labels(k), :);
    sub = sub(randperm(height(sub), min(40, height(sub))), :);
    vf  = zeros(height(sub), numel(thrs));
    for i = 1:height(sub)
        y = bandpass_filter(audioread(char(fullfile(cfg.paths.processed, sub.path(i)))), cfg);
        for j = 1:numel(thrs)
            c = cfg;  c.pitch.thrAutocorr = thrs(j);
            vf(i, j) = mean(~isnan(pitch_track(y, c, 'autocorr')));
        end
    end
    fprintf('%-8s', labels(k)); fprintf('%8.2f', mean(vf, 1)); fprintf('\n');
end

%% pitch overlay
x   = audioread(char(fullfile(cfg.paths.processed, pick.path(1))));
y   = bandpass_filter(x, cfg);
hop = round(cfg.frame.hopMs * 1e-3 * fs);
fl  = round(cfg.pitch.frameMs * 1e-3 * fs);
tf  = ((0:numel(pitch_track(y, cfg, 'autocorr')) - 1) * hop + fl / 2) / fs;

figure('Name', 'Pitch tracks', 'Position', [100 100 900 500]);
spectrogram(y, hamming(512), 384, 1024, fs, 'yaxis'); hold on
plot(tf, pitch_track(y, cfg, 'autocorr') / 1000, 'r.', 'MarkerSize', 8);
plot(tf, pitch_track(y, cfg, 'cepstrum') / 1000, 'g.', 'MarkerSize', 8);
legendNames = {'autocorrelation', 'cepstrum'};
fr = ref_pitch(y, cfg);
if ~all(isnan(fr)) && numel(fr) == numel(tf)
    plot(tf, fr / 1000, 'w.', 'MarkerSize', 6);
    legendNames{end+1} = 'reference pitch()';
end
legend(legendNames);
ylim([0 1.2]); title('Pitch tracks over the spectrogram (kHz axis)');
saveas(gcf, fullfile(cfg.paths.results, 'pitch_tracks.png'));
fprintf('\nSaved results/pitch_tracks.png\n');

%% helper functions
function f0 = ref_pitch(y, cfg)
%use audio toolbox pitch as a reference with matching frame settings
fs  = cfg.audio.fs;
fl  = round(cfg.pitch.frameMs * 1e-3 * fs);
hop = round(cfg.frame.hopMs   * 1e-3 * fs);
if exist('pitch', 'file') > 0
    f0 = pitch(y, fs, 'Method', 'NCF', 'Range', [cfg.pitch.fmin cfg.pitch.fmax], ...
        'WindowLength', fl, 'OverlapLength', fl - hop);
    f0 = f0(:);
else
    f0 = NaN;
end
end
