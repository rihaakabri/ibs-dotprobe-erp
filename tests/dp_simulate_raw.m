function [raw, data, picIndex, truth] = dp_simulate_raw(cfg, nTrials, seed, blank)
% DP_SIMULATE_RAW  Recorder matrix plus task log with a known answer.
% Same row layout, trigger order and log columns as the real task.
if nargin < 4, blank = 300; end
randn('state', seed); rand('twister', seed); %#ok<RAND>
fs   = cfg.fs;
step = round(2.6 * fs);
n    = 8 * fs + nTrials * step;
raw  = zeros(69, n);
raw(cfg.rows.eeg, :) = 3 * randn(64, n);

a = (20:2:30)'; b = (21:2:31)';
picIndex = struct(cfg.log_fields{1}, a, cfg.log_fields{2}, b);
data = zeros(nTrials, 9);
truth.onset = zeros(nTrials, 1);
truth.name  = cell(nTrials, 1);
for k = 1:nTrials
    c   = mod(k - 1, 3) + 1;             % condition
    dur = cfg.duration(mod(floor((k - 1) / 3), 2) + 1);
    left = rand < 0.5;
    if c == 3
        data(k, 1:3) = [14 14 3]; data(k, 4) = 1 + (rand < 0.5);
    else
        if c == 1, emo = a(1); else, emo = b(1); end
        cong = double(rand < 0.5);
        data(k, 1:3) = [14 emo cong];
        if left, data(k, 1:2) = [emo 14]; end
        side = 2 - left;                 % emotional side: 1 left, 2 right
        if cong, data(k, 4) = side; else, data(k, 4) = 3 - side; end
    end
    data(k, 5:8) = [dur / 1000, 0.4, data(k, 4), 1];
    s = 5 * fs + (k - 1) * step;
    col = find([0 1 3] == data(k, 3));
    r   = cfg.resp.code(2 * (col - 1) + 1 + (dur == 50));
    p   = s + round((dur + blank) / 1000 * fs);
    t   = cfg.rows.trigger;
    raw(t, s - round(0.5 * fs) + (0:1)) = cfg.code.fixation;
    raw(t, s + (0:1))                   = cfg.stim.code(c);
    raw(t, p + (0:1))                   = cfg.code.probe;
    raw(t, p + round(0.4 * fs) + (0:1)) = r;
    raw(t, p + round(0.4 * fs) + (4:5)) = cfg.code.trial_end;
    truth.onset(k) = s;
    truth.name{k}  = cfg.stim.name{c};
end
end
