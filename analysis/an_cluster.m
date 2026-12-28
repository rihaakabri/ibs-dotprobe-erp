function R = an_cluster(W, group, times, a)
% AN_CLUSTER  Do the groups differ anywhere in the epoch?
%   W  participants x samples
%   R  struct array: start_ms, end_ms, mass, p
%
% One-way F at every sample, neighbouring samples above threshold form a
% cluster, and its summed F is compared with the largest cluster after
% shuffling the group labels. A small p says that the groups differ
% somewhere. It does not fix when the difference begins or ends.

g = unique(group);
id = zeros(numel(group), 1);
for j = 1:numel(g), id(strcmp(group, g{j})) = j; end
crit = an_dist('Fcrit', a.alpha, numel(g) - 1, numel(id) - numel(g));

[first, last, mass] = clusters(fwave(W, id), crit);
rand('twister', a.seed); %#ok<RAND>
top = zeros(a.permutations, 1);
for b = 1:a.permutations
    [~, shuffled] = sort(rand(numel(id), 1));
    [~, ~, m] = clusters(fwave(W, id(shuffled)), crit);
    if ~isempty(m), top(b) = max(m); end
end
R = struct('start_ms', {}, 'end_ms', {}, 'mass', {}, 'p', {});
for c = 1:numel(mass)
    R(c) = struct('start_ms', times(first(c)), 'end_ms', times(last(c)), 'mass', mass(c), ...
                  'p', (1 + sum(top >= mass(c))) / (1 + a.permutations));
end
end

function F = fwave(W, id)
k = max(id);  n = size(W, 1);  grand = mean(W, 1);
between = 0;  within = 0;
for j = 1:k
    x = W(id == j, :);  m = mean(x, 1);
    between = between + size(x, 1) * (m - grand).^2;
    within  = within + sum((x - repmat(m, size(x, 1), 1)).^2, 1);
end
F = (between / (k - 1)) ./ (within / (n - k));
end

function [first, last, mass] = clusters(F, crit)
d = diff([0, F > crit, 0]);
first = find(d == 1);  last = find(d == -1) - 1;
mass = zeros(size(first));
for c = 1:numel(first), mass(c) = sum(F(first(c):last(c))); end
end
