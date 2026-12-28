function [X, times, T] = dp_epoch(data, T, cfg)
% DP_EPOCH  Cut picture-locked epochs, subtract the baseline, screen them.
%   X      channels x samples x kept trials, single, microvolts
%   times  milliseconds from picture onset
%   T      input table with peak_to_peak, epoch (index into X) and status
%
% The baseline is the mean of every pre-stimulus sample, per channel and
% trial. A one-sample baseline would write that sample's noise into the whole
% epoch, so the function refuses a window shorter than 100 ms.

off   = round(cfg.epoch(1) * cfg.fs) : round(cfg.epoch(2) * cfg.fs) - 1;
times = 1000 * off / cfg.fs;
base  = times >= 1000 * cfg.baseline(1) & times < 1000 * cfg.baseline(2);
if sum(base) < 0.1 * cfg.fs
    error('dp:baseline', 'Baseline has only %d samples. Units are seconds.', sum(base));
end

n = numel(T.trial);
T.peak_to_peak = nan(n, 1);
T.epoch        = nan(n, 1);
X = zeros(size(data, 1), numel(off), n, 'single');
kept = 0;
for k = 1:n
    if ~strcmp(T.status{k}, 'ok'), continue, end
    ii = T.sample(k) + off;
    if ii(1) < 1 || ii(end) > size(data, 2)
        T.status{k} = 'recording_edge';
        continue
    end
    y  = double(data(:, ii));
    y  = y - mean(y(:, base), 2);
    pp = max(y, [], 2) - min(y, [], 2);
    T.peak_to_peak(k) = max(pp);
    if any(pp == 0)
        T.status{k} = 'flat_channel';
    elseif max(pp) > cfg.reject_pp
        T.status{k} = 'amplitude';
    else
        kept = kept + 1;
        X(:, :, kept) = single(y);
        T.epoch(k) = kept;
    end
end
X = X(:, :, 1:kept);
end
