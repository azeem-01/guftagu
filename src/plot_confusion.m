function plot_confusion(C, labels, titleText)
%PLOT_CONFUSION  Row-normalised confusion matrix with counts (base MATLAB only).
K  = size(C, 1);
Cn = C ./ max(sum(C, 2), 1);
imagesc(Cn, [0 1]);
colormap(gca, flipud(gray(256)));
axis square
set(gca, 'XTick', 1:K, 'XTickLabel', labels, 'YTick', 1:K, 'YTickLabel', labels);
xlabel('Predicted'); ylabel('True');
title(titleText);
for i = 1:K
    for j = 1:K
        if Cn(i, j) > 0.5, col = 'w'; else, col = 'k'; end
        text(j, i, sprintf('%d\n(%.0f%%)', C(i, j), 100 * Cn(i, j)), ...
            'HorizontalAlignment', 'center', 'Color', col);
    end
end
end
