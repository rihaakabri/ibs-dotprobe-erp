function out = run_analysis(p)
% RUN_ANALYSIS  Exported epochs to statistics tables and figures.
%   p.epochs        folder written by run_subject
%   p.participants  participants.tsv (see config/participants_template.tsv)
%   p.task          'body' or 'face'
%   p.duration      picture duration in ms, 50 or 500
%   p.out           output folder (keep it outside the repository)
%   p.covariates    optional, columns of participants.tsv, e.g. {'bdi'}
%   p.config        optional, a changed copy of an_config(p.task)

if isfield(p, 'config'), a = p.config; else, a = an_config(p.task); end
[study, people] = an_load_study(p.epochs, p.participants, p.task, a);
if ~exist(p.out, 'dir'), mkdir(p.out); end
group = {study.group}';
cov = zeros(numel(study), 0);
if isfield(p, 'covariates')
    for c = 1:numel(p.covariates)
        cov(:, c) = str2double(people.(p.covariates{c})([study.row]));
    end
end
M  = an_measure(study, a, p.duration);
nK = size(a.component, 1);  nE = numel(a.conditions);  sides = {'left', 'right'};

% 1. Group x Stimulus x Hemisphere for every component and region. The group
%    interactions that involve the stimulus form one corrected family.
anova = [];
for k = 1:nK
    Y = reshape(permute(M.amp(:, k, :, :), [1 4 3 2]), numel(study), []);   % hemisphere fastest
    r = an_mixed_anova(Y, group, [nE + 1, 2], {'stimulus', 'hemisphere'}, cov);
    for i = 1:numel(r)
        r(i).component = a.component{k, 1};  r(i).region = a.component{k, 3};
        r(i).probe_overlap = double(M.overlap(k));  r(i).p_holm = NaN;
    end
    anova = [anova, r]; %#ok<AGROW>
end
family = find(ismember({anova.effect}, {'group x stimulus', 'group x stimulus x hemisphere'}));
q = an_holm([anova(family).p]);
for i = 1:numel(family), anova(family(i)).p_holm = q(i); end

% 2. Which groups differ? Emotional minus neutral, all pairs, corrected together.
pairs = [];
combos = nchoosek(1:numel(a.groups), 2);
for k = 1:nK
    for h = 1:2
        for c = 1:nE
            d = M.amp(:, k, c, h) - M.amp(:, k, end, h);
            for j = 1:size(combos, 1)
                g = a.groups(combos(j, :));
                r = an_welch(d(strcmp(group, g{1})), d(strcmp(group, g{2})));
                r.component = a.component{k, 1};
                r.region    = [sides{h} ' ' a.component{k, 3}];
                r.condition = a.conditions{c};
                r.contrast  = [g{1} ' - ' g{2}];
                pairs = [pairs, r]; %#ok<AGROW>
            end
        end
    end
end
q = an_holm([pairs.p]);
for i = 1:numel(pairs), pairs(i).p_holm = q(i); end

% 3. N2pc: does it differ between groups or emotional conditions?
n2pc = an_mixed_anova(M.n2pc, group, nE, {'stimulus'}, cov);

% 4. Whole-epoch check at one site, no window chosen in advance.
site = a.region.parietooccipital{1};
[~, ch] = ismember(site, study(1).labels);
t = study(1).times;
waves = cell(1, nE);  lateral = cell(1, nE);  clusters = [];
for c = 1:nE
    waves{c} = zeros(numel(study), numel(t));
    for s = 1:numel(study)
        waves{c}(s, :) = average(study(s), ch, a.conditions{c}, p.duration) ...
                       - average(study(s), ch, a.reference, p.duration);
    end
    lateral{c} = M.lat(:, :, c);
    r = an_cluster(waves{c}, group, t, a);
    for i = 1:numel(r), r(i).condition = a.conditions{c}; end
    if ~isempty(r), clusters = [clusters, r]; end %#ok<AGROW>
end

amp = struct([]);
for s = 1:numel(study)
    for k = 1:nK
        for c = 1:nE + 1
            for h = 1:2
                amp(end+1).subject = study(s).id; %#ok<AGROW>
                amp(end).group     = study(s).group;
                amp(end).condition = M.names{c};
                amp(end).component = a.component{k, 1};
                amp(end).region    = a.component{k, 3};
                amp(end).hemisphere = sides{h};
                amp(end).trials    = M.n(s, c);
                amp(end).amplitude = M.amp(s, k, c, h);
                amp(end).sme       = M.sme(s, k, c, h);
            end
        end
    end
end

an_write_csv(fullfile(p.out, 'amplitudes.csv'), amp);
an_write_csv(fullfile(p.out, 'anova.csv'), anova);
an_write_csv(fullfile(p.out, 'group_contrasts.csv'), pairs);
an_write_csv(fullfile(p.out, 'n2pc_anova.csv'), n2pc);
if ~isempty(clusters), an_write_csv(fullfile(p.out, 'clusters.csv'), clusters); end

marks = {p.duration, 'pictures off'; M.probe, 'dot appears'};
if M.probe - p.duration < 35, marks = marks(2, :); end
here = strcmp(a.component(:, 3), 'parietooccipital');
label = strjoin(site, '/');
an_plot_erp(fullfile(p.out, 'erp.png'), t, waves, ...
    cellfun(@(c) [c ' minus ' a.reference ', ' label], a.conditions, 'UniformOutput', false), ...
    group, a, marks, a.component(here, 1:2));
an_plot_erp(fullfile(p.out, 'n2pc.png'), t, lateral, ...
    cellfun(@(c) [c ': contralateral minus ipsilateral'], a.conditions, 'UniformOutput', false), ...
    group, a, marks, {'N2pc', a.n2pc.window});

out = struct('anova', anova, 'pairs', pairs, 'n2pc', n2pc, 'clusters', clusters, 'measures', M);
end

function w = average(D, ch, condition, duration)
e = D.T.epoch(strcmp(D.T.condition, condition) & D.T.duration == duration);
w = mean(mean(D.X(ch, :, e(~isnan(e))), 3), 1);
end
