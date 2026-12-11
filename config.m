function cfg = config()
%CONFIG  Single source of truth for every project parameter.
%   cfg = config();  Change values here, never inside the other files.

root = fileparts(mfilename('fullpath'));

cfg.root = root;
cfg.seed = 42;

cfg.paths.raw       = fullfile(root, 'data', 'raw');
cfg.paths.processed = fullfile(root, 'data', 'processed');
cfg.paths.features  = fullfile(root, 'data', 'features');
cfg.paths.results   = fullfile(root, 'results');

% Audio / clips
cfg.audio.fs             = 16000;
cfg.audio.clipSeconds    = 3.0;
cfg.audio.minClipSeconds = 1.5;
cfg.audio.peakLevel      = 0.95;
cfg.audio.silenceDb      = -45;

% Band-pass filter (Butterworth prototype order 4 -> 8th-order band-pass)
cfg.filter.lowHz  = 80;
cfg.filter.highHz = 7000;
cfg.filter.order  = 4;

% Frame-based features
cfg.frame.lenMs = 25;
cfg.frame.hopMs = 10;
cfg.frame.nfft  = 512;

cfg.mfcc.numCoeffs = 13;
cfg.mfcc.numBands  = 40;

% Pitch detection
cfg.pitch.method      = 'autocorr';   % 'autocorr' or 'cepstrum'
cfg.pitch.frameMs     = 40;
cfg.pitch.fmin        = 60;
cfg.pitch.fmax        = 400;
cfg.pitch.thrAutocorr = 0.30;         % normalised autocorrelation peak
cfg.pitch.thrCepstrum = 4.0;          % cepstral peak z-score
cfg.pitch.minRms      = 1e-3;         % energy gate

% Dataset
cfg.dataset.labels          = {'speech', 'music', 'noise'};
cfg.dataset.maxClipsPerClass = 1500;
cfg.dataset.maxClipsPerFile  = 10;
cfg.dataset.split            = [0.70 0.15 0.15];   % train / val / test
cfg.dataset.us8kExclude      = {'street_music', 'children_playing'};

% Augmentation (training split only)
cfg.aug.semitones = [-2 2];
cfg.aug.speed     = [0.9 1.1];
cfg.aug.snrDb     = [10 30];

% Channels (Stage 6)
cfg.channel.snrDb     = [20 10 5 0 -5];
cfg.channel.nakagamiM = [0.5 1.0 2.0];   % 2*m must be an integer
cfg.channel.blockMs   = 100;             % block-fading coherence time

% Neural network
cfg.net.hidden    = [128 64];
cfg.net.maxEpochs = 300;
cfg.net.maxFail   = 15;
end
