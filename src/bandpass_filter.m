function [y, sos, g] = bandpass_filter(x, cfg)
%BANDPASS_FILTER  Zero-phase Butterworth band-pass (second-order sections).
%   Single pass: -3 dB at the edges. Forward-backward (filtfilt) squares the
%   magnitude response, so the effective edges are at -6 dB.

fs = cfg.audio.fs;
Wn = [cfg.filter.lowHz cfg.filter.highHz] / (fs / 2);
[z, p, k] = butter(cfg.filter.order, Wn, 'bandpass');
[sos, g]  = zp2sos(z, p, k);
y = filtfilt(sos, g, x(:));
end
