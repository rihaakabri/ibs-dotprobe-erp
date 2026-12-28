function a = an_config(task)
% AN_CONFIG  Component windows, electrodes and test settings.
a.groups = {'IBS', 'HA', 'HC'};
switch lower(task)
    case 'body', a.conditions = {'bloating', 'pain'};
    case 'face', a.conditions = {'anger', 'disgust'};
    otherwise,   error('an:task', 'Unknown task "%s". Use body or face.', task);
end
a.reference = 'neutral';

% Regions: left electrodes, right electrodes
a.region.frontocentral    = {{'F5','F3','FC5','FC3'}, {'F6','F4','FC6','FC4'}};
a.region.parietooccipital = {{'P7','P5','PO7'},       {'P8','P6','PO8'}};

% Mean-amplitude windows (ms) and where each component is measured
a.component = { ...
    'P100', [ 80 130], 'parietooccipital'; ...
    'N170', [130 200], 'parietooccipital'; ...
    'P200', [150 250], 'frontocentral'; ...
    'P300', [350 500], 'frontocentral'; ...
    'P300', [350 500], 'parietooccipital'; ...
    'LPP',  [500 800], 'frontocentral'; ...
    'LPP',  [500 800], 'parietooccipital'};

a.n2pc.window = [200 300];
a.n2pc.sites  = {{'P7','PO7'}, {'P8','PO8'}};   % left, right

% Windows ending later than dot onset + this latency also hold the response
% to the dot. The dot onset is read from the recordings.
a.probe_latency = 80;

a.min_trials   = 15;     % per participant and condition
a.alpha        = 0.05;
a.permutations = 2000;
a.seed         = 2024;
end
