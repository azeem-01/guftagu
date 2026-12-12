function [y, h] = apply_channel(x, type, snrDb, m, cfg)
%APPLY_CHANNEL  y = h .* x + w  with average SNR snrDb (E[h^2] = 1).
%   type: 'awgn' | 'rayleigh' | 'nakagami' (uses m). Second output is h.
x = x(:);
n = numel(x);

switch type
    case 'awgn'
        h = ones(n, 1);
    case 'rayleigh'
        h = fading_gain(n, blockLength(cfg), 1);
    case 'nakagami'
        h = fading_gain(n, blockLength(cfg), m);
    otherwise
        error('Unknown channel type: %s', type);
end

ps = mean(x.^2);
y  = h .* x + sqrt(ps / 10^(snrDb / 10)) * randn(n, 1);
end

function L = blockLength(cfg)
L = max(1, round(cfg.channel.blockMs * 1e-3 * cfg.audio.fs));
end
