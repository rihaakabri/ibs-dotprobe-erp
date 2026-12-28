function EEG = dp_apply_ica(EEG, components)
% DP_APPLY_ICA  Remove components, rebuild bad channels, average reference.
%   components = 'iclabel'  use the ICLabel thresholds in dp_config
%   components = [2 5]      indices chosen by visual review of THIS fit
%   components = []         keep all
%
% Order matters: interpolate first, so the average reference is computed over
% the same electrodes in every participant.

info = EEG.etc.dp;
nIC  = size(EEG.icaweights, 1);
if ischar(components)
    if ~strcmp(components, 'iclabel'), error('dp:components', 'Use ''iclabel'' or indices.'); end
    if ~exist('pop_iclabel', 'file'), error('dp:dependency', 'ICLabel is not installed.'); end
    L = pop_iclabel(EEG, 'default');
    P = L.etc.ic_classification.ICLabel.classifications;   % brain muscle eye ...
    remove = find(P(:, 3) >= info.cfg.ic_eye | P(:, 2) >= info.cfg.ic_muscle)';
    info.component_method = 'iclabel';
else
    remove = unique(components(:))';
    if any(remove < 1 | remove > nIC | remove ~= round(remove)) || numel(remove) == nIC
        error('dp:components', 'Component indices must be integers in 1..%d and not all of them.', nIC);
    end
    info.component_method = 'visual';
end
if ~isempty(remove), EEG = pop_subcomp(EEG, remove, 0); end
if ~isempty(info.bad), EEG = eeg_interp(EEG, info.montage, 'spherical'); end
EEG = pop_reref(EEG, []);
info.components_removed = remove;
info.components_total   = nIC;
EEG.etc.dp = info;
end
