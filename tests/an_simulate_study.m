function truth = an_simulate_study(folder, sizes, effect, seed)
% AN_SIMULATE_STUDY  Test input in the format of dp_export. Software test only:
% groups A, B, C are fictional and the effect is arbitrary.
%   effect  microvolts added to the P200 for disgust, left frontal, group B
randn('state', seed); rand('twister', seed); %#ok<RAND>
labels = {'F5','F3','FC5','FC3','F6','F4','FC6','FC4','P7','P5','PO7','P8','P6','PO8'};
times  = (-26:101) * 1000 / 128;
names  = {'A', 'B', 'C'};
if ~exist(folder, 'dir'), mkdir(folder); end
f = fopen(fullfile(folder, 'participants.tsv'), 'w');
fprintf(f, 'participant_id\tgroup\tinclude\texclusion_reason\tbdi\n');
bump = @(c, w) exp(-(times - c).^2 / (2 * w^2));
for g = 1:3
    for i = 1:sizes(g)
        id = sprintf('T%d%02d', g, i);
        fprintf(f, '%s\t%s\t1\t\t%d\n', id, names{g}, round(10 + 5 * rand));
        n = 120;
        T.trial        = (1:n)';
        T.condition    = [repmat({'anger'}, 48, 1); repmat({'disgust'}, 48, 1); repmat({'neutral'}, 24, 1)];
        T.emotion_side = [repmat({'left'; 'right'}, 48, 1); repmat({'none'}, 24, 1)];
        T.duration     = 500 * ones(n, 1);
        T.probe_ms     = 800 * ones(n, 1);
        T.epoch        = nan(n, 1);
        keep = rand(n, 1) > 0.05;
        T.epoch(keep)  = 1:sum(keep);
        X = filter(ones(1, 6) / sqrt(6), 1, randn(numel(labels), numel(times), n), [], 2) * 4;
        X = X + repmat(randn(numel(labels), 1) * bump(300, 80), [1 1 n]);
        for k = 1:96
            contra = 12:2:14;  if strcmp(T.emotion_side{k}, 'right'), contra = [9 11]; end
            X(contra, :, k) = X(contra, :, k) - 1.5 * repmat(bump(250, 30), numel(contra), 1);
            if k > 48 && g == 2
                X(1:4, :, k) = X(1:4, :, k) + effect * repmat(bump(200, 40), 4, 1);
            end
        end
        X = X - repmat(mean(X(:, times < 0, :), 2), [1 numel(times) 1]);
        X = single(X(:, :, keep)); %#ok<NASGU>
        save(fullfile(folder, sprintf('sub-%s_task-face_epo.mat', id)), 'X', 'times', 'labels', 'T', '-v7');
    end
end
fclose(f);
truth = {'P200', 'left frontocentral', 'disgust'};
end
