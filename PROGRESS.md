# Progress

Deadline: 15 Dec 2026. Last updated: 12 Dec 2026

## Checklist

- [x] D1.1 run `ver`, confirm toolboxes, add repo to path
- [x] D1.2 inspect updated `data/raw`, fix `prepare_data`, apply dataset decisions
- [x] D1.3 run `prepare_data`, verify counts, groups, clip length, peak and metadata
- [x] D1.4 re-extract features from LibriSpeech-backed data, verify plots and feature values
- [x] D1.5 verify channels and compare synthetic and speech pitch methods
- [x] D2.6 run baseline, both networks, importance, class weights if needed and GTZAN evaluation
- [x] D3.7 evaluate all 25 channel points and save curves
- [x] D3.8 run demo and full pipeline
- [x] D4.9 complete README results, project report, viva notes and source zip without data

## Run log

| Date | Script / check | Result | Key numbers |
|---|---|---|---|
| 11 Dec | MATLAB `ver` and path | Passed in MATLAB R2024b; Signal Processing, Deep Learning and Audio Toolboxes present. Statistics Toolbox is installed but prohibited by project rules | `addpath(genpath(pwd))` completed |
| 11 Dec | `prepare_data` smoke run | Listing functions ran and preflight stopped before writing data because MUSAN speech is missing; `data/processed` was not created | MUSAN speech 0 WAV, music 0 WAV, noise 774 WAV; UrbanSound8K 8732 metadata rows and all 8732 audio files found; GTZAN `music_wav` 64 WAV and `speech_wav` 64 WAV |
| 11 Dec | UrbanSound8K preprocessing smoke test | Passed for 20 source files | 19 clips; every clip 48000 samples and peak 0.95 |
| 11 Dec | Updated dataset direction | Config and preparation code updated; waiting for official MUSAN speech/music files before rerunning preparation | MUSAN noise ignored; UrbanSound8K excludes `street_music` and `children_playing`; speech/music cap is min(noise clips, 6000) |
| 11 Dec | `verify_channels` and synthetic `compare_pitch` | Passed; channel plot saved without axes toolbar; real-clip pitch sections skipped because prepared data is unavailable | Nakagami E[h^2] 0.999, 0.999, 1.001 for m=0.5, 1, 2; measured SNR 20.01, 5.01, -4.99 dB; max 20 dB synthetic pitch error 0.6% |
| 11 Dec | MATLAB diagnostics and weighted training call | No `checkcode` diagnostics across 27 MATLAB files; weighted `train(net,x,t,[],[],ew)` smoke call passed on synthetic data | 2 epochs, 3 classes, unequal class counts |
| 11 Dec | Synthetic feature and filter check | Passed; real per-class distributions wait for the prepared dataset | 35 finite features; one-pass edges -2.99/-3.01 dB; filtfilt edges -5.99/-6.02 dB |
| 11 Dec | Updated `prepare_data` preflight | Parsed and ran in MATLAB; stopped before writing data because official MUSAN speech is not present yet | `data/processed` remains absent |
| 11 Dec | Robustness grid interpretation | Azeem confirmed 25 points with Nakagami m=1 checked separately against Rayleigh; code now reuses the same random draws for that equivalence check | 5 channel settings x 5 SNRs |
| 11 Dec | Robustness code diagnostic | No `checkcode` messages; matched-seed Rayleigh and Nakagami m=1 channel outputs were identical | Synthetic 3 s signal at 10 dB |
| 12 Dec | MUSAN archive inspection | Archive is malformed/incomplete; preserve the extracted music folder and continue provisionally | 11,086,114,085 bytes; gzip integrity failed; SHA-256 mismatch; readable tar index has 381 entries, all under music; 368 extracted WAVs across four subfolders |
| 12 Dec | Available-data `prepare_data` | Passed provisionally using MUSAN music, filtered UrbanSound8K noise and GTZAN external-only | 10,723 total rows; train/val/test music 2561/544/547, noise 4145/890/884; GTZAN external 576 per class; speech train/val/test 0 |
| 12 Dec | Full prepared-data integrity check | Passed across all rows | 0 bad lengths, mono violations, peak errors, non-finite samples or leaking groups; 48000 samples and peak 0.95 |
| 12 Dec | `extract_all_features` | Passed on available train, validation, test and external splits; augmented training features also saved | Train 6706 x 35, validation 1434 x 35, test 1431 x 35, external 1152 x 35; all clean features finite |
| 12 Dec | `analyze_features` | Passed; saved filter response and available-class distributions | Filtfilt edges -5.99/-6.02 dB; plots contain music/noise only because speech is absent |
| 12 Dec | `compare_pitch` | Synthetic pitch checks passed; real-speech section skipped as designed | 100/200 Hz error 0%; at 300 Hz and 0 dB, cepstrum error 26.4%; autocorrelation error 0.6% |
| 12 Dec | MATLAB diagnostics and `train_model` preflight | 0 `checkcode` diagnostics in the four updated feature/model scripts; training correctly stopped before fitting because speech is missing | `train_model:MissingTrainingClass` for speech; no provisional two-class model was saved |
| 12 Dec | LibriSpeech folder inspection and FLAC smoke test | Passed; 40 speaker folders found in each requested split and `audioread` plus preprocessing succeeded | dev-clean 2703 FLAC; test-clean 2620 FLAC; smoke clip 48000 samples at peak 0.95 |
| 12 Dec | LibriSpeech preparation update | Added `list_librispeech`, speaker-level group IDs, round-robin utterance selection by speaker, configured split names; removed silent read-error handling so bad files fail visibly | Full preparation rerun in progress |
| 12 Dec | Full `prepare_data` with LibriSpeech | Passed; LibriSpeech dev-clean/test-clean supply speech, MUSAN music and filtered UrbanSound8K supply remaining training classes; GTZAN external-only | 16,642 clips; speech 4180/866/873, music 2559/547/546, noise 4152/886/881 (train/val/test); external GTZAN speech/music 576 each |
| 12 Dec | Full prepared-data integrity and leakage check | Passed across every clip and source group | 0 bad lengths, mono violations, peak errors, non-finite samples or leaking groups; 48,000 samples, 0.95 peak; 1315 groups; LibriSpeech speakers train/val/test 56/12/12 |
| 12 Dec | `extract_all_features` with LibriSpeech | Passed for clean and augmented training plus validation, test and external splits | Train 10891 x 35, validation 2299 x 35, test 2300 x 35, external 1152 x 35; augmented train 10891 x 35 |
| 12 Dec | `analyze_features` with LibriSpeech | Passed; regenerated filter response and speech/music/noise distributions; plots inspected | 35 features; filtfilt edges remain -6 dB at 80 and 7000 Hz |
| 12 Dec | `verify_channels` with refreshed pipeline | Passed | Nakagami E[h^2]=0.999/0.999/1.001 for m=.5/1/2; achieved SNR 20.01/5.01/-4.99 dB for 20/5/-5 dB |
| 12 Dec | `compare_pitch` with LibriSpeech | Synthetic checks passed; real-speech comparison and threshold sweep completed | 30 speech clips; mean voiced fraction .68 autocorrelation/.49 cepstrum; median difference 2.9 Hz; threshold sweep speech/music/noise included; 300 Hz 0 dB cepstrum error 26.4% |
| 12 Dec | `train_model` | Passed; nearest-centroid baseline, clean and augmented MLP trained; final test metrics reported without tuning; GTZAN evaluated external-only | Test accuracy/macro-F1 .888/.878, .938/.932, .945/.939; GTZAN overall accuracy .753/.790/.838; class weights .869/1.419/.874 |
| 12 Dec | `evaluate_gtzan_classes` | Initial CSV table assembly had inconsistent row shapes; replaced it with plain row-by-row table construction, then passed using external GTZAN features only | Speech/music accuracy: nearest centroid .689/.818, clean MLP .623/.957, augmented MLP .719/.957; project test split not accessed |
| 12 Dec | `evaluate_robustness` | Passed all 25 channel/SNR points and both pitch grids; Rayleigh and Nakagami m=1 matched across every SNR; outputs saved | 25 rows; AWGN accuracy clean/augmented: 20 dB .835/.947, 0 dB .398/.413, -5 dB .384/.383; robustness.csv and accuracy/pitch plots saved |
| 12 Dec | `run_demo` | Passed on a seeded LibriSpeech validation speech clip | Clean predicted speech at 100%; Rayleigh 5 dB predicted noise at 90% |
| 12 Dec | `run_all` preparation stage | Passed through the top-level runner; rebuilt the verified dataset from all configured sources | 16,642 clips; speech/noise 5,919 each, music 3,652, GTZAN external 576 per class |
| 12 Dec | `run_all` feature and analysis stages | Passed; regenerated all feature matrices and feature/filter plots | Train 10891 x 35, validation 2299 x 35, test 2300 x 35, external 1152 x 35; augmented train 10891 x 35 |
| 12 Dec | `run_all` channel and pitch stages | Passed; repeated validation on the rebuilt inputs | SNR 20.01/5.01/-4.99 dB at 20/5/-5 dB; speech pitch median method difference 2.9 Hz |
| 12 Dec | `run_all` model and GTZAN stages | Passed; fixed-seed retraining reproduced metrics; class-wise external result reproduced without using GTZAN for training | Test accuracy/macro-F1 .888/.878, .938/.932, .945/.939; GTZAN speech/music clean .623/.957 and augmented .719/.957 |
| 12 Dec | `run_all` robustness and demo stages | Passed; 25-point grid, matched Rayleigh/Nakagami m=1 and seeded validation demo all completed; runner exited 0 | Same robustness curves as standalone run; clean demo speech 100%, Rayleigh 5 dB noise 90% |
| 12 Dec | README data and results update | Replaced outdated MUSAN subset/download/cap description and added saved test, GTZAN, and robustness results with limitations | Test best accuracy/macro-F1 .945/.939; GTZAN speech/music for augmented MLP .719/.957; 25-point results referenced |
| 12 Dec | Project report | Wrote a printable report with dataset and leakage controls, formulas, figures, final metrics, channel analysis, limitations and dataset references | Markdown used because bundled LibreOffice was unavailable for required DOCX rendering; all figures link to saved results |
| 12 Dec | Viva notes | Added a compact explanation and examiner Q&A for setup and each pipeline stage, including order, filtfilt, frequency response, convolution and FFT | Final metrics and limitations included |
| 12 Dec | MATLAB comment audit | Converted explanatory comments to the requested lowercase `%comment` style and removed the commented-out sound call; no functional code refactored | Reviewed comment lines in config, scripts and src; MATLAB checkcode had already reported zero diagnostics before comment-only edits |
| 12 Dec | Project approach source and PDF | Updated only obsolete speech source, dataset outcome/cap, matched-draw Nakagami m=1 wording, and end-to-end validation status; regenerated and visually inspected all 17 pages | PDF 17 pages; changed data and validation pages inspected, overall page contact sheet checked |
| 12 Dec | Source archive | Created from the final source tree; verified it excludes data, audio, .mat, and .git | 56 files, 945,122 bytes |

