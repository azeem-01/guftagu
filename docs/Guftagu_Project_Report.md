# Guftagu: Three-Class Audio Classification and Channel Robustness

**Signals and Systems Lab Project**
NUST CEME, December 2026
Azeem Ashraf

## Abstract

Guftagu converts 3-second audio clips to 35 hand-built signal features and classifies them as speech, music, or noise with a neural network. The final prepared data contains 16,642 clips. The augmented network reached 0.945 test accuracy and 0.939 macro-F1. In the 25-point simulated channel grid, accuracy fell toward chance at 0 dB and below. The GTZAN external results also show a source-domain difference between LibriSpeech audiobook reading and GTZAN radio speech.

## 1. Introduction

An audio waveform is a sequence of samples. Guftagu measures its spectrum, amplitude changes, zero crossings, and pitch before classifying it. The system follows this order: prepare a clean clip, augment training examples or apply a test channel, band-pass filter, extract features, and classify.

The target classes are speech, music, and noise. The project uses grouped data splits, training-only standardisation, validation-based stopping, and one clean test evaluation to avoid source leakage and test tuning.

## 2. Data and preprocessing

Speech uses LibriSpeech `dev-clean` and `test-clean`, a clean read English audiobook corpus [1]. MUSAN music uses the 368 WAV files extractable from the local archive. The archive failed its gzip integrity check and exposed music only, so MUSAN speech was unavailable. MUSAN noise is not used [2]. Noise comes from eligible UrbanSound8K recordings, excluding `street_music` and `children_playing` [3]. GTZAN speech and music are external-test data only; it has no noise class [4].

| Source | Role | Split control | Prepared clips |
|---|---|---|---:|
| LibriSpeech dev-clean/test-clean | Speech | Speaker ID; 56/12/12 speakers across train/validation/test | 5,919 |
| MUSAN music | Music | Source recording | 3,652 |
| UrbanSound8K | Noise | fsID; all folds after exclusions | 5,919 |
| GTZAN speech/music | External test only | No training or validation | 576 per class |

Each file is converted to mono at 16 kHz. Preprocessing trims leading and trailing silence, discards near-silent material, cuts 3-second clips, limits each source file to 10 clips, and peak-normalises each clip to 0.95. The intended split is 70% train, 15% validation, and 15% test. For speech, all utterances from a speaker stay in one split. UrbanSound8K uses `fsID` as the grouping key; music clips stay grouped by source file.

The eligible noise recordings yielded 5,919 clips, which set the speech/music cap. Speech reached that cap. The available MUSAN music files produced 3,652 clips, so music remains the smaller training class. GTZAN remains a separate external split.

| Class | Train | Validation | Test | External |
|---|---:|---:|---:|---:|
| Speech | 4,180 | 866 | 873 | 576 |
| Music | 2,559 | 547 | 546 | 576 |
| Noise | 4,152 | 886 | 881 | 0 |

An integrity check over all 16,642 processed clips found 48,000 samples per clip, mono audio, finite samples, peak 0.95, and zero source groups crossing splits. LibriSpeech speakers were split 56/12/12 across train/validation/test.

## 3. Filtering

A fourth-order Butterworth band-pass keeps frequencies from 80 Hz to 7 kHz at a 16 kHz sample rate. The poles and zeros are converted to second-order sections, then the signal is filtered forward and backward with `filtfilt`.

\[
H_{\mathrm{eff}}(e^{j\omega}) = H(e^{j\omega})H(e^{-j\omega}) = |H(e^{j\omega})|^2
\]

A single pass is -3 dB at the designed edges. Forward-backward filtering squares the magnitude, so the effective zero-phase response is -6 dB at 80 Hz and 7 kHz.

![Single-pass and filtfilt band-pass responses](../results/filter_response.png)

**Figure 1.** Measured and plotted filter response.

## 4. Feature extraction

The filtered signal is divided into 25 ms Hann-windowed frames with a 10 ms hop. A 512-point FFT gives each frame’s power spectrum. Forty triangular mel filters sum the power into bands, followed by log compression and a hand-built orthonormal DCT-II. Coefficients c1 through c13 are kept; c0 is dropped.

\[
\operatorname{mel}(f)=2595\log_{10}(1+f/700)
\]

\[
c_k=\sqrt{2/B}\sum_{b=1}^{B}\log(E_b)\cos\!\left(\frac{\pi k(b-1/2)}{B}\right),\quad k=1,\ldots,13
\]

For a frame of N samples, zero-crossing rate is the sign-change count divided by 2(N−1). RMS is the square root of mean squared amplitude. The spectral centroid is the power-weighted mean frequency.

