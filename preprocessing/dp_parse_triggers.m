function T = dp_parse_triggers(trigger, cfg)
% DP_PARSE_TRIGGERS  One row per picture pair, accepted or not.
%
% Within a trial the task sends: fixation, picture onset, probe onset,
% response (only if the participant responds), trial end. The search for a
% probe or response stops at the next fixation, trial end or picture, so a
% lost marker can never be filled with one from the following trial.
%
% The blank between pictures and probe is measured, not assumed: of the values
% allowed in dp_config, the one that fits the recording is used for all trials.
%
% T is a struct of column vectors. T.status is 'ok' or the reason for
% exclusion. Trials without a response stay 'ok': they are valid for a
% picture-locked ERP and are flagged by T.response_code = NaN.

x = double(trigger(:));
if any(~isfinite(x)) || any(x ~= round(x))
    error('dp:trigger', 'The trigger channel must hold finite integers.');
end
idx   = find(x ~= 0 & [true; diff(x) ~= 0]);   % leading edges only
codes = x(idx);
isStim = ismember(codes, cfg.stim.code);
first  = find(isStim);
if isempty(first)
    error('dp:noTrials', 'No %s picture codes found. Check the task and trigger row.', cfg.task);
end

n = numel(first);
T.trial         = (1:n)';
T.sample        = idx(first);
T.condition     = cell(n, 1);
T.probe_ms      = nan(n, 1);     % measured, from picture onset
T.duration      = nan(n, 1);     % pictures on screen, nominal
T.blank_ms      = nan(n, 1);     % blank before the probe, nominal
T.response_code = nan(n, 1);
T.congruency    = repmat({'unknown'}, n, 1);
T.status        = repmat({'ok'}, n, 1);
blank     = find_blank(idx, codes, first, cfg);
stopCodes = [cfg.code.fixation cfg.code.trial_end cfg.stim.code];

for k = 1:n
    a = first(k);
    T.condition{k} = cfg.stim.name{cfg.stim.code == codes(a)};

    rest = codes(a+1:end);
    stop = find(ismember(rest, stopCodes), 1);
    if isempty(stop), stop = numel(rest) + 1; end
    seq  = a + (1:stop-1);

    probe = seq(codes(seq) == cfg.code.probe);
    if numel(probe) ~= 1
        T.status{k} = 'probe_marker';
        continue
    end
    T.probe_ms(k) = 1000 * (idx(probe) - idx(a)) / cfg.fs;
    [gap, j] = min(abs(cfg.duration + blank - T.probe_ms(k)));
    if gap > cfg.timing_tol
        T.status{k} = 'timing_out_of_range';
        continue
    end
    T.duration(k) = cfg.duration(j);
    T.blank_ms(k) = blank;

    resp = seq(ismember(codes(seq), cfg.resp.code));
    if isempty(resp), continue, end                       % no key press
    if numel(resp) > 1 || resp < probe
        T.status{k} = 'response_marker';
        continue
    end
    r = find(cfg.resp.code == codes(resp));
    isNeutral = strcmp(T.condition{k}, 'neutral');
    if cfg.resp.duration(r) ~= T.duration(k) || strcmp(cfg.resp.congruency{r}, 'neutral') ~= isNeutral
        T.status{k} = 'code_mismatch';
        continue
    end
    T.response_code(k) = codes(resp);
    T.congruency{k}    = cfg.resp.congruency{r};
end
end

function blank = find_blank(idx, codes, first, cfg)
% Which allowed blank explains the picture-to-probe intervals?
gap  = [];
for a = first(first < numel(codes))'
    if codes(a+1) == cfg.code.probe
        gap(end+1) = 1000 * (idx(a+1) - idx(a)) / cfg.fs; %#ok<AGROW>
    end
end
if isempty(gap), error('dp:timing', 'No probe marker follows any picture.'); end
fits = zeros(size(cfg.blank));
for b = 1:numel(cfg.blank)
    d = abs(gap(:) - (cfg.duration + cfg.blank(b)));
    fits(b) = mean(min(d, [], 2) <= cfg.timing_tol);
end
[best, b] = max(fits);
if best < 0.9
    error('dp:timing', ['Picture-to-probe intervals do not fit the task: median %.0f ms. ' ...
        'Check cfg.duration and cfg.blank.'], median(gap));
end
blank = cfg.blank(b);
end
