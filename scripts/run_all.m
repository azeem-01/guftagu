%% run all

runAll_here  = fileparts(mfilename('fullpath'));
runAll_steps = {'prepare_data', 'extract_all_features', 'analyze_features', ...
                'verify_channels', 'compare_pitch', 'train_model', ...
                'evaluate_gtzan_classes', 'evaluate_robustness', 'run_demo'};

for runAll_k = 1:numel(runAll_steps)
    fprintf('\n================ %s ================\n', runAll_steps{runAll_k});
    run(fullfile(runAll_here, [runAll_steps{runAll_k} '.m']));
end
fprintf('\nPipeline finished. Figures and tables are in the results folder.\n');
