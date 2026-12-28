function files = finish_subject(EEG, p)
% FINISH_SUBJECT  From a fitted dataset to exported epochs.
%   EEG  dataset returned by run_subject with p.components = 'review'
%   p    same struct, with p.components set to the reviewed indices ([] = none)

cfg = EEG.etc.dp.cfg;
T   = EEG.etc.dp_trials;
EEG = dp_apply_ica(EEG, p.components);
[X, times, T] = dp_epoch(EEG.data, T, cfg);
files = dp_export(p.out, p.subject, X, times, {EEG.chanlocs.labels}, T, EEG.etc.dp);
fprintf('sub-%s %s: %d of %d epochs kept, %d channels rebuilt, %d components removed\n', ...
    p.subject, p.task, size(X, 3), numel(T.trial), numel(EEG.etc.dp.bad), ...
    numel(EEG.etc.dp.components_removed));
end
