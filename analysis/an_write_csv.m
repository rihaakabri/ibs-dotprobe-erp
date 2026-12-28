function an_write_csv(file, S)
% AN_WRITE_CSV  Struct array to CSV, one row per element.
f = fopen(file, 'w');
names = fieldnames(S);
fprintf(f, '%s\n', strjoin(names', ','));
for i = 1:numel(S)
    row = cell(1, numel(names));
    for j = 1:numel(names)
        v = S(i).(names{j});
        if ischar(v), row{j} = v; elseif isnan(v), row{j} = ''; else, row{j} = sprintf('%.6g', v); end
    end
    fprintf(f, '%s\n', strjoin(row, ','));
end
fclose(f);
end
