function out = an_dist(what, x, df1, df2)
% AN_DIST  Tail areas and critical values without the Statistics Toolbox.
%   an_dist('F', F, df1, df2)     upper-tail p
%   an_dist('t', t, df)           two-sided p
%   an_dist('Fcrit', p, df1, df2) F with upper-tail area p
%   an_dist('tcrit', p, df)       t with two-sided area p
switch what
    case 'F',     out = betainc(df2 ./ (df2 + df1 .* max(x, 0)), df2 / 2, df1 / 2);
    case 't',     out = betainc(df1 ./ (df1 + x.^2), df1 / 2, 0.5);
    case 'Fcrit', b = betaincinv(x, df2 / 2, df1 / 2);  out = df2 * (1 - b) / (b * df1);
    case 'tcrit', b = betaincinv(x, df1 / 2, 0.5);      out = sqrt(df1 * (1 - b) / b);
end
end
