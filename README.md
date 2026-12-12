# Guftagu — Speech / Music / Noise Audio Classification

Signals and Systems Lab project (NUST CEME, Fall 2026). Classifies 3-second audio clips as **speech**, **music** or **noise** using DSP features (band-pass filtering, pitch detection, MFCCs) and a neural network, and evaluates robustness under AWGN, Rayleigh and Nakagami-m fading channels. Implemented in MATLAB.

Problem statement: [`docs/SnS_Project.pdf`](docs/SnS_Project.pdf)

## Requirements

- MATLAB R2019b or newer
- Signal Processing Toolbox
- Deep Learning Toolbox (Neural Network Toolbox in older releases)
- Audio Toolbox (optional: pitch reference and `shiftPitch`; fallbacks exist)
- ~15 GB free disk

## How to run

```
git clone https://github.com/<owner>/guftagu.git
```

Open MATLAB, set the current folder to the repo root, then:

```matlab
addpath(genpath(pwd))
```

### 1. Prepare the data folders

Audio is **not** stored in git. Place the data locally using these folders:

- LibriSpeech `dev-clean` and `test-clean` under `data/raw/librispeech/LibriSpeech/`
- MUSAN music under `data/raw/musan/music/`
- UrbanSound8K under `data/raw/UrbanSound8K/`
- GTZAN speech and music under `data/raw/gtzan_music_speech/`

MUSAN speech is not used: the local official archive was damaged. MUSAN noise is also excluded. GTZAN is external testing only.

### 2. Build the processed dataset

```matlab
prepare_data
```

Creates `data/processed/<label>/*.wav` and `data/processed/metadata.csv`. Seeded (`rng(42)`), so teammates get the same clips and splits.

### 3. Run everything

```matlab
run_all
```

## Data

| Dataset | Used for | Split control |
|---|---|---|
| LibriSpeech | speech (`dev-clean` and `test-clean`) | grouped by speaker ID across train/validation/test |
| MUSAN | music only (368 locally available WAV files) | grouped by source recording |
| UrbanSound8K | noise, all folds except `street_music` and `children_playing` | grouped by `fsID` |
| GTZAN Music/Speech | external test only; no noise class | never used in training or validation |

Preprocessing resamples to 16 kHz mono, trims silence, cuts 3 s clips (at most 10 per source file), drops near-silent clips and peak-normalises to 0.95. The split is 70/15/15 and grouped by source. Speech and music are capped near the eligible noise count, subject to available recordings. GTZAN stays in a separate `external` split.

## Project structure

```
guftagu/
├── scripts/
├── src/
├── notebooks/
├── results/
├── docs/
└── data/                # local only, git-ignored
```

## Workflow

- `git pull` before you start.
- Commit only code, config and docs. Never commit `data/`.
- Change parameters in `config.m`, not inside functions.
- Run the complete pipeline with `run_all` after the local data folders are ready.

## Results

The test split was not used for model selection or tuning. The requested end-to-end run repeated the fixed-seed final scoring and reproduced the standalone results below.

### Test split

| Model | Accuracy | Macro-F1 |
|---|---:|---:|
| Nearest centroid | 0.888 | 0.878 |
| Clean-trained MLP | 0.938 | 0.932 |
| Augmented-trained MLP | 0.945 | 0.939 |

The augmented MLP had the highest test accuracy and macro-F1. Training used inverse-frequency sample weights because the available music class was smaller.

### GTZAN external test

GTZAN contains speech and music only, so these scores are two-class external accuracies. It was not used for training or validation.

| Model | Speech | Music | Overall |
|---|---:|---:|---:|
| Nearest centroid | 0.689 | 0.818 | 0.753 |
| Clean-trained MLP | 0.623 | 0.957 | 0.790 |
| Augmented-trained MLP | 0.719 | 0.957 | 0.838 |

GTZAN speech is less accurate than GTZAN music. This reflects a domain shift between clean LibriSpeech audiobook reading and GTZAN radio speech.

### Channel robustness

The 25-point grid tests AWGN, Rayleigh and Nakagami fading at 20, 10, 5, 0 and -5 dB. Accuracy decreases as SNR falls and is near chance at 0 dB and below. At 20 dB, clean-trained/augmented accuracy ranges from 0.690/0.901 (Nakagami m=0.5) to 0.835/0.947 (AWGN). Full values are in `results/robustness.csv`.

![Test accuracy versus SNR](results/accuracy_vs_snr.png)

The Rayleigh and Nakagami m=1 rows are identical because the implementation deliberately reuses the same random draws for this equivalence check; this is a consistency check, not an independent experiment.

### Limitations

- Speech comes from LibriSpeech clean read audiobooks because the downloaded MUSAN archive was damaged. The speech class does not represent conversational speech.
- Music uses the 368 MUSAN music files that were extractable from the damaged archive; it is the smallest training class, despite the configured cap.
- GTZAN provides no noise class, and its radio speech differs from LibriSpeech read speech.
- Accuracy is near chance at 0 dB and below for the tested channels.
- Noise has a mean voiced fraction of 0.58 at the selected pitch threshold, so pitch alone is weak for separating noise from speech.
- Channels are simulated block-fading models, not recordings over a physical link.

Filter response, feature distributions, confusion matrices, feature importance, pitch tracks, and robustness curves are saved in `results/`.
