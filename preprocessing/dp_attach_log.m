function T = dp_attach_log(T, data, picIndex, cfg)
% DP_ATTACH_LOG  Add what the triggers do not carry: picture side, probe
% side, reaction time and accuracy.
%
% data and picIndex are the variables saved by the Psychtoolbox task. Column
% order: left picture, right picture, congruency (0/1/3), probe side (1 left,
% 2 right), duration (s), RT (s), response side, correct, invalid flag.
%
% The EEG and the log are matched by order, then the condition of EVERY trial
% is compared. Any disagreement stops the run, because a one-trial slip would
% silently swap hemifields and destroy a lateralised component such as N2pc.

n = numel(T.trial);
if size(data, 1) ~= n
    error('dp:logLength', 'EEG has %d picture onsets, the log has %d trials.', n, size(data, 1));
end
first  = double(picIndex.(cfg.log_fields{1})(:));
second = double(picIndex.(cfg.log_fields{2})(:));
emo    = [first; second];

T.emotion_side = repmat({'none'}, n, 1);
T.probe_side   = repmat({'unknown'}, n, 1);
T.rt_ms        = nan(n, 1);
T.correct      = nan(n, 1);
sides = {'left', 'right'};
kinds = {'incongruent', 'congruent'};

for k = 1:n
    pics = data(k, 1:2);
    hit  = ismember(pics, emo);
    if any(ismember(pics, first)),      name = cfg.stim.name{1};
    elseif any(ismember(pics, second)), name = cfg.stim.name{2};
    else,                               name = 'neutral';
    end
    if ~strcmp(name, T.condition{k})
        error('dp:logOrder', 'Trial %d: EEG says %s, log says %s.', k, T.condition{k}, name);
    end
    if ~isnan(T.duration(k)) && round(1000 * data(k, 5)) ~= T.duration(k)
        error('dp:logOrder', 'Trial %d: stimulus durations disagree.', k);
    end

    if data(k, 3) == 3, cong = 'neutral'; else, cong = kinds{data(k, 3) + 1}; end
    if ~isnan(T.response_code(k)) && ~strcmp(cong, T.congruency{k})
        error('dp:logOrder', 'Trial %d: congruency disagrees.', k);
    end
    T.congruency{k} = cong;                 % also fills trials with no response
    if sum(hit) == 1, T.emotion_side{k} = sides{hit}; end
    T.probe_side{k} = sides{data(k, 4)};
    if ~isnan(data(k, 7))
        T.rt_ms(k)   = 1000 * data(k, 6);
        T.correct(k) = double(data(k, 4) == data(k, 7));
    end
end
end
