%% PREPARE_DATA  Stage 1: build data/processed/ (clips + metadata.csv) from data/raw/
%   16 kHz mono -> trim silence -> 3 s clips -> drop near-silent clips ->
%   peak-normalise -> 70/15/15 split grouped by source recording.
%   GTZAN is kept as a separate 'external' split, never used for training.

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);

raw    = cfg.paths.raw;
out    = cfg.paths.processed;
labels = string(cfg.dataset.labels);
cap    = cfg.dataset.maxClipsPerClass;

if isfolder(out), rmdir(out, 's'); end
mkdir(out);

pool = [list_musan(raw, labels); list_urbansound8k(raw, string(cfg.dataset.us8kExclude))];
ext  = list_gtzan(raw);

parts = {};
for k = 1:numel(labels)
    items = pool(pool.label == labels(k), :);
    fprintf('\n[%s] %d source files\n', labels(k), height(items));
    parts{end+1} = process_items(items, cfg, out, cap); %#ok<SAGROW>
end
rows = vertcat(parts{:});
rows.split = assign_splits(rows, cfg.dataset.split);

extParts = {};
for lab = ["speech", "music"]
    items = ext(ext.label == lab, :);
    if ~isempty(items)
        fprintf('\n[gtzan/%s] %d source files\n', lab, height(items));
        extParts{end+1} = process_items(items, cfg, out, cap); %#ok<SAGROW>
    end
end
if ~isempty(extParts)
    extRows = vertcat(extParts{:});
    extRows.split = repmat("external", height(extRows), 1);
    rows = [rows; extRows];
end

writetable(rows, fullfile(out, 'metadata.csv'));
print_summary(rows, labels);

%% ---------------------------------------------------------------- helpers
function T = empty_items()
T = table(strings(0,1), strings(0,1), strings(0,1), strings(0,1), ...
    'VariableNames', {'path', 'label', 'source', 'group'});
end

function f = list_audio(folder)
f = strings(0, 1);
if ~isfolder(folder), return; end
for ext = ["wav", "flac", "mp3"]
    d = dir(fullfile(folder, '**', char("*." + ext)));
    d = d(~startsWith({d.name}, '.'));          % skip ._ files from macOS zips
    if isempty(d), continue; end
    f = [f; string(fullfile({d.folder}, {d.name}))']; %#ok<AGROW>
end
f = sort(f);
end

function T = list_musan(raw, labels)
T = empty_items();
base = fullfile(raw, 'musan');
if ~isfolder(base), warning('Missing %s', base); return; end
for k = 1:numel(labels)
    f = list_audio(fullfile(base, char(labels(k))));
    n = numel(f);
    if n == 0, continue; end
    T = [T; table(f, repmat(labels(k), n, 1), repmat("musan", n, 1), "musan/" + f, ...
        'VariableNames', T.Properties.VariableNames)]; %#ok<AGROW>
end
end

function T = list_urbansound8k(raw, exclude)
T = empty_items();
base = fullfile(raw, 'urbansound8k');
csv  = fullfile(base, 'metadata', 'UrbanSound8K.csv');
if ~isfile(csv), warning('Missing %s', csv); return; end
meta = readtable(csv, 'TextType', 'string');
meta = meta(~ismember(meta.class, exclude), :);
n = height(meta);
p = string(base) + filesep + "audio" + filesep + "fold" + string(meta.fold) + filesep + meta.slice_file_name;
T = table(p, repmat("noise", n, 1), repmat("urbansound8k", n, 1), "urbansound8k/" + string(meta.fsID), ...
    'VariableNames', T.Properties.VariableNames);
end

function T = list_gtzan(raw)
T = empty_items();
base = fullfile(raw, 'gtzan_music_speech');
if ~isfolder(base), warning('Missing %s', base); return; end
f = list_audio(base);
if isempty(f), return; end
lab = strings(numel(f), 1);
for i = 1:numel(f)
    [~, parent] = fileparts(fileparts(char(f(i))));
    parent = lower(parent);
    if startsWith(parent, 'music')
        lab(i) = "music";
    elseif startsWith(parent, 'speech')
        lab(i) = "speech";
    end
end
keep = lab ~= "";
T = table(f(keep), lab(keep), repmat("gtzan", nnz(keep), 1), "gtzan/" + f(keep), ...
    'VariableNames', T.Properties.VariableNames);
end

function R = process_items(items, cfg, out, cap)
fs     = cfg.audio.fs;
order  = randperm(height(items));
relp   = strings(0, 1);  lab = strings(0, 1);  src = strings(0, 1);
grp    = strings(0, 1);  orig = strings(0, 1);
count  = 0;
nextReport = 250;

for ii = order
    if count >= cap, break; end
    srcPath = char(items.path(ii));
    clips = preprocess_file(srcPath, cfg);
    if isempty(clips), continue; end

    label  = items.label(ii);
    folder = fullfile(out, char(label));
    if ~isfolder(folder), mkdir(folder); end
    [~, stem] = fileparts(srcPath);

    for c = 1:min(numel(clips), cap - count)
        fname = sprintf('%s_%s_%02d.wav', items.source(ii), stem, c - 1);
        audiowrite(fullfile(folder, fname), clips{c}, fs, 'BitsPerSample', 16);
        count = count + 1;
        relp(end+1, 1) = label + "/" + fname;                       %#ok<AGROW>
        lab(end+1, 1)  = label;                                      %#ok<AGROW>
        src(end+1, 1)  = items.source(ii);                           %#ok<AGROW>
        grp(end+1, 1)  = items.group(ii);                            %#ok<AGROW>
        orig(end+1, 1) = erase(items.path(ii), string(cfg.root) + filesep); %#ok<AGROW>
    end
    if count >= nextReport
        fprintf('  %d clips\n', count);
        nextReport = nextReport + 250;
    end
end
fprintf('  done: %d clips\n', count);
R = table(relp, lab, src, grp, orig, 'VariableNames', {'path', 'label', 'source', 'group', 'orig'});
end

function split = assign_splits(T, frac)
% Whole recordings go to one split, so clips of one recording never leak.
split = strings(height(T), 1);
tEnd  = frac(1);
vEnd  = frac(1) + frac(2);
for lab = unique(T.label)'
    idx = find(T.label == lab);
    [grp, ~, gi] = unique(T.group(idx));
    sizes = accumarray(gi, 1);
    order = randperm(numel(grp));
    assigned = strings(numel(grp), 1);
    acc = 0;
    total = numel(idx);
    for j = order
        fr = acc / total;
        if fr < tEnd
            assigned(j) = "train";
        elseif fr < vEnd
            assigned(j) = "val";
        else
            assigned(j) = "test";
        end
        acc = acc + sizes(j);
    end
    split(idx) = assigned(gi);
end
end

function print_summary(T, labels)
splits = {'train', 'val', 'test', 'external'};
fprintf('\n%d clips written, metadata.csv saved\n\n', height(T));
fprintf('%-8s', 'label');
for s = 1:numel(splits), fprintf('%10s', splits{s}); end
fprintf('%10s\n', 'total');
for k = 1:numel(labels)
    fprintf('%-8s', labels(k));
    for s = 1:numel(splits)
        fprintf('%10d', sum(T.label == labels(k) & T.split == splits{s}));
    end
    fprintf('%10d\n', sum(T.label == labels(k) & T.split ~= "external"));
end
srcs = unique(T.source)';
fprintf('\nclips per source:\n');
for s = srcs
    fprintf('  %-14s %d\n', s, sum(T.source == s));
end
end
