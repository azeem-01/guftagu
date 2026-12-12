%% train model

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();
rng(cfg.seed);
res = cfg.paths.results;
if ~isfolder(res), mkdir(res); end

fd = cfg.paths.features;
tr = load(fullfile(fd, 'features_train.mat'));
va = load(fullfile(fd, 'features_val.mat'));
te = load(fullfile(fd, 'features_test.mat'));
ex = load(fullfile(fd, 'features_external.mat'));
au = load(fullfile(fd, 'features_train_aug.mat'));

labels    = string(cfg.dataset.labels);
K         = numel(labels);
featNames = tr.featNames;
classCounts = accumarray(tr.y, 1, [K 1]);
if any(classCounts == 0)
    error('train_model:MissingTrainingClass', 'No training samples for: %s', ...
        strjoin(cellstr(labels(classCounts == 0)), ', '));
end

%% standardise with training split statistics only
mu = mean(tr.X, 1);
sg = std(tr.X, 0, 1);
sg(sg < 1e-8) = 1;
z = @(X) (X - mu) ./ sg;
Ztr = z(tr.X);  Zva = z(va.X);  Zte = z(te.X);  Zex = z(ex.X);  Zau = z(au.Xa);

%% nearest centroid baseline
centroids = zeros(K, size(Ztr, 2));
for k = 1:K
    centroids(k, :) = mean(Ztr(tr.y == k, :), 1);
end

%% train networks
fprintf('Training MLP on the clean training set ...\n');
netC = train_mlp(Ztr, tr.y, Zva, va.y, cfg, K);
fprintf('Training MLP on training set + augmented copy ...\n');
netA = train_mlp([Ztr; Zau], [tr.y; au.ya], Zva, va.y, cfg, K);

%% evaluate test and external data
names = {'nearest centroid', 'MLP clean', 'MLP augmented'};
predT = {nearest_centroid(centroids, Zte), predict_net(netC, Zte), predict_net(netA, Zte)};
predE = {nearest_centroid(centroids, Zex), predict_net(netC, Zex), predict_net(netA, Zex)};

acc = zeros(3, 1);  f1m = zeros(3, 1);  accExt = nan(3, 1);  Cs = cell(3, 1);
for i = 1:3
    [Cs{i}, acc(i), f1m(i)] = confusion_stats(te.y, predT{i}, K);
    if ~isempty(ex.y)
        accExt(i) = mean(predE{i} == ex.y);
    end
end

fprintf('\n%-18s %10s %10s %14s\n', 'model', 'test acc', 'macro-F1', 'GTZAN acc');
for i = 1:3
    fprintf('%-18s %10.3f %10.3f %14.3f\n', names{i}, acc(i), f1m(i), accExt(i));
end
writetable(table(string(names'), acc, f1m, accExt, 'VariableNames', ...
    {'model', 'test_accuracy', 'test_macro_f1', 'gtzan_accuracy'}), fullfile(res, 'metrics.csv'));

figure('Name', 'Confusion matrices', 'Position', [100 100 1200 400]);
for i = 1:3
    subplot(1, 3, i);
    plot_confusion(Cs{i}, cellstr(labels), sprintf('%s (acc %.1f%%)', names{i}, 100 * acc(i)));
end
saveas(gcf, fullfile(res, 'confusion_test.png'));

%% permutation importance
base = mean(predict_net(netC, Zva) == va.y);
imp  = zeros(1, size(Zva, 2));
for j = 1:size(Zva, 2)
    d = zeros(1, 5);
    for r = 1:5
        Zp = Zva;
        Zp(:, j) = Zp(randperm(size(Zp, 1)), j);
        d(r) = base - mean(predict_net(netC, Zp) == va.y);
    end
    imp(j) = mean(d);
end
[impSorted, ord] = sort(imp, 'descend');
nTop = 15;
figure('Name', 'Feature importance', 'Position', [100 100 700 500]);
barh(impSorted(nTop:-1:1));
set(gca, 'YTick', 1:nTop, 'YTickLabel', strrep(featNames(ord(nTop:-1:1)), '_', '\_'));
xlabel('Drop in validation accuracy when the feature is shuffled'); grid on
title('Permutation importance (top 15)');
saveas(gcf, fullfile(res, 'feature_importance.png'));

save(fullfile(res, 'model.mat'), 'netC', 'netA', 'mu', 'sg', 'featNames', 'labels');
fprintf('\nSaved model and figures to %s\n', res);

%% helper functions
function net = train_mlp(Xtr, ytr, Xva, yva, cfg, K)
X = [Xtr; Xva]';
y = [ytr; yva];
T = double((1:K)' == y');

net = patternnet(cfg.net.hidden, 'trainscg');
net.trainParam.epochs     = cfg.net.maxEpochs;
net.trainParam.max_fail   = cfg.net.maxFail;
net.trainParam.showWindow = false;
net.divideFcn = 'divideind';
net.divideParam.trainInd = 1:size(Xtr, 1);
net.divideParam.valInd   = size(Xtr, 1) + (1:size(Xva, 1));
net.divideParam.testInd  = [];
counts = accumarray(ytr, 1, [K 1]);
if any(counts == 0)
    error('train_model:MissingTrainingClass', 'Every class needs training samples');
end
ew = ones(1, numel(y));
if any(counts ~= counts(1))
    for k = 1:K
        ew(y == k) = sum(counts) / (K * counts(k));
    end
    fprintf('Using inverse-frequency training error weights:');
    fprintf(' %.3f', sum(counts) ./ (K * counts));
    fprintf('\n');
end
net = train(net, X, T, [], [], ew);
end

function p = predict_net(net, Z)
if isempty(Z), p = zeros(0, 1); return; end
[~, p] = max(net(Z'), [], 1);
p = p(:);
end

function p = nearest_centroid(C, Z)
if isempty(Z), p = zeros(0, 1); return; end
D = zeros(size(Z, 1), size(C, 1));
for k = 1:size(C, 1)
    D(:, k) = sum((Z - C(k, :)).^2, 2);
end
[~, p] = min(D, [], 2);
end
