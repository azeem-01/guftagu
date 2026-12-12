%% prepare data

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);

raw    = cfg.paths.raw;
out    = cfg.paths.processed;
labels = string(cfg.dataset.labels);
cap    = cfg.dataset.maxClipsPerClass;

pool = [list_librispeech(raw, cfg.dataset.librispeechSplits); list_musan(raw, "music"); ...
    list_urbansound8k(raw, string(cfg.dataset.us8kExclude))];
ext  = list_gtzan(raw);
availableLabels = unique(pool.label);
missingLabels = labels(~ismember(labels, availableLabels));
for lab = missingLabels
    warning('prepare_data:MissingClassData', 'No training recordings found for class: %s', lab);
end
if isempty(pool)
    error('prepare_data:NoTrainingData', 'No training recordings were found');
end

if isfolder(out), rmdir(out, 's'); end
mkdir(out);

parts = {};
noiseItems = pool(pool.label == "noise", :);
fprintf('\n[noise] %d source files\n', height(noiseItems));
noiseRows = process_items(noiseItems, cfg, out, Inf);
parts{end+1} = noiseRows;
speechMusicCap = min(cfg.dataset.maxClipsPerClass, round(height(noiseRows) * cfg.dataset.balanceFactor));
fprintf('\nspeech and music clip cap: %d\n', speechMusicCap);

for lab = ["speech", "music"]
    items = pool(pool.label == lab, :);
    items = sample_evenly(items, speechMusicCap);
    fprintf('\n[%s] %d source files\n', lab, height(items));
    parts{end+1} = process_items(items, cfg, out, speechMusicCap); %#ok<SAGROW>
end
rows = vertcat(parts{:});
rows.split = assign_splits(rows, cfg.dataset.split);
check_group_splits(rows);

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

%% helper functions
function T = empty_items()
T = table(strings(0,1), strings(0,1), strings(0,1), strings(0,1), strings(0,1), strings(0,1), ...
    'VariableNames', {'path', 'label', 'source', 'group', 'sourceClass', 'sourceFolder'});
end

