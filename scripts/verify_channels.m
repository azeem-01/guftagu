%% verify channels

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);
if ~isfolder(cfg.paths.results), mkdir(cfg.paths.results); end
fs = cfg.audio.fs;

%% gain statistics
fprintf('\nNakagami-m gain statistics\n');
fprintf('%6s %10s %10s %14s\n', 'm', 'E[h^2]', 'E[h^4]', 'theory E[h^4]');
ms = cfg.channel.nakagamiM;
for m = ms
    h = fading_gain(1e6, 1, m);
    fprintf('%6.1f %10.3f %10.3f %14.3f\n', m, mean(h.^2), mean(h.^4), (m + 1) / m);
end
hR = fading_gain(1e6, 1, 1);
fprintf('Rayleigh (m=1): E[h^2] = %.3f, E[h^4] = %.3f (theory 2)\n', mean(hR.^2), mean(hR.^4));

%% achieved snr
x = 0.3 * randn(fs * 30, 1);
fprintf('\nAchieved average SNR (target in first column)\n');
for snr = [20 5 -5]
    [y, h] = apply_channel(x, 'rayleigh', snr, 1, cfg);
    w = y - h .* x;
    fprintf('target %3d dB -> measured %6.2f dB (noise vs faded-signal power: %6.2f dB)\n', ...
        snr, 10 * log10(mean(x.^2) / mean(w.^2)), 10 * log10(mean((h .* x).^2) / mean(w.^2)));
end
fprintf('(Average SNR uses E[h^2] = 1, so the instantaneous SNR varies with the fading.)\n');

%% distribution plot
fig = figure('Name', 'Channels', 'Position', [100 100 1100 600]);
t = (0:fs * 3 - 1)' / fs;
for i = 1:numel(ms)
    m = ms(i);
    hs = fading_gain(2e5, 1, m);
    ax = subplot(2, numel(ms), i);
    hide_axes_toolbar(ax);
    histogram(hs, 80, 'Normalization', 'pdf'); hold on
    r = linspace(0.001, max(hs), 400);
    plot(r, 2 * m^m / gamma(m) * r.^(2 * m - 1) .* exp(-m * r.^2), 'LineWidth', 1.5);
    xlabel('h'); title(sprintf('Nakagami m = %g', m)); grid on
    if i == 1, legend('simulated', 'theory'); end

    ax = subplot(2, numel(ms), numel(ms) + i);
    hide_axes_toolbar(ax);
    [~, hb] = apply_channel(ones(fs * 3, 1), 'nakagami', 100, m, cfg);
    plot(t, hb); ylim([0 max(3, max(hb) * 1.1)]); grid on
    xlabel('time (s)'); ylabel('gain h');
    title(sprintf('block fading, %d ms blocks', cfg.channel.blockMs));
end
saveas(fig, fullfile(cfg.paths.results, 'channel_check.png'));
fprintf('\nSaved results/channel_check.png\n');

function hide_axes_toolbar(ax)
if isprop(ax, 'Toolbar')
    ax.Toolbar.Visible = 'off';
end
end
