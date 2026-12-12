%% evaluate robustness

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
res = cfg.paths.results;
M   = load(fullfile(res, 'model.mat'));
labels = M.labels;  K = numel(labels);

meta = readtable(fullfile(cfg.paths.processed, 'metadata.csv'), 'TextType', 'string');
T = meta(meta.split == "test", :);
N = height(T);
[~, y] = ismember(T.label, labels);
xs = cell(N, 1);
for i = 1:N
    xs{i} = audioread(char(fullfile(cfg.paths.processed, T.path(i))));
end

channels = struct('name', {'AWGN', 'Rayleigh'}, 'type', {'awgn', 'rayleigh'}, 'm', {1, 1});
for m = cfg.channel.nakagamiM
    channels(end+1) = struct('name', sprintf('Nakagami m=%g', m), 'type', 'nakagami', 'm', m); %#ok<SAGROW>
end
snrs = cfg.channel.snrDb;
nC = numel(channels);  nS = numel(snrs);
nets = {M.netC, M.netA};
modelNames = {'trained on clean clips', 'trained with augmentation'};

%% clean reference
Xc = zeros(N, numel(M.featNames));
for i = 1:N, Xc(i, :) = extract_features(xs{i}, cfg); end
Zc = (Xc - M.mu) ./ M.sg;
accClean = [mean(predict_net(nets{1}, Zc) == y), mean(predict_net(nets{2}, Zc) == y)];
fprintf('Clean test accuracy: %.3f (clean-trained), %.3f (augmented)\n\n', accClean);

%% accuracy grid
acc = zeros(nC, nS, 2);
pred = cell(nC, nS, 2);
if nC * nS ~= 25
    error('evaluate_robustness:GridSize', 'The test grid must contain 25 channel and SNR points');
end
for c = 1:nC
    for s = 1:nS
        rng(channel_seed(channels, c, s, cfg.seed, 0));
        Xf = zeros(N, numel(M.featNames));
        for i = 1:N
            yi = apply_channel(xs{i}, channels(c).type, snrs(s), channels(c).m, cfg);
            Xf(i, :) = extract_features(yi, cfg);
        end
        Z = (Xf - M.mu) ./ M.sg;
        for q = 1:2
            pred{c, s, q} = predict_net(nets{q}, Z);
            acc(c, s, q)  = mean(pred{c, s, q} == y);
        end
        fprintf('%-16s SNR %3d dB   clean-trained %.3f   augmented %.3f\n', ...
            channels(c).name, snrs(s), acc(c, s, 1), acc(c, s, 2));
    end
end

%% pitch error grid
f0List = [100 200 300];  nTrials = 10;  methods = {'autocorr', 'cepstrum'};
perr = zeros(nC, nS, 2);
for c = 1:nC
    for s = 1:nS
        rng(channel_seed(channels, c, s, cfg.seed, 1000));
        e = zeros(numel(f0List) * nTrials, 2);
        k = 0;
        for f0 = f0List
            x = harmonic_tone(f0, cfg.audio.fs);
            for t = 1:nTrials
                k = k + 1;
                yi = bandpass_filter(apply_channel(x, channels(c).type, snrs(s), channels(c).m, cfg), cfg);
                for q = 1:2
                    e(k, q) = pitch_error(pitch_track(yi, cfg, methods{q}), f0);
                end
            end
        end
        perr(c, s, :) = mean(e, 1);
    end
end

%% Nakagami m=1 check
rayleighIndex = find(strcmp({channels.type}, 'rayleigh'), 1);
nakagamiIndex = find(strcmp({channels.type}, 'nakagami') & [channels.m] == 1, 1);
for s = 1:nS
    if ~isequal(pred{rayleighIndex, s, 1}, pred{nakagamiIndex, s, 1}) || ...
            ~isequal(pred{rayleighIndex, s, 2}, pred{nakagamiIndex, s, 2})
        error('evaluate_robustness:FadingMismatch', 'Rayleigh and Nakagami m=1 predictions differ');
    end
    if any(perr(rayleighIndex, s, :) ~= perr(nakagamiIndex, s, :))
        error('evaluate_robustness:PitchMismatch', 'Rayleigh and Nakagami m=1 pitch errors differ');
    end
end
fprintf('Nakagami m=1 check passed: identical to Rayleigh for all %d SNR points\n', nS);

%% save results table
parts = cell(nC, 1);
for c = 1:nC
    parts{c} = table(repmat(string(channels(c).name), nS, 1), snrs(:), ...
        squeeze(acc(c, :, 1))', squeeze(acc(c, :, 2))', ...
        squeeze(perr(c, :, 1))', squeeze(perr(c, :, 2))', ...
        'VariableNames', {'channel', 'snr_db', 'acc_clean_trained', 'acc_augmented', ...
        'pitch_err_autocorr_pct', 'pitch_err_cepstrum_pct'});
end
rows = vertcat(parts{:});
writetable(rows, fullfile(res, 'robustness.csv'));
save(fullfile(res, 'robustness.mat'), 'acc', 'perr', 'accClean', 'snrs', 'channels');

%% plots
[sx, ord] = sort(snrs);
figure('Name', 'Accuracy vs SNR', 'Position', [100 100 1100 450]);
for q = 1:2
    subplot(1, 2, q); hold on
    for c = 1:nC
        plot(sx, 100 * squeeze(acc(c, ord, q)), '-o', 'LineWidth', 1.4);
    end
    line([min(sx) max(sx)], 100 * [accClean(q) accClean(q)], 'Color', [0.5 0.5 0.5], 'LineStyle', '--');
    grid on; ylim([0 100]); xlabel('SNR (dB)'); ylabel('Test accuracy (%)');
    title(modelNames{q});
    if q == 1, legend([{channels.name}, {'clean'}], 'Location', 'southeast'); end
end
saveas(gcf, fullfile(res, 'accuracy_vs_snr.png'));

figure('Name', 'Pitch error vs SNR', 'Position', [100 100 1100 450]);
for q = 1:2
    subplot(1, 2, q); hold on
    for c = 1:nC
        plot(sx, squeeze(perr(c, ord, q)), '-o', 'LineWidth', 1.4);
    end
    grid on; ylim([0 100]); xlabel('SNR (dB)'); ylabel('Median f0 error (%), 100 = no pitch found');
    title(['Pitch detector: ' methods{q}]);
    if q == 1, legend({channels.name}, 'Location', 'northeast'); end
end
saveas(gcf, fullfile(res, 'pitch_error_vs_snr.png'));

s0 = find(snrs == 0, 1);
if ~isempty(s0)
    figure('Name', 'Confusion at 0 dB', 'Position', [100 100 1000 900]);
    p = 0;
    for q = 1:2
        for c = 1:2
            p = p + 1;
            subplot(2, 2, p);
            C = confusion_stats(y, pred{c, s0, q}, K);
            plot_confusion(C, cellstr(labels), sprintf('%s, 0 dB, %s', channels(c).name, modelNames{q}));
        end
    end
    saveas(gcf, fullfile(res, 'confusion_0dB.png'));
end
fprintf('\nSaved robustness.csv, robustness.mat and figures to %s\n', res);

%% helper functions
function seed = channel_seed(channels, c, s, baseSeed, offset)
if strcmp(channels(c).type, 'nakagami') && channels(c).m == 1
    c = find(strcmp({channels.type}, 'rayleigh'), 1);
end
seed = baseSeed + offset + 100 * c + s;
end

function p = predict_net(net, Z)
[~, p] = max(net(Z'), [], 1);
p = p(:);
end
