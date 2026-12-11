# Guftagu — Speech / Music / Noise Audio Classification

Signals and Systems Lab project (NUST CEME, Fall 2026). Classifies 3-second audio clips as **speech**, **music** or **noise** using DSP features (band-pass filtering, pitch detection, MFCCs) and a neural network, and evaluates robustness under AWGN, Rayleigh and Nakagami-m fading channels. Implemented in MATLAB.

Problem statement: [`docs/SnS_Project.pdf`](docs/SnS_Project.pdf)

## Requirements

- MATLAB R2019b or newer
- Signal Processing Toolbox
- Deep Learning Toolbox (Neural Network Toolbox in older releases)
- Audio Toolbox (optional: pitch reference and `shiftPitch`; fallbacks exist)
- ~15 GB free disk

## Getting started (each teammate)

```
git clone https://github.com/<owner>/guftagu.git
```

Open MATLAB, set the current folder to the repo root, then:

```matlab
addpath(genpath(pwd))
```

### 1. Download the data

Audio is **not** stored in git. Everyone rebuilds the same dataset locally:

```matlab
download_data
```

Fetches MUSAN (Hugging Face subset, ~585 MB) and UrbanSound8K (~6 GB) into `data/raw/`. Rerun after a dropped connection.

**GTZAN Music/Speech is manual:** download the Kaggle mirror of *GTZAN music/speech* (~280 MB, folders `music_wav/` and `speech_wav/`; **not** the 1.2 GB genre dataset), save it as `data/raw/gtzan_music_speech.zip`, and rerun `download_data`.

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

| Dataset | Used for | Source |
|---|---|---|
| MUSAN (subset) | speech, music, noise | [FluidInference/musan](https://huggingface.co/datasets/FluidInference/musan) |
| UrbanSound8K | noise (excl. `street_music`, `children_playing`) | [Zenodo 1203745](https://zenodo.org/record/1203745) |
| GTZAN Music/Speech | external test set only | Kaggle mirror |

Preprocessing: resample to 16 kHz mono, trim silence, cut 3 s clips (max 10 per file, max 1500 per class), drop near-silent clips, peak-normalise, 70/15/15 split **grouped by source recording**. GTZAN is a separate `external` split.

## Project structure

```
guftagu/
├── config.m             # all parameters
├── scripts/             # runnable steps
├── src/                 # functions
├── notebooks/
├── results/             # figures and metrics
├── docs/                # problem statement and project report
└── data/                # local only, git-ignored
```

## Workflow

- `git pull` before you start.
- Commit only code, config and docs. Never commit `data/`.
- Change parameters in `config.m`, not inside functions.

## Results

_TBD_
