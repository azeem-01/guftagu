function [C, acc, f1macro, f1] = confusion_stats(yTrue, yPred, K)
%rows are true classes and columns are predicted classes
C   = accumarray([yTrue(:) yPred(:)], 1, [K K]);
acc = trace(C) / max(sum(C(:)), 1);

prec = diag(C)' ./ (sum(C, 1) + eps);
rec  = diag(C)' ./ (sum(C, 2)' + eps);
f1   = 2 * prec .* rec ./ (prec + rec + eps);
f1macro = mean(f1);
end
