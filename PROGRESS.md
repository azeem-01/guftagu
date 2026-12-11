# Progress

Deadline: 15 Dec 2026. Last updated: 11 Dec 2026

## Checklist

- [x] D1.1 run `ver`, confirm toolboxes, add repo to path
- [x] D1.2 inspect `data/raw`, fix `prepare_data`, apply dataset decisions
- [ ] D1.3 run `prepare_data`, verify counts, groups, clip length, peak and metadata
- [ ] D1.4 extract features, verify plots and feature values
- [ ] D1.5 verify channels and compare pitch methods
- [ ] D2.6 run baseline, both networks, importance, source-class ablation and GTZAN evaluation
- [ ] D3.7 evaluate all 25 channel points and save curves
- [ ] D3.8 run demo and full pipeline
- [ ] D4.9 write README results, viva notes and source zip without data

## Run log

| Date | Script / check | Result | Key numbers |
|---|---|---|---|
| 11 Dec | MATLAB `ver` and path | Passed in MATLAB R2024b; Signal Processing, Deep Learning and Audio Toolboxes present. Statistics Toolbox is installed but prohibited by project rules | `addpath(genpath(pwd))` completed |
| 11 Dec | `prepare_data` smoke run | Listing functions ran and preflight stopped before writing data because MUSAN speech is missing; `data/processed` was not created | MUSAN speech 0 WAV, music 0 WAV, noise 774 WAV; UrbanSound8K 8732 metadata rows and all 8732 audio files found; GTZAN `music_wav` 64 WAV and `speech_wav` 64 WAV |
| 11 Dec | UrbanSound8K preprocessing smoke test | Passed for 20 source files | 19 clips; every clip 48000 samples and peak 0.95 |

## Decision log

| Date | Decision | Reason |
|---|---|---|
| 11 Dec | Replace Python with MATLAB | Course language and viva |
| 11 Dec | Use every UrbanSound8K class, all folds, and no exclusions | Azeem's decision; `street_music` and `children_playing` remain noise-label limitations |
| 11 Dec | Keep UrbanSound8K source class in `metadata.csv` | Supports the required evaluation with and without the two mixed classes |
| 11 Dec | Remove per-class clip cap (`Inf`) and keep 10 clips per source file | Use all available data while bounding clips from longer recordings |
| 11 Dec | Weight training errors inversely by class frequency and report macro-F1 | Handle imbalance without hiding weaker class performance |
| 11 Dec | Group UrbanSound8K splits by `fsID`; group MUSAN clips by source file | Prevent source recording leakage across splits |
| 11 Dec | Evaluate GTZAN only as external data | Keep external recordings out of training and validation |

## Open issues

- MATLAB R2024b is installed at `E:\MATLAB\R2024b\bin\matlab.exe`; toolbox check passed. One harmless startup warning reports a missing `E:\MATLAB\MATLAB-Schemer` folder.
- The installed MUSAN tree has no speech or music WAV files. Its current 774 WAV files are all under `noise/`; external GTZAN cannot replace training data. Obtain the missing MUSAN speech and music files before preparing a usable three-class training set.
- `prepare_data` and config changes were exercised in MATLAB; the preflight correctly stopped at missing speech data. Full class counts by split, clip lengths, peak levels and metadata output remain unverified.
- Check first run for toolbox/version errors in table/string code, plotting and network training.