## Decision log

| Date | Decision | Reason |
|---|---|---|
| 11 Dec | Replace Python with MATLAB | Course language and viva |
| 11 Dec | Earlier all-class UrbanSound8K decision superseded | Updated data direction excludes mixed `street_music` and `children_playing` classes |
| 11 Dec | Use official MUSAN speech/music only and UrbanSound8K noise only | Hugging Face MUSAN subset contains noise only; GTZAN remains external-only |
| 11 Dec | Exclude `street_music` and `children_playing`; keep source class in metadata | Avoid mixed-class contamination while retaining UrbanSound8K provenance |
| 11 Dec | Leave UrbanSound8K uncapped; cap each MUSAN class at min(noise clips, 6000) and sample evenly across its subfolders | Balance classes near the available noise count without dropping UrbanSound8K recordings |
| 11 Dec | Report macro-F1; use inverse-frequency error weights only if the prepared classes remain uneven | Keep per-class performance visible and apply weighting only when needed |
| 11 Dec | Group UrbanSound8K splits by `fsID`; group MUSAN clips by source file | Prevent source recording leakage across splits |
| 11 Dec | Evaluate GTZAN only as external data | Keep external recordings out of training and validation |
| 12 Dec | Continue with available music and noise while speech is missing | Progress on preparation and features without using GTZAN or MUSAN noise for training; mark all results provisional |
| 12 Dec | Keep the final classifier three-class and stop at its missing-class guard | A two-class interim result would not satisfy the project target; do not report it as the intended classifier |
| 12 Dec | Use LibriSpeech dev-clean and test-clean for speech, grouping by speaker ID | MUSAN archive is damaged; LibriSpeech supplies clean read speech. GTZAN speech remains external-only and will measure read-speech domain shift |
| 12 Dec | Run class-wise GTZAN metrics alongside aggregate external accuracy | The overall GTZAN score hides the read-speech domain shift; report speech and music separately |
| 12 Dec | Use Markdown as the report deliverable after DOCX rendering was unavailable | The required DOCX render workflow could not locate the bundled LibreOffice renderer; Markdown supports the requested figures and equations and remains printable |

## Open issues

- MATLAB R2024b is installed at `E:\MATLAB\R2024b\bin\matlab.exe`; toolbox check passed. One harmless startup warning reports a missing `E:\MATLAB\MATLAB-Schemer` folder.
- `data/raw/musan.tar.gz` still fails gzip integrity and has SHA-256 `B8A0AB26CC85428A02B20A90C4731EE891E752539A77BEBCBC52DE0AA85E9A0A`, which differs from the published archive checksum. Its extracted music is used; speech comes from LibriSpeech.
- LibriSpeech is clean read speech, while GTZAN speech is held out for external testing; interpret that score as a domain-shift result.
- `run_all` repeats the full fixed-seed workflow after the individual requested stages; its test metrics matched exactly and were not used for tuning.
- `train_model` applies inverse-frequency sample weights only when class counts differ. Robustness uses 25 points and checks Rayleigh against Nakagami m=1 with matched draws.
- Source archive excludes data, audio, `.mat`, and `.git`; phase changes are ready for commit and push.
