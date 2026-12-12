# Guftagu Viva Notes

## Stage 0: MATLAB setup and configuration

**What:** Set paths, random seed, dataset, audio, feature, channel, and network parameters.
**Why:** One configuration keeps scripts consistent and lets the team reproduce a run.
**Formula:** `rng(42)` fixes the random-number sequence.
**Files:** `config.m`, `scripts/run_all.m`.

**Examiner:** Why set a random seed?
**Answer:** It makes clip selection, split assignment, augmentation, and channel noise repeatable on the same MATLAB setup.

**Examiner:** Which toolboxes are required?
**Answer:** Signal Processing and Deep Learning. Audio Toolbox is optional for the pitch reference and pitch-shift augmentation.

## Stage 1: Data and preprocessing

**What:** Read LibriSpeech FLAC, MUSAN music, UrbanSound8K noise, and external GTZAN clips; convert to mono 16 kHz, trim silence, cut clips, and peak-normalise.
**Why:** The classifier requires consistent fixed-length inputs; grouped splits prevent source leakage.
**Formula:** Peak normalisation is `y = 0.95 x / max(abs(x))`.
**Files:** `scripts/prepare_data.m`, `src/preprocess_file.m`, `src/trim_silence.m`.

**Examiner:** Why group LibriSpeech by speaker?
**Answer:** Utterances from one speaker share voice characteristics. If that speaker appeared in train and test, the test score could reflect speaker recognition instead of class recognition.

**Examiner:** What are the data sources and limits?
**Answer:** Speech is LibriSpeech clean read audiobook speech; music is 368 extractable MUSAN music files; noise is eligible UrbanSound8K. GTZAN speech/music is external-only. MUSAN speech was unavailable because the archive was damaged, and MUSAN noise is excluded.

## Stage 2: Filtering and features

**What:** Apply a fourth-order Butterworth band-pass design, then calculate MFCC, ZCR, RMS, centroid, and pitch summaries.
**Why:** Remove low-frequency rumble and high-frequency hiss, then represent the clip with 35 interpretable measurements.
**Formulas:**

```text
ZCR = sum(abs(diff(sign(x)))) / (2*(N-1))
RMS = sqrt(mean(x.^2))
centroid = sum(f .* P) / sum(P)
mel(f) = 2595*log10(1 + f/700)
```

**Files:** `src/bandpass_filter.m`, `src/frame_signal.m`, `src/mel_filterbank.m`, `src/extract_features.m`, `scripts/analyze_features.m`.

**Examiner:** What does fourth order mean here?
**Answer:** The Butterworth design call uses order 4. A low-pass to band-pass transformation produces an eighth-order transfer function, implemented as second-order sections.

**Examiner:** Why use `filtfilt` instead of `filter`?
**Answer:** `filter` runs forward and introduces phase delay. `filtfilt` filters forward and backward, cancelling phase delay. It squares the magnitude response, so the designed -3 dB edges become -6 dB for the zero-phase result.

**Examiner:** What does a frequency-response plot show?
**Answer:** It shows gain and phase versus frequency. Here it verifies that the pass band is retained and the stop bands attenuate, with -6 dB edges after `filtfilt`.

**Examiner:** What is convolution?
**Answer:** For input x and impulse response h, `y[n] = sum_k x[k]h[n-k]`. It describes an LTI filter in time; frequency-domain multiplication gives the same filtering result.

**Examiner:** Why use the FFT?
**Answer:** The FFT efficiently computes the discrete Fourier transform. We use its magnitude-squared values as frame power for the mel filters and spectral centroid.

## Stage 3: Pitch detection

**What:** Estimate frame-wise pitch using autocorrelation and real cepstrum, then compare them with synthetic tones and MATLAB `pitch`.
**Why:** Pitch provides periodicity and voicing information that may help distinguish speech and music.
**Formulas:** `R[k] = sum_n x[n]x[n+k]`; `f0 = fs/k*`; cepstrum `c = IFFT(log(abs(FFT(x.*w))))`.
**Files:** `src/pitch_autocorr.m`, `src/pitch_cepstrum.m`, `src/pitch_track.m`, `scripts/compare_pitch.m`.

**Examiner:** Why skip the autocorrelation main lobe?
**Answer:** The strong peak near lag zero is not a pitch period. Searching after its first zero crossing finds a later peak corresponding to a period.

