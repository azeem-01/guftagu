function [f0, strength] = pitch_track(x, cfg, method)
%estimate f0 in overlapping frames with the selected method
if nargin < 3
    method = cfg.pitch.method;
end
fs  = cfg.audio.fs;
fl  = round(cfg.pitch.frameMs * 1e-3 * fs);
hop = round(cfg.frame.hopMs   * 1e-3 * fs);
F   = frame_signal(x, fl, hop);

switch method
    case 'autocorr'
        [f0, strength] = pitch_autocorr(F, fs, cfg.pitch.fmin, cfg.pitch.fmax, ...
            cfg.pitch.thrAutocorr, cfg.pitch.minRms);
    case 'cepstrum'
        [f0, strength] = pitch_cepstrum(F, fs, cfg.pitch.fmin, cfg.pitch.fmax, ...
            cfg.pitch.thrCepstrum, cfg.pitch.minRms);
    otherwise
        error('Unknown pitch method: %s', method);
end
f0 = f0(:);
strength = strength(:);
end
