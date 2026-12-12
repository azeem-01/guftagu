function y = augment_clip(x, cfg)
%AUGMENT_CLIP  One random label-preserving variation of a training clip.
%   1) pitch shift +-2 semitones   2) speed perturbation 0.9-1.1x
%   3) additive white noise at 10-30 dB SNR

n    = numel(x);
kind = randi(3);

switch kind
    case 1
        st = cfg.aug.semitones(1) + diff(cfg.aug.semitones) * rand;
        y  = shift_pitch(x(:), st);
    case 2
        r = cfg.aug.speed(1) + diff(cfg.aug.speed) * rand;
        y = speed_change(x(:), r);
    otherwise
        snr = cfg.aug.snrDb(1) + diff(cfg.aug.snrDb) * rand;
        y   = add_awgn(x(:), snr);
end

y = fix_length(y, n);
y = y * (cfg.audio.peakLevel / max(abs(y)));
end

function y = shift_pitch(x, semitones)
%SHIFT_PITCH  Audio Toolbox shiftPitch when present, otherwise varispeed.
if exist('shiftPitch', 'file') > 0
    y = shiftPitch(x, semitones);
else
    y = speed_change(x, 2^(semitones / 12));   % pitch and speed move together
end
end

function y = speed_change(x, rate)
%SPEED_CHANGE  Resample so playback is rate times faster (rate > 1 shortens).
[p, q] = rat(1 / rate, 1e-3);
y = resample(x, p, q);
end

function y = fix_length(y, n)
y = y(:);
if numel(y) >= n
    y = y(1:n);
else
    y = [y; zeros(n - numel(y), 1)];
end
end
