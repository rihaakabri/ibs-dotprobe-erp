# Processing decisions

**ICA on a 1 Hz copy, ERPs from 0.1 Hz data.** Slow drift makes ICA unstable, but a 1 Hz high-pass distorts slow
components such as P300 and LPP. The decomposition is trained on a 1 Hz copy and its weights are applied to the
0.1 Hz data.

**Frontal channels are never dropped automatically.** Blinks alone can make frontopolar sites fail a neighbour
correlation test, but ICA needs those sites to isolate blinks. The detector lists them for review. They are removed only
if a person marks them bad.

**Interpolate, then average reference.** If bad channels are rebuilt after referencing, each participant's reference
is an average over a different set of electrodes. Rebuilding first makes it the same set for everyone.

**No notch filter.** The 30 Hz low-pass already puts 50 Hz in the stop band. A notch would add filter ringing for no
gain.

**The whole pre-stimulus period is the baseline.** Any noise in the baseline is subtracted from every later sample.
Averaging 102 samples keeps that small. `dp_epoch` refuses a baseline shorter than 100 ms, which also catches
milliseconds entered as seconds (`pop_epoch` uses seconds, `pop_rmbase` uses milliseconds). `an_load_study`
checks again that the pre-stimulus mean is zero.

**One model per component, with the neutral condition in it.** Testing pain and bloating separately cannot show that
they differ. The Group × Stimulus and Group × Stimulus × Hemisphere interactions can. Follow-ups use condition minus
neutral, so a general difference in visual response between groups does not count as a symptom-specific effect.

**Correction across the whole plan.** Seven component-by-region models give 14 interaction tests, corrected together
with Holm's method. The 84 follow-up contrasts form a second family. Raw and adjusted p-values are both saved.

**Unequal groups are analysed as they are.** The ANOVA uses type III sums of squares, and follow-ups use Welch's test.
No participant is duplicated, trimmed or resampled to balance the design. The loader stops if two participants hold
identical data.

**Group membership has one source.** Only `participants.tsv` defines group and eligibility, by participant id, with a
written reason for every exclusion. Recordings and file names never carry the group.

**N2pc needs the task log.** The triggers do not say which side the emotional picture was on. The log does, so the two
are merged in order and the condition of every trial is compared. One mismatch stops the run. Left- and right-side
trials are averaged separately before combining, so hemispheric asymmetry cannot pass for a lateralised response.

**The dot's timing is measured, not assumed.** Any component that lasts past the onset of the dot also contains the
response to the dot. The parser therefore reads the picture-to-dot interval from the triggers of each recording, and the
analysis stops if participants differ. With a 300 ms blank the dot comes 800 ms after 500 ms pictures, so every window
ends before it. After 50 ms pictures it comes at 350 ms and overlaps P300 and LPP. The output flags such windows as
`probe_overlap`. In the 500 ms trials the LPP window still covers the moment the pictures disappear, which can evoke a
small response of its own.

**Clusters are a check, not a localiser.** The permutation test shows whether groups differ somewhere in the epoch
without choosing a window. It does not establish when the difference starts or ends.

## References

- Groppe DM, Urbach TP, Kutas M (2011). Mass univariate analysis of event-related brain potentials/fields I.
  *Psychophysiology*, 48, 1711–1725.
- Kappenman ES, Farrens JL, Luck SJ, Proudfit GH (2014). Behavioral and ERP measures of attentional bias to threat in
  the dot-probe task. *Frontiers in Psychology*, 5, 1368.
- Luck SJ, Gaspelin N (2017). How to get statistically significant effects in any ERP experiment (and why you
  shouldn't). *Psychophysiology*, 54, 146–157.
- Luck SJ, Stewart AX, Simmons AM, Rhemtulla M (2021). Standardized measurement error: a universal metric of data
  quality for averaged event-related potentials. *Psychophysiology*, 58, e13793.
- Sassenhagen J, Draschkow D (2019). Cluster-based permutation tests of MEG/EEG data do not establish significance of
  effect latency or location. *Psychophysiology*, 56, e13335.