function f = list_audio(folder)
f = strings(0, 1);
if ~isfolder(folder), return; end
for ext = ["wav", "flac", "mp3"]
    d = dir(fullfile(folder, '**', char("*." + ext)));
    d = d(~startsWith({d.name}, '.'));
    if isempty(d), continue; end
    f = [f; string(fullfile({d.folder}, {d.name}))']; %#ok<AGROW>
end
f = sort(f);
end

function T = list_librispeech(raw, splits)
T = empty_items();
base = fullfile(raw, 'librispeech', 'LibriSpeech');
if ~isfolder(base), warning('Missing %s', base); return; end
for k = 1:numel(splits)
    splitName = string(splits{k});
    splitFolder = fullfile(base, char(splitName));
    speakers = dir(splitFolder);
    speakers = speakers([speakers.isdir]);
    speakers = speakers(~ismember({speakers.name}, {'.', '..'}));
    for j = 1:numel(speakers)
        speakerId = string(speakers(j).name);
        files = dir(fullfile(speakers(j).folder, speakers(j).name, '**', '*.flac'));
        if isempty(files), continue; end
        f = string(fullfile({files.folder}, {files.name}))';
        n = numel(f);
        items = table(f, repmat("speech", n, 1), repmat("librispeech", n, 1), ...
            repmat(speakerId, n, 1), repmat(splitName, n, 1), repmat(speakerId, n, 1), ...
            'VariableNames', T.Properties.VariableNames);
        T = [T; items]; %#ok<AGROW>
    end
end
T = sortrows(T, 'path');
end

function T = list_musan(raw, labels)
T = empty_items();
base = fullfile(raw, 'musan');
if ~isfolder(base), warning('Missing %s', base); return; end
for k = 1:numel(labels)
    classFolder = fullfile(base, char(labels(k)));
    subfolders = dir(classFolder);
    subfolders = subfolders([subfolders.isdir]);
    subfolders = subfolders(~ismember({subfolders.name}, {'.', '..'}));
    for j = 1:numel(subfolders)
        folderName = string(subfolders(j).name);
        f = list_audio(fullfile(classFolder, char(folderName)));
        n = numel(f);
        if n == 0, continue; end
        relative = erase(f, string(base) + filesep);
        items = table(f, repmat(labels(k), n, 1), repmat("musan", n, 1), "musan/" + relative, ...
            repmat("", n, 1), repmat(folderName, n, 1), 'VariableNames', T.Properties.VariableNames);
        T = [T; items]; %#ok<AGROW>
    end
end
end

function T = list_urbansound8k(raw, exclude)
T = empty_items();
base = fullfile(raw, 'UrbanSound8K');
csv  = fullfile(base, 'metadata', 'UrbanSound8K.csv');
if ~isfile(csv), warning('Missing %s', csv); return; end
meta = readtable(csv, 'TextType', 'string');
meta = meta(~ismember(string(meta.class), exclude), :);
n = height(meta);
p = string(base) + filesep + "audio" + filesep + "fold" + string(meta.fold) + filesep + string(meta.slice_file_name);
T = table(p, repmat("noise", n, 1), repmat("urbansound8k", n, 1), "urbansound8k/" + string(meta.fsID), string(meta.class), repmat("", n, 1), ...
    'VariableNames', T.Properties.VariableNames);
end

function T = list_gtzan(raw)
T = empty_items();
base = fullfile(raw, 'gtzan_music_speech');
if ~isfolder(base), warning('Missing %s', base); return; end
for lab = ["music", "speech"]
    folder = fullfile(base, char(lab + "_wav"));
    f = list_audio(folder);
    n = numel(f);
    if n == 0, continue; end
    relative = erase(f, string(base) + filesep);
    items = table(f, repmat(lab, n, 1), repmat("gtzan", n, 1), "gtzan/" + relative, repmat("", n, 1), repmat(lab + "_wav", n, 1), ...
        'VariableNames', T.Properties.VariableNames);
    T = [T; items]; %#ok<AGROW>
end
end

function R = process_items(items, cfg, out, cap)
fs     = cfg.audio.fs;
order  = randperm(height(items));
relp   = strings(0, 1);  lab = strings(0, 1);  src = strings(0, 1);
grp    = strings(0, 1);  orig = strings(0, 1);  sourceClass = strings(0, 1);
srcFolder = strings(0, 1);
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
        fname = sprintf('%s_%s_%s_%02d.wav', items.source(ii), items.sourceFolder(ii), stem, c - 1);
        audiowrite(fullfile(folder, fname), clips{c}, fs, 'BitsPerSample', 16);
        count = count + 1;
        relp(end+1, 1) = label + "/" + fname;                       %#ok<AGROW>
        lab(end+1, 1)  = label;                                      %#ok<AGROW>
        src(end+1, 1)  = items.source(ii);                           %#ok<AGROW>
        grp(end+1, 1)  = items.group(ii);                            %#ok<AGROW>
        orig(end+1, 1) = erase(items.path(ii), string(cfg.root) + filesep); %#ok<AGROW>
        sourceClass(end+1, 1) = items.sourceClass(ii);                    %#ok<AGROW>
        srcFolder(end+1, 1) = items.sourceFolder(ii);                     %#ok<AGROW>
    end
    if count >= nextReport
        fprintf('  %d clips\n', count);
        nextReport = nextReport + 250;
    end
end
fprintf('  done: %d clips\n', count);
R = table(relp, lab, src, grp, orig, sourceClass, srcFolder, ...
    'VariableNames', {'path', 'label', 'source', 'group', 'orig', 'sourceClass', 'sourceFolder'});
end

function items = sample_evenly(items, cap)
if isempty(items), return; end
folders = unique(items.sourceFolder);
folderItems = cell(numel(folders), 1);
folderOrder = zeros(numel(folders), 1);
for k = 1:numel(folders)
    idx = find(items.sourceFolder == folders(k));
    folderItems{k} = idx(randperm(numel(idx)));
end
selected = zeros(min(cap, height(items)), 1);
count = 0;
while count < numel(selected)
    for k = 1:numel(folders)
        folderOrder(k) = folderOrder(k) + 1;
        if folderOrder(k) <= numel(folderItems{k}) && count < numel(selected)
            count = count + 1;
            selected(count) = folderItems{k}(folderOrder(k));
        end
    end
    if all(folderOrder >= cellfun(@numel, folderItems)), break; end
end
items = items(selected(1:count), :);
end

function check_group_splits(T)
keys = T.source + "/" + T.group;
[groups, ~, gi] = unique(keys);
for k = 1:numel(groups)
    if numel(unique(T.split(gi == k))) > 1
        error('prepare_data:GroupLeak', 'Source recording appears in multiple splits: %s', groups(k));
    end
end
end

function split = assign_splits(T, frac)
%whole recordings stay in one split to prevent leakage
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
