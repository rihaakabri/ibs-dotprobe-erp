function r = an_welch(x, y)
% AN_WELCH  Welch t-test with 95% CI of the difference and Hedges' g.
n = [numel(x) numel(y)];
v = [var(x) var(y)];
se = sqrt(sum(v ./ n));
r.n1 = n(1);  r.n2 = n(2);
r.diff = mean(x) - mean(y);
r.df   = se^4 / sum((v ./ n).^2 ./ (n - 1));
r.t    = r.diff / se;
r.p    = an_dist('t', r.t, r.df);
half   = an_dist('tcrit', 0.05, r.df) * se;
r.ci_low  = r.diff - half;
r.ci_high = r.diff + half;
pooled = sqrt(sum((n - 1) .* v) / (sum(n) - 2));
r.hedges_g = r.diff / pooled * (1 - 3 / (4 * sum(n) - 9));
end
