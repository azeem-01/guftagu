function F = frame_signal(x, frameLen, hop)
%FRAME_SIGNAL  Split a signal into overlapping frames (one column each).
x = x(:);
if numel(x) < frameLen
    x = [x; zeros(frameLen - numel(x), 1)];
end
nFrames = floor((numel(x) - frameLen) / hop) + 1;
idx = (1:frameLen)' + (0:nFrames-1) * hop;
F = x(idx);
end
