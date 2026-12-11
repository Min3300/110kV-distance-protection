% One-click reconstruction, three actual Simulink simulations, and validation.
projectRoot=fileparts(mfilename('fullpath'));
addpath(fullfile(projectRoot,'scripts'));
run_all_cases;
verify_model;
fprintf('Completed. See results/summary.csv and results/validation.txt\n');
