function clips = preprocess_file(filePath, cfg)

clips = {};
fs    = cfg.audio.fs;
a     = cfg.audio;
[x, fs0] = audioread(filePath);
x = mean(x, 2);                              %convert to mono
if isempty(x) || max(abs(x)) == 0
    return
end
if fs0 ~= fs
    [p, q] = rat(fs / fs0);
    x = resample(x, p, q);                   %convert to target sample rate
end

peak  = max(abs(x));
refDb = 20 * log10(peak);                    %level of the whole recording
x     = trim_silence(x, a.silenceDb);

n = round(a.clipSeconds    * fs);
m = round(a.minClipSeconds * fs);
if numel(x) < m
    return
end

if numel(x) <= n
    segs = {[x; zeros(n - numel(x), 1)]};
else
    starts = 1:n:(numel(x) - n + 1);
    if numel(starts) > cfg.dataset.maxClipsPerFile
        starts = starts(round(linspace(1, numel(starts), cfg.dataset.maxClipsPerFile)));
    end
    segs = arrayfun(@(s) x(s:s+n-1), starts, 'UniformOutput', false);
end

for i = 1:numel(segs)
    c = segs{i};
    clipDb = 20 * log10(sqrt(mean(c.^2)) + 1e-12);
    if clipDb - refDb > a.silenceDb          %drop near-silent clips
        clips{end+1} = c * (a.peakLevel / max(abs(c))); %#ok<AGROW>
    end
end
end
