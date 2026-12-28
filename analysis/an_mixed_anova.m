function R = an_mixed_anova(Y, group, levels, names, covariates)
% AN_MIXED_ANOVA  One between factor, any number of within factors.
%   Y       participants x cells, the LAST within factor varying fastest
%   group   cell array with one label per participant
%   levels  number of levels of each within factor, e.g. [3 2]
%   names   their names, e.g. {'stimulus','hemisphere'}
%   covariates  participants x covariates (optional)
%   R       struct array: effect, F, df1, df2, eps, p, eta2p
%
% Type III tests for unequal groups with Greenhouse-Geisser correction. Each
% within effect is scored once per participant with orthonormal contrasts, so
% the error term is always participants. No toolbox is needed.

if nargin < 5, covariates = zeros(size(Y, 1), 0); end
n = size(Y, 1);
if numel(group) ~= n || size(Y, 2) ~= prod(levels) || size(covariates, 1) ~= n
    error('an:design', 'Sizes of data, groups, levels and covariates disagree.');
end
if any(isnan(Y(:))) || any(isnan(covariates(:)))
    error('an:missingCell', 'Every participant needs every cell and covariate.');
end
g = unique(group);  nG = numel(g);
G = zeros(n, nG - 1);                                  % effect coding
for j = 1:nG - 1
    G(:, j) = strcmp(group(:), g{j}) - strcmp(group(:), g{nG});
end
C    = covariates - repmat(mean(covariates, 1), n, 1);
one  = ones(n, 1);
full = [one G C];
dfP  = n - rank(full);

R = struct('effect', {}, 'F', {}, 'df1', {}, 'df2', {}, 'eps', {}, 'p', {}, 'eta2p', {});
nW = numel(levels);
for code = 0:2^nW - 1
    in = logical(bitget(code, 1:nW));
    K  = 1;
    for w = 1:nW
        k = levels(w);
        if in(w)
            Q = null(ones(1, k))';                     % orthonormal contrasts
        else
            Q = ones(1, k) / sqrt(k);
        end
        K = kron(K, Q);
    end
    Z = Y * K';  q = size(Z, 2);
    E = sse(Z, full);
    gg = trace(E)^2 / (q * trace(E * E));
    label = strjoin(names(in), ' x ');
    if any(in), R(end+1) = test(label, Z, [G C], E, 1, q, dfP, gg); end %#ok<AGROW>
    if any(in), label = ['group x ' label]; else, label = 'group'; end
    R(end+1) = test(label, Z, [one C], E, nG - 1, q, dfP, gg); %#ok<AGROW>
end
end

function r = test(label, Z, reduced, E, df, q, dfP, gg)
ss = trace(sse(Z, reduced)) - trace(E);
r.effect = label;
r.F      = (ss / (q * df)) / (trace(E) / (q * dfP));
r.df1    = q * df;
r.df2    = q * dfP;
r.eps    = gg;
r.p      = an_dist('F', r.F, r.df1 * gg, r.df2 * gg);
r.eta2p  = ss / (ss + trace(E));
end

function S = sse(Z, X)
e = Z - X * (pinv(X) * Z);
S = e' * e;
end
