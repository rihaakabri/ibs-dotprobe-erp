function cfg = dp_config(task)
% DP_CONFIG  Acquisition map, trigger codes and processing parameters.
%   cfg = dp_config('body')   bloating / pain / neutral body images
%   cfg = dp_config('face')   anger / disgust / neutral faces
%
% Every number used downstream lives here, so a change is made once and is
% written into the exported provenance record.

% --- acquisition: rows of the squeezed recorder matrix, 512 Hz, microvolts
cfg.fs           = 512;
cfg.rows.eeg     = 2:65;      % 64 channels, montage order (row 1 is unused)
cfg.rows.eog     = 66:68;
cfg.rows.trigger = 69;
cfg.drop_labels  = {'A2'};    % earlobe channel, not a scalp site

% --- filtering (Hz), zero-phase FIR
cfg.highpass     = 0.1;       % data that become the ERP
cfg.lowpass      = 30;        % 50 Hz lies in the stop band: no notch needed
cfg.ica_highpass = 1;         % training copy only, see dp_fit_ica

% --- bad channels (clean_rawdata criteria)
cfg.chan_corr    = 0.85;
cfg.line_noise   = 4;
cfg.max_bad_time = 0.5;
% Blinks alone can make these sites fail the correlation criterion, yet ICA
% needs them to isolate blinks. They are reported for review, not removed.
cfg.review_only  = {'Fp1','Fpz','Fp2','AF7','AF3','AFz','AF4','AF8'};

% --- ICLabel rejection thresholds (probability)
cfg.ic_eye       = 0.80;
cfg.ic_muscle    = 0.80;
cfg.ica_seed     = 42;

% --- epochs. SECONDS. pop_epoch takes seconds but pop_rmbase takes
% milliseconds, so dp_epoch does its own indexing in one unit.
cfg.epoch        = [-0.2 0.8];
cfg.baseline     = [-0.2 0];  % half-open: the onset sample is excluded
cfg.reject_pp    = 100;       % peak-to-peak microvolts, any channel

% --- trial timing (ms): pictures, optional blank screen, then the probe.
% The blank is read from the trigger times of each recording, see
% dp_parse_triggers. These are the only values it may take.
cfg.duration     = [50 500];  % how long the pictures stay on
cfg.blank        = [300 0];
cfg.timing_tol   = 35;        % accepted display jitter

% --- response codes 6:11 encode congruency x picture duration
cfg.resp.code       = [6 7 8 9 10 11];
cfg.resp.duration   = [500 50 500 50 500 50];
cfg.resp.congruency = {'incongruent','incongruent','congruent','congruent','neutral','neutral'};

cfg.task = lower(task);
switch cfg.task
    case 'body'
        cfg.code.fixation = 12; cfg.code.probe = 13; cfg.code.trial_end = 14;
        cfg.stim.code     = [52 53 54];
        cfg.stim.name     = {'bloating','pain','neutral'};
        cfg.log_fields    = {'bloatPic','painPic'};
    case 'face'
        cfg.code.fixation = 2;  cfg.code.probe = 3;  cfg.code.trial_end = 4;
        cfg.stim.code     = [50 51 54];
        cfg.stim.name     = {'anger','disgust','neutral'};
        cfg.log_fields    = {'angryPic','disgustPic'};
    otherwise
        error('dp:task', 'Unknown task "%s". Use body or face.', task);
end
end
