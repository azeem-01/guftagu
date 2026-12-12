%% evaluate gtzan classes

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
M = load(fullfile(cfg.paths.results, 'model.mat'));
tr = load(fullfile(cfg.paths.features, 'features_train.mat'));
ex = load(fullfile(cfg.paths.features, 'features_external.mat'));

labels = string(M.labels);
speechId = find(labels == "speech", 1);
musicId = find(labels == "music", 1);
if isempty(speechId) || isempty(musicId)
    error('evaluate_gtzan_classes:MissingClass', 'GTZAN evaluation needs speech and music labels');
end
mu = M.mu;
sg = M.sg;
Ztr = (tr.X - mu) ./ sg;
Zex = (ex.X - mu) ./ sg;
K = numel(labels);

centroids = zeros(K, size(Ztr, 2));
for k = 1:K
    centroids(k, :) = mean(Ztr(tr.y == k, :), 1);
end
predictions = {nearest_centroid(centroids, Zex), predict_net(M.netC, Zex), ...
    predict_net(M.netA, Zex)};
modelNames = ["nearest centroid"; "MLP clean"; "MLP augmented"];
classIds = [speechId; musicId];
classNames = labels(classIds);
accuracy = zeros(numel(modelNames), numel(classIds));
for i = 1:numel(modelNames)
    for j = 1:numel(classIds)
        idx = ex.y == classIds(j);
        accuracy(i, j) = mean(predictions{i}(idx) == ex.y(idx));
    end
end

fprintf('GTZAN external accuracy by class\n');
fprintf('%-18s %10s %10s\n', 'model', 'speech', 'music');
for i = 1:numel(modelNames)
    fprintf('%-18s %10.3f %10.3f\n', modelNames(i), accuracy(i, 1), accuracy(i, 2));
end
modelRows = strings(numel(modelNames) * numel(classIds), 1);
classRows = strings(size(modelRows));
accuracyRows = zeros(size(modelRows));
row = 0;
for i = 1:numel(modelNames)
    for j = 1:numel(classIds)
        row = row + 1;
        modelRows(row) = modelNames(i);
        classRows(row) = classNames(j);
        accuracyRows(row) = accuracy(i, j);
    end
end
rows = table(modelRows, classRows, accuracyRows, ...
    'VariableNames', {'model', 'class', 'accuracy'});
writetable(rows, fullfile(cfg.paths.results, 'gtzan_class_metrics.csv'));

%% helper functions
function p = predict_net(net, Z)
[~, p] = max(net(Z'), [], 1);
p = p(:);
end

function p = nearest_centroid(C, Z)
D = zeros(size(Z, 1), size(C, 1));
for k = 1:size(C, 1)
    D(:, k) = sum((Z - C(k, :)).^2, 2);
end
[~, p] = min(D, [], 2);
end
