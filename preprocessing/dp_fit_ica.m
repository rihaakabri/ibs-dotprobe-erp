function EEG = dp_fit_ica(raw, chanlocs, cfg, badLabels)
% DP_FIT_ICA  Continuous stage: filter, find bad channels, fit ICA.
%   raw       squeezed recorder matrix (rows x samples), microvolts
%   chanlocs  EEGLAB location struct for cfg.rows.eeg, in recording order
%   badLabels cell array of channels judged bad by eye (may be empty)
%
% Nothing is cut out of the recording, so trigger samples stay valid.

if nargin < 4, badLabels = {}; end
need('pop_eegfiltnew', 'firfilt');
if size(raw, 1) < cfg.rows.trigger
    error('dp:rows', 'Expected at least %d rows, found %d.', cfg.rows.trigger, size(raw, 1));
end
labels = {chanlocs.labels};
if numel(labels) ~= numel(cfg.rows.eeg) || numel(unique(lower(labels))) ~= numel(labels)
    error('dp:montage', 'The montage must give one unique label per EEG row.');
end
unknown = setdiff(badLabels, labels);
if ~isempty(unknown), error('dp:label', 'Unknown channel: %s', unknown{1}); end

EEG = eeg_emptyset();
EEG.setname = ['dotprobe_' cfg.task];
EEG.data    = double(raw(cfg.rows.eeg, :));
EEG.srate   = cfg.fs;
EEG.nbchan  = size(EEG.data, 1);
EEG.pnts    = size(EEG.data, 2);
EEG.trials  = 1;
EEG.xmin    = 0;
EEG.xmax    = (EEG.pnts - 1) / cfg.fs;
EEG.chanlocs = chanlocs;
EEG = eeg_checkset(EEG);

EEG = pop_eegfiltnew(EEG, 'locutoff', cfg.highpass, 'plotfreqz', 0);
EEG = pop_eegfiltnew(EEG, 'hicutoff', cfg.lowpass,  'plotfreqz', 0);
EEG = pop_select(EEG, 'nochannel', find(ismember(labels, cfg.drop_labels)));
montage = EEG.chanlocs;                       % target for interpolation

% Automatic detection adds to the visual decision; it never overrides it.
auto = {}; review = {};
if exist('clean_channels', 'file')
    probe = pop_eegfiltnew(EEG, 'locutoff', 0.5, 'plotfreqz', 0);
    kept  = clean_channels(probe, cfg.chan_corr, cfg.line_noise, [], cfg.max_bad_time);
    found  = setdiff({montage.labels}, {kept.chanlocs.labels});
    review = intersect(found, cfg.review_only);
    auto   = setdiff(found, cfg.review_only);
    if ~isempty(review)
        fprintf('Look at these frontal channels before accepting them: %s\n', strjoin(review, ' '));
    end
else
    warning('dp:noCleanRawdata', 'clean_rawdata not found: only the supplied bad channels are used.');
end
bad = setdiff(union(auto, badLabels), cfg.drop_labels);
if ~isempty(bad)
    EEG = pop_select(EEG, 'nochannel', find(ismember({EEG.chanlocs.labels}, bad)));
end

% ICA is unstable with slow drift, but a 1 Hz high-pass distorts P300/LPP.
% So: train on a 1 Hz copy and transfer the weights to the 0.1 Hz data.
train = pop_eegfiltnew(EEG, 'locutoff', cfg.ica_highpass, 'plotfreqz', 0);
C  = cov(double(train.data'));
ev = sort(eig((C + C') / 2), 'descend');
k  = sum(ev > ev(1) * 1e-7);
opts = {'icatype', 'runica', 'extended', 1, 'interrupt', 'off', 'rndreset', 'no'};
if k < train.nbchan, opts = [opts {'pca', k}]; end      % rank-deficient data only
train = pop_runica(train, opts{:});
EEG.icaweights  = train.icaweights;
EEG.icasphere   = train.icasphere;
EEG.icachansind = 1:EEG.nbchan;
EEG.icawinv     = pinv(EEG.icaweights * EEG.icasphere);
EEG.icaact      = [];
EEG = eeg_checkset(EEG);

EEG.etc.dp = struct('cfg', cfg, 'rank', k, 'montage', montage);
EEG.etc.dp.bad_auto   = auto;
EEG.etc.dp.review     = review;
EEG.etc.dp.bad_manual = badLabels;
EEG.etc.dp.bad        = bad;
end

function need(fn, plugin)
if ~exist(fn, 'file')
    error('dp:dependency', '%s not found. Start EEGLAB and install %s.', fn, plugin);
end
end
