function files = dp_export(outDir, subject, X, times, labels, T, info)
% DP_EXPORT  Write one participant for run_analysis.
%   sub-<id>_task-<task>_epo.mat      X, times, labels, T
%   sub-<id>_task-<task>_trials.csv   one row per trial, kept or not
%   sub-<id>_task-<task>_prep.json    parameters and decisions
%
% Group membership is deliberately not stored. It has one source,
% participants.tsv, so it cannot drift between files.

if isempty(regexp(subject, '^[A-Za-z0-9]+$', 'once'))
    error('dp:subject', 'Use a coded alphanumeric participant id.');
end
if ~exist(outDir, 'dir'), mkdir(outDir); end
stem = fullfile(outDir, sprintf('sub-%s_task-%s', subject, info.cfg.task));
files = {[stem '_epo.mat'], [stem '_trials.csv'], [stem '_prep.json']};
if exist(files{1}, 'file'), error('dp:exists', 'Refusing to overwrite %s', files{1}); end

labels = labels(:)'; %#ok<NASGU>
save(files{1}, 'X', 'times', 'labels', 'T', '-v7');

names = fieldnames(T);
f = fopen(files{2}, 'w');
fprintf(f, '%s\n', strjoin(names', ','));
for k = 1:numel(T.trial)
    row = cell(1, numel(names));
    for j = 1:numel(names)
        v = T.(names{j});
        if iscell(v), row{j} = v{k};
        elseif isnan(v(k)), row{j} = '';
        else, row{j} = sprintf('%.10g', v(k));
        end
    end
    fprintf(f, '%s\n', strjoin(row, ','));
end
fclose(f);

info = rmfield(info, 'montage');
info.software = version();
f = fopen(files{3}, 'w');
fprintf(f, '%s\n', jsonencode(info));
fclose(f);
end