**Examiner:** What happened on real speech?
**Answer:** On 30 LibriSpeech validation clips, the two methods’ clip-median pitch estimates differed by a median 2.9 Hz. At threshold 0.30, mean voiced fractions were 0.65 for speech, 0.93 music, and 0.58 noise, so pitch alone is weak for noise separation.

## Stage 4: Training augmentation

**What:** Create one randomized variation per training clip using pitch shift, speed perturbation, or AWGN.
**Why:** Expose the augmented network to plausible changes without altering validation or test examples.
**Formula:** `SNR_dB = 10 log10(P_signal / P_noise)`.
**Files:** `src/augment_clip.m`, `src/add_awgn.m`, `scripts/extract_all_features.m`.

**Examiner:** Is the validation or test set augmented?
**Answer:** No. Augmentation is applied only to the training split; validation and test remain clean, while robustness channels are applied only during the channel evaluation.

**Examiner:** What if Audio Toolbox is absent?
**Answer:** Pitch shifting falls back to speed change, which changes both pitch and duration before the clip is length-corrected.

## Stage 5: Classifier and metrics

**What:** Compare nearest-centroid baseline, clean-trained MLP, and augmented-trained MLP.
**Why:** The baseline gives a simple reference; the two networks test whether nonlinear learning and augmentation help.
**Formula:** Centroid distance is `d_k = sum_j (x_j - mu_kj)^2`. Macro-F1 is the unweighted mean of class-wise F1 scores.
**Files:** `scripts/train_model.m`, `src/confusion_stats.m`, `src/plot_confusion.m`.

**Examiner:** Why standardise with train statistics only?
**Answer:** Using validation or test statistics would let information from held-out data affect the model inputs.

**Examiner:** Why use class error weights?
**Answer:** The music class has fewer training clips. Inverse-frequency weights give errors on that class more influence during training.

**Examiner:** What are the final test results?
**Answer:** Nearest centroid: 0.888 accuracy and 0.878 macro-F1; clean MLP: 0.938 and 0.932; augmented MLP: 0.945 and 0.939. The test split was not used for tuning; `run_all` reproduced the fixed-seed result after the standalone run, as requested.

## Stage 6: Channels and robustness

**What:** Apply AWGN, Rayleigh, or Nakagami-m fading to test clips and evaluate both networks at five SNRs.
**Why:** Measure performance under additive noise and block fading.
**Formulas:** `y[n] = h[n]x[n] + w[n]`, `E[h^2]=1`, and Nakagami `h=sqrt(G)`, `G=chi-square(2m)/(2m)`. Fading blocks are 100 ms.
**Files:** `src/apply_channel.m`, `src/fading_gain.m`, `scripts/verify_channels.m`, `scripts/evaluate_robustness.m`.

**Examiner:** Why normalise fading power?
**Answer:** `E[h^2]=1` keeps average signal power constant so SNR comparisons are meaningful.

**Examiner:** Is the Nakagami m=1 check an independent experiment?
**Answer:** No. Both paths intentionally use the same random draws, so identical values confirm implementation consistency only.

**Examiner:** What is the main robustness result?
**Answer:** Accuracy declines as SNR drops and is near the three-class chance level at 0 dB and below. At 20 dB, accuracy ranges from 0.690/0.901 for Nakagami m=0.5 to 0.835/0.947 for AWGN, clean/augmented networks.

## Stage 7: External test, demo, and delivery

**What:** Score GTZAN externally, show a clean and faded demo, save figures and metrics, and package the source.
**Why:** GTZAN tests source-domain generalisation; the demo illustrates the signal path.
**Formula:** Accuracy is correct predictions divided by examples; GTZAN has speech and music only.
**Files:** `scripts/evaluate_gtzan_classes.m`, `scripts/run_demo.m`, `scripts/run_all.m`, `results/`.

**Examiner:** Why is GTZAN speech accuracy lower than music accuracy?
**Answer:** Training speech is clean LibriSpeech audiobook reading while GTZAN uses radio speech, so this is a domain shift. The augmented MLP scored 0.719 on GTZAN speech and 0.957 on GTZAN music.

**Examiner:** Does the GTZAN score cover noise?
**Answer:** No. GTZAN has only speech and music, so it is a two-class external evaluation.

## Results to remember

- Best clean test metrics: augmented MLP, 0.945 accuracy and 0.939 macro-F1.
- GTZAN augmented MLP: 0.719 speech, 0.957 music.
- Low-SNR channel accuracy approaches chance; do not claim strong robustness below 0 dB.
- The design intentionally leaves honest limitations: read speech, small MUSAN music subset, GTZAN domain shift, and simulated channels.
