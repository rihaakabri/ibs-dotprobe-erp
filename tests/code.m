function id = code(f)
% CODE  Identifier of the error raised by f, or '' if it runs.
id = '';
try
    f();
catch err
    id = err.identifier;
end
end
