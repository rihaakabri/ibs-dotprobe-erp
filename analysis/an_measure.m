function M = an_measure(study, a, duration)
% AN_MEASURE  Component amplitudes, measurement error and N2pc.
%   M.amp    participants x component-regions x conditions x hemispheres
%   M.sme    standardized measurement error of each value, SD / sqrt(trials)
%   M.n      usable trials, participants x conditions
%   M.n2pc   participants x emotional conditions (contra minus ipsilateral)
%   M.lat    the same difference as a wave: participants x samples x conditions
%   M.probe  measured dot onset (ms); M.overlap marks windows it reaches

names = [a.conditions, {a.reference}];
nS = numel(study); nC = numel(names); nK = size(a.component, 1);
t  = study(1).times;
M.names = names;
M.amp = nan(nS, nK, nC, 2);  M.sme = M.amp;  M.n = nan(nS, nC);
M.n2pc = nan(nS, numel(a.conditions));
M.lat  = nan(nS, numel(t), numel(a.conditions));
onset  = nan(nS, 1);

for s = 1:nS
    D = study(s);
    [~, order] = sort(D.T.epoch(~isnan(D.T.epoch)));     % rows in epoch order
    keep  = find(~isnan(D.T.epoch));  keep = keep(order);
    cond  = D.T.condition(keep);
    dur   = D.T.duration(keep);
    side  = D.T.emotion_side(keep);
    onset(s) = median(D.T.probe_ms(D.T.duration == duration));

    for c = 1:nC
        m = strcmp(cond, names{c}) & dur == duration;
        M.n(s, c) = sum(m);
        if sum(m) < a.min_trials
            error('an:trials', ['sub-%s: %d usable %s trials, fewer than %d. Exclude the participant ' ...
                'in participants.tsv and give the reason.'], D.id, sum(m), names{c}, a.min_trials);
        end
        for k = 1:nK
            w = window(t, a.component{k, 2});
            for h = 1:2
                ch = pick(D, a.region.(a.component{k, 3}){h});
                v  = squeeze(mean(mean(D.X(ch, w, m), 1), 2));      % one value per trial
                M.amp(s, k, c, h) = mean(v);
                M.sme(s, k, c, h) = std(v) / sqrt(numel(v));
            end
        end
        if c <= numel(a.conditions)
            % Average left- and right-side trials separately, then combine them
            % equally, so hemispheric asymmetry cannot pass for an N2pc.
            L = m & strcmp(side, 'left');  R = m & strcmp(side, 'right');
            if min(sum(L), sum(R)) < 5
                error('an:sides', 'sub-%s: too few trials on one side.', D.id);
            end
            l = pick(D, a.n2pc.sites{1});  r = pick(D, a.n2pc.sites{2});
            wave = @(ch, q) mean(mean(D.X(ch, :, q), 3), 1);
            M.lat(s, :, c) = ((wave(r, L) - wave(l, L)) + (wave(l, R) - wave(r, R))) / 2;
            M.n2pc(s, c)   = mean(M.lat(s, window(t, a.n2pc.window), c));
        end
    end
end
if any(isnan(onset)) || any(abs(onset - median(onset)) > 35)
    error('an:timing', 'The dot does not appear at the same time for everyone.');
end
M.probe   = median(onset);
M.overlap = cellfun(@(w) w(2) > M.probe + a.probe_latency, a.component(:, 2));
end

function w = window(t, lim)
w = t >= lim(1) & t < lim(2);
if lim(1) < t(1) || lim(2) > t(end) + 1.5 * (t(2) - t(1))
    error('an:window', 'Window %d-%d ms is outside the epoch.', lim(1), lim(2));
end
end

function idx = pick(D, names)
[ok, idx] = ismember(names, D.labels);
if ~all(ok), error('an:channel', 'sub-%s: a channel is missing.', D.id); end
end
