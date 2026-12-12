%% extract features

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);

featDir = cfg.paths.features;
if ~isfolder(featDir), mkdir(featDir); end

labels = string(cfg.dataset.labels);
meta   = readtable(fullfile(cfg.paths.processed, 'metadata.csv'), 'TextType', 'string');
[~, featNames] = extract_features(0.1 * randn(cfg.audio.fs * 3, 1), cfg);

for split = ["train", "val", "test", "external"]
    T = meta(meta.split == split, :);
    fprintf('\n[%s] %d clips\n', split, height(T));
    X = features_for_table(T, cfg, false);
    [~, y] = ismember(T.label, labels);
    paths = T.path;
    sourceClass = T.sourceClass;
    save(fullfile(featDir, "features_" + split + ".mat"), 'X', 'y', 'paths', 'sourceClass', 'featNames');
end

T = meta(meta.split == "train", :);
fprintf('\n[train, augmented copy] %d clips\n', height(T));
Xa = features_for_table(T, cfg, true);
[~, ya] = ismember(T.label, labels);
save(fullfile(featDir, 'features_train_aug.mat'), 'Xa', 'ya', 'featNames');
fprintf('\nFeatures saved to %s\n', featDir);

%% helper functions
function X = features_for_table(T, cfg, augment)
n = height(T);
X = zeros(n, 35);
for i = 1:n
    x = audioread(char(fullfile(cfg.paths.processed, T.path(i))));
    if augment
        x = augment_clip(x, cfg);
    end
    X(i, :) = extract_features(x, cfg);
    if mod(i, 250) == 0
        fprintf('  %d / %d\n', i, n);
    end
end
end
