function [study, people] = an_load_study(folder, participantsFile, task, a)
% AN_LOAD_STUDY  Load included participants and refuse inconsistent input.
%
% participants.tsv is the only source of group and eligibility. The checks
% target mistakes that give plausible but wrong statistics: a wrong group
% label, one recording used twice, or epochs without baseline correction.

people = read_tsv(participantsFile);
need = {'participant_id', 'group', 'include', 'exclusion_reason'};
if ~all(isfield(people, need))
    error('an:columns', 'participants.tsv needs: %s', strjoin(need, ', '));
end
id = people.participant_id;
if numel(unique(id)) ~= numel(id), error('an:duplicate', 'Participant ids are not unique.'); end
if ~all(ismember(people.group, a.groups)), error('an:group', 'Unknown group label.'); end
if ~all(ismember(people.include, {'0', '1'})), error('an:include', 'include must be 0 or 1.'); end
out = strcmp(people.include, '0');
if any(out & cellfun(@isempty, people.exclusion_reason))
    error('an:reason', 'Every exclusion needs a written reason.');
end

use = find(~out);
study = struct('id', {}, 'group', {}, 'X', {}, 'times', {}, 'labels', {}, 'T', {}, 'row', {});
for k = 1:numel(use)
    s = id{use(k)};
    f = fullfile(folder, sprintf('sub-%s_task-%s_epo.mat', s, task));
    if ~exist(f, 'file'), error('an:missing', 'Not found: %s', f); end
    D = load(f);
    X = double(D.X);
    if size(X, 3) ~= sum(~isnan(D.T.epoch)) || size(X, 1) ~= numel(D.labels) || size(X, 2) ~= numel(D.times)
        error('an:size', 'sub-%s: epochs, trial table and channels disagree.', s);
    end
    base = mean(X(:, D.times < 0, :), 2);
    if any(~isfinite(X(:))) || max(abs(base(:))) > 0.01
        error('an:baseline', 'sub-%s: pre-stimulus mean is not zero.', s);
    end
    for j = 1:numel(study)
        if isequal(size(study(j).X), size(X)) && isequal(study(j).X, X)
            error('an:sameData', 'sub-%s and sub-%s hold identical data.', s, study(j).id);
        end
    end
    if k > 1 && ~(isequal(study(1).labels, D.labels) && isequal(study(1).times, D.times))
        error('an:montage', 'sub-%s: channels or time axis differ from sub-%s.', s, study(1).id);
    end
    study(k) = struct('id', s, 'group', people.group{use(k)}, 'X', X, 'times', D.times, ...
                      'labels', {D.labels}, 'T', D.T, 'row', use(k));
end
end

function S = read_tsv(file)
f = fopen(file, 'r');
if f < 0, error('an:missing', 'Not found: %s', file); end
text = fread(f, Inf, 'uint8=>char')';
fclose(f);
lines = regexp(strtrim(text), '\r?\n', 'split');
tab   = sprintf('\t');
names = strtrim(regexp(lines{1}, tab, 'split'));
for j = 1:numel(names), S.(names{j}) = repmat({''}, numel(lines) - 1, 1); end
for i = 2:numel(lines)
    v = strtrim(regexp(lines{i}, tab, 'split'));
    for j = 1:min(numel(v), numel(names)), S.(names{j}){i-1} = v{j}; end
end
end
