# ERP pipeline for an emotional dot-probe task (MATLAB)

Preprocessing and analysis of 64-channel EEG from a dot-probe study of attention to bodily symptoms and facial
threat in irritable bowel syndrome (IBS), high anxiety (HA) and healthy controls (HC). Everything is MATLAB: EEGLAB for
the signal, and plain MATLAB for measurement, statistics and figures. The analysis needs no Statistics Toolbox.

> **Code only.** The ERP results of the study are not published yet. This repository contains no participant data,
> amplitudes, figures or findings.

```mermaid
flowchart LR
  A[Raw EEG] --> B[Find trials<br/>from triggers]
  L[Task log] --> B
  B --> C[Filter<br/>bad channels<br/>ICA]
  C --> D[Remove artefacts<br/>interpolate<br/>average reference]
  D --> E[Epoch<br/>baseline<br/>reject]
  E --> F[ERP components<br/>and N2pc]
  F --> G[Group statistics]
```

## The experiment

Each trial has a fixation cross (500 ms), two pictures side by side (50 or 500 ms), a short blank screen, and then a dot
where one of the pictures was (up to 1 s). The participant reports the side of the dot. Each task has 240 trials: 96 per
emotional category and 48 neutral pairs, split equally between durations.

| Task | Emotional pictures | Paired with |
| --- | --- | --- |
| Body | bloating, pain | neutral body |
| Face | anger, disgust | neutral face |

EEG: 64 channels, 512 Hz. Epochs: −200 to 800 ms from picture onset.

## The code

| Step | What happens | File |
| --- | --- | --- |
| **Preprocessing** | Runs one participant from raw file to epochs | `run_subject.m`, `finish_subject.m` |
| Events | Trigger trace to one row per trial, with the reason for every exclusion | `preprocessing/dp_parse_triggers.m` |
| Behaviour | Task log merged in and compared with the EEG trial by trial | `preprocessing/dp_attach_log.m` |
| Clean | 0.1–30 Hz FIR, bad channels, ICA trained on a 1 Hz copy | `preprocessing/dp_fit_ica.m` |
| Rebuild | Component removal, spherical interpolation, average reference | `preprocessing/dp_apply_ica.m` |
| Epoch | Full pre-stimulus baseline, 100 µV peak-to-peak screen | `preprocessing/dp_epoch.m` |
| **Analysis** | Runs the group analysis, writes tables and figures | `run_analysis.m` |
| Measure | P100, N170, P200, P300, LPP, their measurement error, and N2pc | `analysis/an_measure.m` |
| Test | Group × Stimulus × Hemisphere mixed ANOVA for unequal groups | `analysis/an_mixed_anova.m` |
| Correct | Holm correction, Welch follow-ups, cluster permutation test | `analysis/an_holm.m`, `an_welch.m`, `an_cluster.m` |

The reasoning behind the main choices is in [docs/decisions.md](docs/decisions.md). Settings are in
`preprocessing/dp_config.m` and `analysis/an_config.m`.

## Use it

```matlab
eeglab nogui                      % with firfilt, clean_rawdata and ICLabel
addpath(pwd, 'preprocessing', 'analysis')

% 1. One participant at a time
p = struct('raw','private/0101_body.mat', 'montage','private/cap64.ced', ...
           'log','private/bodyRawData.mat', 'pictures','private/BODYpictureIndex.mat', ...
           'subject','0101', 'task','body', 'components','review', 'out','private/epochs');
EEG = run_subject(p);             % stops after ICA
pop_selectcomps(EEG, 1:size(EEG.icaweights, 1))
p.components = [1 4];             % the components you decided to remove
finish_subject(EEG, p);           % writes the epochs

% 2. The whole group
q = struct('epochs','private/epochs', 'participants','private/participants.tsv', ...
           'task','body', 'duration',500, 'out','private/results');
results = run_analysis(q);
```

Set `p.components = 'iclabel'` to use automatic component labels instead, and `q.covariates = {'bdi'}` for the depression
sensitivity analysis. The participant list follows [this template](config/participants_template.tsv).

## Tests

```matlab
addpath tests
run_core_tests         % triggers, task log, epochs
run_analysis_tests     % statistics and input checks
run_eeglab_test        % full preprocessing, needs EEGLAB (set the DP_EEGLAB environment variable)
```

The tests use artificial signals with a known answer, generated on the spot. They check the software and say nothing
about the study.

- The mixed ANOVA, with unequal groups and with a covariate, matches values computed independently in Python.
- With no true effect, the false-positive rate stays near 5%.
- The preprocessing test plants blinks, two dead channels and a known response, and requires all three to be handled.
- Shifted logs, lost triggers, unexpected timing, duplicated recordings and missing baselines are refused.

## Limits

- Developed and tested with GNU Octave 8.4 and EEGLAB 2024.0.
- ICLabel is supported but not covered by the tests.

## Related publications

- Akbari R, Dehghani-Arani F, Honar M, Shahmansouri N, Rezayat E (2026). Attention bias patterns toward bodily
  signals in patients with irritable bowel syndrome, individuals with high anxiety, and a healthy control group.
  *Journal of Applied Psychological Research*, 17(2), 111–130.
- Akbari R, Salimi Y, Dehghani-Aarani F, Rezayat E (2025). Attention in irritable bowel syndrome: a systematic
  review of affected domains and brain-gut axis interactions. *Journal of Psychosomatic Research*, 191, 112067.

## License

MIT. EEGLAB and its plugins have their own licenses.
