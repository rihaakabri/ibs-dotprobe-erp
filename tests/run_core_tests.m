% RUN_CORE_TESTS  Trigger, log and epoch logic. Needs no toolbox.
% MATLAB or GNU Octave, from the repository folder:  addpath tests; run_core_tests
here = fileparts(mfilename('fullpath'));
addpath(here); addpath(fileparts(here)); addpath(fullfile(fileparts(here), 'preprocessing'));
nOk = 0;

for task = {'body', 'face'}
    cfg = dp_config(task{1});
    [raw, data, pics, truth] = dp_simulate_raw(cfg, 24, 7);
    trig = raw(cfg.rows.trigger, :);
    T = dp_parse_triggers(trig, cfg);
    assert(isequal(T.sample, truth.onset) && isequal(T.condition, truth.name));
    assert(all(strcmp(T.status, 'ok')) && all(ismember(T.duration, cfg.duration)));
    L = dp_attach_log(T, data, pics, cfg);
    emo = ~strcmp(T.condition, 'neutral');
    same = strcmp(L.emotion_side, L.probe_side);
    assert(isequal(same(emo), strcmp(L.congruency(emo), 'congruent')));
    nOk = nOk + 2;

    % a log shifted by one trial must be refused
    assert(strcmp(code(@() dp_attach_log(T, circshift(data, 1), pics, cfg)), 'dp:logOrder'));
    assert(strcmp(code(@() dp_attach_log(T, data(2:end, :), pics, cfg)), 'dp:logLength'));
    nOk = nOk + 2;
end

cfg  = dp_config('body');
[raw, data, pics, truth] = dp_simulate_raw(cfg, 12, 3);
trig = raw(cfg.rows.trigger, :);

% a deleted probe marker is not borrowed from the next trial
x = trig; s = truth.onset(4); w = s + (1:450); x(w(x(w) == cfg.code.probe)) = 0;
T = dp_parse_triggers(x, cfg);
assert(strcmp(T.status{4}, 'probe_marker') && all(strcmp(T.status([1:3 5:12]), 'ok')));

% no key press: kept for the ERP, congruency recovered from the log
x = trig; w = truth.onset(5) + (1:900); x(w(ismember(x(w), cfg.resp.code))) = 0;
d = data; d(5, 7) = NaN;
T = dp_attach_log(dp_parse_triggers(x, cfg), d, pics, cfg);
assert(strcmp(T.status{5}, 'ok') && isnan(T.response_code(5)) && isnan(T.rt_ms(5)));
assert(~strcmp(T.congruency{5}, 'unknown'));

% the blank is measured from the recording; an unknown timing is refused
for blank = [0 300]
    r = dp_simulate_raw(cfg, 12, 3, blank);
    B = dp_parse_triggers(r(cfg.rows.trigger, :), cfg);
    assert(all(B.blank_ms == blank) && all(abs(B.probe_ms - B.duration - blank) < 3));
    assert(all(strcmp(B.status, 'ok')));
end
r = dp_simulate_raw(cfg, 12, 3, 150);
assert(strcmp(code(@() dp_parse_triggers(r(cfg.rows.trigger, :), cfg)), 'dp:timing'));
nOk = nOk + 3;

% wrong task selected
assert(strcmp(code(@() dp_parse_triggers([0 50 0 3 0], cfg)), 'dp:noTrials'));
nOk = nOk + 3;

% baseline: a constant offset vanishes, a post-stimulus step survives intact
T = dp_parse_triggers(trig, cfg);
sig = 40 * ones(2, size(raw, 2)) + 0.01 * randn(2, size(raw, 2));
for s = truth.onset', sig(:, s:s + 409) = sig(:, s:s + 409) + 5; end
sig(1, truth.onset(2) + 100) = 400;                    % artefact
[X, times, T] = dp_epoch(sig, T, cfg);
assert(numel(times) == 512 && times(103) == 0 && size(X, 3) == 11);
assert(max(max(abs(mean(X(:, times < 0, :), 2)))) < 1e-4);
assert(all(all(abs(mean(X(:, times >= 0, :), 2) - 5) < 0.01)));
assert(strcmp(T.status{2}, 'amplitude') && isnan(T.epoch(2)) && T.epoch(3) == 2);
bad = cfg; bad.baseline = [-0.0002 0];                 % milliseconds typed as seconds
assert(strcmp(code(@() dp_epoch(sig, T, bad)), 'dp:baseline'));
nOk = nOk + 5;

fprintf('%d core checks passed\n', nOk);
