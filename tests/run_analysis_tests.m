% RUN_ANALYSIS_TESTS  Statistics and measurement. Needs no toolbox.
here = fileparts(mfilename('fullpath'));  root = fileparts(here);
addpath(here); addpath(root); addpath(fullfile(root, 'analysis'));
near = @(x, y) all(abs(x - y) < 1e-4);
nOk = 0;

% --- mixed ANOVA with unequal groups. Reference values were computed
% independently in Python (between-subject row also with statsmodels).
Y = [-1.82 -1.34 0.5 -0.51 -2.81 -1.17; -2.41 -1.64 -3.4 -1.55 -1.55 -0.21; 0.31 0.51 -1.5 2.25 -1.92 1.1
     -1.38 -1.93 -1.71 -1.73 -0.67 -1.16; 3.36 0.05 1.87 0.98 2.65 -0.24; -0.11 0.44 -1.25 1.21 0.41 1.24
     1.21 -0.73 0.35 0.94 1.0 1.1; 1.0 1.1 1.81 2.02 1.47 1.57; 2.84 0.27 1.39 2.14 -0.18 0.41
     -0.04 0.72 -0.47 2.22 -0.41 0.11; 0.71 0.52 1.82 0.94 -0.16 0.18; -1.18 1.03 -0.96 -1.44 1.87 -0.32
     0.44 3.47 1.29 2.68 0.79 1.37; -0.51 -0.73 0.2 1.1 1.97 3.6; -0.48 1.56 -0.06 0.4 -0.93 -0.93];
g   = [repmat({'A'}, 6, 1); repmat({'B'}, 5, 1); repmat({'C'}, 4, 1)];
bdi = [19 12 18 8 22 15 16 18 15 14 21 16 10 17 6]';
want = {'group', 2.751398, 0.103859; 'st', 0.224908, 0.729190; 'group x st', 0.799878, 0.506606
        'h', 1.859864, 0.197676; 'group x h', 0.380452, 0.691511; 'st x h', 0.933537, 0.402267
        'group x st x h', 2.759547, 0.055639};
withBdi = [3.628078 0.061646; 0.239540 0.713205; 0.760686 0.525897; 1.724734 0.215819
           0.083730 0.920260; 0.858651 0.431103; 1.925206 0.147926];
R = an_mixed_anova(Y, g, [3 2], {'st', 'h'});
B = an_mixed_anova(Y, g, [3 2], {'st', 'h'}, bdi);
for i = 1:size(want, 1)
    r = R(strcmp({R.effect}, want{i, 1}));
    assert(near([r.F r.p], [want{i, 2:3}]), want{i, 1});
    r = B(strcmp({B.effect}, want{i, 1}));
    assert(near([r.F r.p], withBdi(i, :)), want{i, 1});
end
nOk = nOk + 14;

% --- Welch and Hedges' g against pingouin, Holm by hand
r = an_welch(Y(1:6, 1), Y(7:11, 1));
assert(near([r.t r.df r.p r.hedges_g], [-1.525336 7.661387 0.167337 -0.795899]) || ...
       (near([r.t r.df r.p], [-1.525336 7.661387 0.167337]) && abs(r.hedges_g + 0.795899) < 2e-3));
assert(abs(r.ci_low + 3.75) < 0.01 && abs(r.ci_high - 0.78) < 0.01);
assert(near(an_holm([0.04 0.001 0.03 0.2]), [0.09 0.004 0.09 0.2]));
assert(near(an_dist('F', an_dist('Fcrit', 0.05, 2, 42), 2, 42), 0.05));
nOk = nOk + 4;

% --- false positives with no true effect and unequal groups
randn('state', 8); %#ok<RAND>
g = [repmat({'A'}, 11, 1); repmat({'B'}, 8, 1); repmat({'C'}, 8, 1)];
hit = 0;  runs = 400;
for i = 1:runs
    R = an_mixed_anova(randn(27, 6), g, [3 2], {'st', 'h'});
    hit = hit + (R(strcmp({R.effect}, 'group x st')).p < 0.05);
end
assert(hit / runs > 0.025 && hit / runs < 0.08);
fprintf('false-positive rate with no effect: %.3f\n', hit / runs);
nOk = nOk + 1;

% --- whole analysis on test files
d = tempname();
truth = an_simulate_study(d, [10 9 8], 5, 1);
a = an_config('face');  a.groups = {'A', 'B', 'C'};  a.permutations = 200;
p = struct('epochs', d, 'participants', fullfile(d, 'participants.tsv'), 'task', 'face', ...
           'duration', 500, 'out', fullfile(d, 'out'), 'config', a);
p.covariates = {'bdi'};
o = run_analysis(p);
s = o.pairs([o.pairs.p_holm] < 0.05);
assert(~isempty(s) && all(strcmp({s.component}, truth{1})) && all(strcmp({s.region}, truth{2})) ...
       && all(strcmp({s.condition}, truth{3})));
assert(numel(o.pairs) == 84 && ~any(o.measures.overlap) && mean(o.measures.n2pc(:)) < -0.5);
for f = {'amplitudes.csv', 'anova.csv', 'group_contrasts.csv', 'n2pc_anova.csv', 'erp.png', 'n2pc.png'}
    assert(exist(fullfile(p.out, f{1}), 'file') == 2, f{1});
end
nOk = nOk + 3;

% --- input that must be refused
load_ = @() an_load_study(d, p.participants, 'face', a);
one = fullfile(d, 'sub-T101_task-face_epo.mat');  two = fullfile(d, 'sub-T102_task-face_epo.mat');
keep = [tempname() '.mat'];  copyfile(one, keep);
copyfile(two, one);
assert(strcmp(code(load_), 'an:sameData'));                       % one recording twice
D = load(keep);  D.X = D.X - repmat(D.X(:, D.times == 0, :), [1 numel(D.times) 1]);
save(one, '-struct', 'D', '-v7');
assert(strcmp(code(load_), 'an:baseline'));                       % one-sample baseline
copyfile(keep, one);
b = a;  b.groups = {'A', 'B'};
assert(strcmp(code(@() an_load_study(d, p.participants, 'face', b)), 'an:group'));
study = an_load_study(d, p.participants, 'face', a);
b = a;  b.min_trials = 40;
assert(strcmp(code(@() an_measure(study, b, 500)), 'an:trials'));
study(1).T.probe_ms(:) = 500;
assert(strcmp(code(@() an_measure(study, a, 500)), 'an:timing')); % two task versions mixed
nOk = nOk + 5;
delete(keep);

fprintf('%d analysis checks passed\n', nOk);