\[
\mathrm{ZCR}=\frac{\sum_n|\mathrm{sign}(x_n)-\mathrm{sign}(x_{n-1})|}{2(N-1)},\quad
\mathrm{RMS}=\sqrt{\frac{1}{N}\sum_nx_n^2},\quad
\mathrm{centroid}=\frac{\sum_kf_kP_k}{\sum_kP_k}
\]

Frame-level features are summarised by their mean and standard deviation across the clip. The 35-value vector consists of 26 MFCC statistics, six ZCR/RMS/centroid statistics, and three pitch values: mean f0, f0 standard deviation, and voiced-frame fraction. Feature matrices contain 10,891 train, 2,299 validation, 2,300 test, and 1,152 external rows; the augmented training copy has 10,891 rows. Clean feature values were finite.

![Selected feature distributions for speech, music, and noise](../results/feature_distributions.png)

**Figure 2.** Feature distributions for all three classes.

## 5. Pitch detection

Autocorrelation estimates pitch from the strongest allowed period lag:

\[
R[k]=\sum_nx[n]x[n+k],\qquad f_0=f_s/k^*
\]

The search skips the main lobe near lag zero. The real-cepstrum estimator takes the inverse FFT of the log magnitude spectrum; harmonics create a peak near quefrency \(f_s/f_0\). Both methods use 40 ms frames and search 60–400 Hz with an energy gate and voicing threshold.

On synthetic tones at 100, 200, and 300 Hz over 20, 10, and 0 dB, autocorrelation error was at most 0.6%. Cepstrum error reached 26.4% for a 300 Hz tone at 0 dB. On 30 LibriSpeech validation clips, mean voiced fractions were 0.68 for autocorrelation and 0.49 for cepstrum. Median differences between clip medians were 2.9 Hz for autocorrelation versus cepstrum, 2.3 Hz for autocorrelation versus the Audio Toolbox reference, and 2.9 Hz for cepstrum versus the reference.

At the selected autocorrelation threshold of 0.30, mean voiced fractions were 0.65 for speech, 0.93 for music, and 0.58 for noise. Noise often produces voiced decisions, so pitch alone is weak for separating noise from speech.

![Pitch tracks over a validation speech spectrogram](../results/pitch_tracks.png)

**Figure 3.** Autocorrelation and cepstrum tracks over a LibriSpeech validation clip.

## 6. Training augmentation

Augmentation is applied only to the training split. Each augmented example receives one change: a pitch shift from -2 to +2 semitones (Audio Toolbox when available, otherwise a speed change), speed perturbation from 0.9 to 1.1, or additive white noise at 10–30 dB SNR. The result is returned to 3 seconds and peak-normalised. Validation, clean test, and external clips are not augmented.

## 7. Classifier and test results

Features are standardised using the training-set mean and standard deviation only. The nearest-centroid classifier is the baseline. Two `patternnet` networks use hidden layers [128, 64] and scaled conjugate-gradient training: one sees clean training clips, while the other sees clean and augmented copies. Validation data controls early stopping through fixed train and validation indices. Inverse-frequency training error weights account for the smaller music class.

The held-out test split was not used for model selection or tuning. At the student's request, the top-level end-to-end run repeated fixed-seed final scoring and reproduced the standalone results below. Macro-F1 reports the average of class-wise F1 scores.

| Model | Test accuracy | Test macro-F1 |
|---|---:|---:|
| Nearest centroid | 0.888 | 0.878 |
| Clean-trained MLP | 0.938 | 0.932 |
| Augmented-trained MLP | 0.945 | 0.939 |

The augmented MLP had the highest accuracy and macro-F1.

![Confusion matrices on the clean held-out test split](../results/confusion_test.png)

**Figure 4.** Test confusion matrices.

![Validation permutation importance](../results/feature_importance.png)

**Figure 5.** Feature permutation importance for the clean-trained network.

## 8. Channel models and robustness

The simulated receiver observes

\[
y[n]=h[n]x[n]+w[n],\qquad \mathbb{E}[h^2]=1
\]

where w is zero-mean Gaussian noise. AWGN uses h=1. Rayleigh and Nakagami fading redraw h every 100 ms block (1,600 samples at 16 kHz). For Nakagami-m, \(h=\sqrt{G}\), where \(G=\chi^2(2m)/(2m)\); m values are 0.5, 1, and 2. The channel verification measured \(\mathbb{E}[h^2]\) as 0.999, 0.999, and 1.001 for those three m values. Measured SNR was within 0.3 dB of the target.

The 25 points combine five channel settings with SNRs 20, 10, 5, 0, and -5 dB. Each value below is clean-trained / augmented-trained accuracy.

