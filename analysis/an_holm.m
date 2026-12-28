function q = an_holm(p)
% AN_HOLM  Holm step-down adjusted p-values.
[s, order] = sort(p(:));
m = numel(s);
q = zeros(m, 1);
q(order) = min(1, cummax(s .* (m:-1:1)'));
q = reshape(q, size(p));
end
