% RUN_EEGLAB_TEST  Full continuous pipeline on simulated data with EEGLAB.
% Plants a blink source, two dead channels and a known evoked response, then
% checks that the blink goes, the channels are rebuilt and the response stays.
% Set DP_EEGLAB to the EEGLAB folder. DP_OUT optionally sets the export folder.
here = fileparts(mfilename('fullpath'));
addpath(here); addpath(fileparts(here)); addpath(fullfile(fileparts(here), 'preprocessing'));
root = getenv('DP_EEGLAB');
addpath(root); addpath(genpath(fullfile(root, 'functions')));
addpath(genpath(fullfile(root, 'plugins', 'firfilt')));
addpath(genpath(fullfile(root, 'plugins', 'dipfit')));
addpath(genpath(fullfile(root, 'plugins', 'clean_rawdata')));
warning('off', 'all');

cfg  = dp_config('body');
elc = readlocs(fullfile(root, 'plugins', 'dipfit', 'standard_BEM', 'elec', 'standard_1005.elc'));
names = {'Fp1','Fp2','AF7','AF3','AFz','AF4','AF8','F7','F5','F3','F1','Fz','F2','F4','F6','F8', ...
    'FT7','FC5','FC3','FC1','FCz','FC2','FC4','FC6','FT8','T7','C5','C3','C1','Cz','C2','C4','C6','T8', ...
    'TP7','CP5','CP3','CP1','CPz','CP2','CP4','CP6','TP8','P7','P5','P3','P1','Pz','P2','P4','P6','P8', ...
    'PO7','PO3','POz','PO4','PO8','O1','Oz','O2','Iz','FT9','FT10','A2'};
[~, m] = ismember(names, {elc.labels});
assert(all(m > 0), 'Montage lacks a channel');
locs = elc(m);

[raw, data, picIndex, truth] = dp_simulate_raw(cfg, 48, 11);
n  = size(raw, 2);  fs = cfg.fs;
xyz = [[locs.X]' [locs.Y]' [locs.Z]']; xyz = xyz ./ sqrt(sum(xyz .^ 2, 2));
near = @(lab) exp(-sum((xyz - xyz(strcmp({locs.labels}, lab), :)) .^ 2, 2) / 0.25);
% background: smooth fields from every site plus a little sensor noise
field = exp(-(2 - 2 * xyz * xyz') / 0.5);  field = field ./ sqrt(sum(field .^ 2, 2));
slow  = filter(ones(1, 20) / 20, 1, randn(size(xyz, 1), n), [], 2) * sqrt(20);
raw(cfg.rows.eeg, :) = raw(cfg.rows.eeg, :) / 3 + 8 * field * slow;
evoked = zeros(1, n);  bump = 8 * exp(-(((0:409) / fs - 0.4) / 0.06) .^ 2 / 2);
for s = truth.onset', evoked(s:s + 409) = evoked(s:s + 409) + bump; end
eyes  = exp(-sum((xyz - [0 1 -0.35] / norm([0 1 -0.35])) .^ 2, 2) / 0.6);
blink = zeros(1, n); k = exp(-((-100:100) / 40) .^ 2);
for s = 600:2000:n - 300, blink(s + (-100:100)) = 180 * k; end
raw(cfg.rows.eeg, :) = raw(cfg.rows.eeg, :) + near('PO7') * evoked + eyes * blink;
% Two, because eeg_interp fails under Octave when exactly one is missing.
dead = {'CP4', 'FC3'};
raw(cfg.rows.eeg(ismember({locs.labels}, dead)), :) = 60 * randn(2, n);

T   = dp_attach_log(dp_parse_triggers(raw(69, :), cfg), data, picIndex, cfg);
% Go through the public entry point, with files on disk as a user would
tmp = tempname(); mkdir(tmp);
p = struct('subject', '9001', 'task', 'body', 'components', 'review', 'out', fullfile(tmp, 'out'), ...
    'raw', fullfile(tmp, 'raw.mat'), 'log', fullfile(tmp, 'log.mat'), ...
    'pictures', fullfile(tmp, 'pics.mat'), 'montage', fullfile(tmp, 'cap.ced'));
trialLog = data;
data = reshape(raw, 1, size(raw, 1), []); save(p.raw, 'data', '-v7');
data = trialLog;                          save(p.log, 'data', '-v7');
save(p.pictures, 'picIndex', '-v7');
writelocs(locs, p.montage, 'filetype', 'chanedit');
EEG = run_subject(p);
fprintf('bad channels found: %s\n', strjoin(EEG.etc.dp.bad_auto, ' '));
assert(all(ismember(dead, EEG.etc.dp.bad_auto)) && numel(EEG.etc.dp.bad_auto) <= 3);
keep = EEG.icaweights * EEG.icasphere * reshape(EEG.data, EEG.nbchan, []);
c = zeros(1, size(keep, 1));
for i = 1:numel(c), r = corrcoef(keep(i, :), blink); c(i) = abs(r(1, 2)); end
[best, ic] = max(c);
fprintf('blink component %d, r = %.3f\n', ic, best);
assert(best > 0.9);
before = dp_apply_ica(EEG, []);
after  = dp_apply_ica(EEG, ic);
assert(after.nbchan == 63 && all(ismember(dead, {after.chanlocs.labels})));
[~, ~, T0] = dp_epoch(before.data, T, cfg);
[X, times, T1] = dp_epoch(after.data, T, cfg);
fprintf('epochs kept: %d without ICA cleaning, %d with\n', ...
    sum(strcmp(T0.status, 'ok')), sum(strcmp(T1.status, 'ok')));
assert(sum(strcmp(T1.status, 'ok')) > sum(strcmp(T0.status, 'ok')));

g = near('PO7'); g = g(1:63); g = g - mean(g);        % truth after average reference
[~, order] = ismember({after.chanlocs.labels}, {locs.labels});
erp  = mean(double(X), 3);
peak = mean(erp(:, times >= 380 & times <= 420), 2);
want = g(order) * mean(bump(196:216));
r = corrcoef(peak, want);
fprintf('topography recovered: r = %.3f, gain %.2f\n', r(1, 2), want \ peak);
assert(r(1, 2) > 0.9 && abs(want \ peak - 1) < 0.2);

p.components = ic;
if ~isempty(getenv('DP_OUT')), p.out = getenv('DP_OUT'); end
files = finish_subject(EEG, p);
S = load(files{1});
assert(isequal(size(S.X), size(X)) && max(abs(S.X(:) - X(:))) < 1e-3);
disp('EEGLAB pipeline test passed');
