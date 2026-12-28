function files = run_subject(p)
% RUN_SUBJECT  Raw recording to exported epochs for one participant and task.
%
%   p.raw        .mat holding the recorder matrix in variable "data"
%   p.montage    EEGLAB location file with 64 labels in recording order
%   p.log        task log (bodyRawData.mat / FaceRawData.mat), optional
%   p.pictures   picture index (BODYpictureIndex.mat / FACEpictureIndex.mat)
%   p.subject    coded id, e.g. '0101'
%   p.task       'body' or 'face'
%   p.bad        channels judged bad by eye, e.g. {'T7'}
%   p.components 'iclabel', a vector of reviewed indices, or 'review'
%   p.out        output directory (keep it outside the repository)
%
% With p.components = 'review' the fitted dataset is returned instead. Look at
% it with pop_selectcomps, put the chosen indices in p.components and pass the
% SAME dataset to finish_subject: component order may change in a new fit.

cfg = dp_config(p.task);
S   = load(p.raw, 'data');
raw = squeeze(S.data);
T   = dp_parse_triggers(raw(cfg.rows.trigger, :), cfg);
fprintf('Blank between pictures and dot: %d ms\n', max(T.blank_ms));
if isfield(p, 'log') && ~isempty(p.log)
    L = load(p.log, 'data');
    I = load(p.pictures, 'picIndex');
    T = dp_attach_log(T, L.data, I.picIndex, cfg);
end

rand('twister', cfg.ica_seed); %#ok<RAND>  runica draws from rand
if ~isfield(p, 'bad'), p.bad = {}; end
EEG = dp_fit_ica(raw, readlocs(p.montage), cfg, p.bad);
EEG.etc.dp_trials = T;
if ischar(p.components) && strcmp(p.components, 'review')
    files = EEG;
else
    files = finish_subject(EEG, p);
end
end
