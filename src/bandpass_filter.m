function [y, sos, g] = bandpass_filter(x, cfg)
%convert the poles and zeros to second order sections for stable filtering
%filtfilt squares the gain so the edges are -6 db

fs = cfg.audio.fs;
Wn = [cfg.filter.lowHz cfg.filter.highHz] / (fs / 2);
[z, p, k] = butter(cfg.filter.order, Wn, 'bandpass');
[sos, g]  = zp2sos(z, p, k);
y = filtfilt(sos, g, x(:));
end