| Channel | 20 dB | 10 dB | 5 dB | 0 dB | -5 dB |
|---|---:|---:|---:|---:|---:|
| AWGN | 0.835 / 0.947 | 0.563 / 0.934 | 0.481 / 0.675 | 0.398 / 0.413 | 0.384 / 0.383 |
| Rayleigh | 0.760 / 0.922 | 0.523 / 0.895 | 0.437 / 0.561 | 0.388 / 0.403 | 0.380 / 0.381 |
| Nakagami m=0.5 | 0.690 / 0.901 | 0.467 / 0.826 | 0.408 / 0.497 | 0.385 / 0.397 | 0.377 / 0.380 |
| Nakagami m=1 | 0.760 / 0.922 | 0.523 / 0.895 | 0.437 / 0.561 | 0.388 / 0.403 | 0.380 / 0.381 |
| Nakagami m=2 | 0.807 / 0.937 | 0.547 / 0.922 | 0.455 / 0.614 | 0.396 / 0.406 | 0.382 / 0.384 |

![Test accuracy versus SNR](../results/accuracy_vs_snr.png)

**Figure 6.** Test accuracy versus SNR. Accuracy falls toward the three-class chance level (about 0.333) at 0 dB and below.

Rayleigh and Nakagami m=1 are identical because the evaluator deliberately uses the same random seed and gain draws. This is a code-path consistency check, not an independent statistical validation.

![Pitch error versus SNR](../results/pitch_error_vs_snr.png)

**Figure 7.** Synthetic-tone pitch error for the channel grid.

## 9. External GTZAN results

GTZAN is an external two-class evaluation only; it contains speech and music but no noise. Its radio speech differs from LibriSpeech read audiobook speech, so the speech score represents domain shift.

| Model | Speech accuracy | Music accuracy | Overall accuracy |
|---|---:|---:|---:|
| Nearest centroid | 0.689 | 0.818 | 0.753 |
| Clean-trained MLP | 0.623 | 0.957 | 0.790 |
| Augmented-trained MLP | 0.719 | 0.957 | 0.838 |

The augmented network classified 71.9% of GTZAN speech and 95.7% of GTZAN music. The class-wise scores make the domain difference visible instead of hiding it in the overall accuracy.

## 10. Demo

A seeded LibriSpeech validation clip was classified as speech with 100% clean confidence. After Rayleigh fading at 5 dB, the demo predicted noise with 90% confidence. This demonstrates a channel effect and is not an additional test metric.

## 11. Limitations and conclusion

- MUSAN speech could not be used because the downloaded archive failed integrity checks; clean LibriSpeech read speech was substituted.
- The available MUSAN music subset contains 368 source WAV files and yields 3,652 clips, fewer than speech and noise.
- GTZAN is external-only and has no noise class. Its radio speech differs from LibriSpeech read speech.
- At 0 dB and below, accuracy is near chance for every tested channel family.
- Noise has a voiced-frame fraction of 0.58 at the selected threshold, so pitch is weak for separating noise from speech.
- Channel results come from simulated block fading and Gaussian noise, not a physical radio link.

The fixed-seed run met the project’s three-class and external-test goals with leakage controls. The augmented MLP performed best on the held-out clean test set. Channel results show a clear loss under low SNR, while the GTZAN speech result shows domain shift. These limitations define the scope of the measured performance.

## References

1. Vassil Panayotov, Guoguo Chen, Daniel Povey, and Sanjeev Khudanpur, “LibriSpeech: An ASR Corpus Based on Public Domain Audio Books,” *2015 IEEE International Conference on Acoustics, Speech and Signal Processing (ICASSP)*, 2015, 5206–5210. [https://doi.org/10.1109/ICASSP.2015.7178964](https://doi.org/10.1109/ICASSP.2015.7178964).
2. David Snyder, Guoguo Chen, and Daniel Povey, “MUSAN: A Music, Speech, and Noise Corpus,” arXiv:1510.08484 (2015). [https://arxiv.org/abs/1510.08484](https://arxiv.org/abs/1510.08484). Official corpus page: [OpenSLR SLR17](https://www.openslr.org/17/).
3. Justin Salamon, Christopher Jacoby, and Juan Pablo Bello, “A Dataset and Taxonomy for Urban Sound Research,” *Proceedings of the 22nd ACM International Conference on Multimedia* (2014), 1041–1044. [https://doi.org/10.1145/2647868.2655045](https://doi.org/10.1145/2647868.2655045).
4. George Tzanetakis and Perry Cook, “Musical Genre Classification of Audio Signals,” *IEEE Transactions on Speech and Audio Processing* 10, no. 5 (2002): 293–302. [https://doi.org/10.1109/TSA.2002.800560](https://doi.org/10.1109/TSA.2002.800560).

The project specification and original design brief are in `docs/SnS_Project.pdf` and `docs/Guftagu_Project_Approach.pdf`.
