function cfg = config()

root = fileparts(mfilename('fullpath'));

cfg.root = root;
cfg.seed = 42;

cfg.paths.raw       = fullfile(root, 'data', 'raw');
cfg.paths.processed = fullfile(root, 'data', 'processed');
cfg.paths.features  = fullfile(root, 'data', 'features');
cfg.paths.results   = fullfile(root, 'results');

%audio and clips
cfg.audio.fs             = 16000;
cfg.audio.clipSeconds    = 3.0;
cfg.audio.minClipSeconds = 1.5;
cfg.audio.peakLevel      = 0.95;
cfg.audio.silenceDb      = -45;

%band-pass filter
cfg.filter.lowHz  = 80;
cfg.filter.highHz = 7000;
cfg.filter.order  = 4;

%frame-based features
cfg.frame.lenMs = 25;
cfg.frame.hopMs = 10;
cfg.frame.nfft  = 512;

cfg.mfcc.numCoeffs = 13;
cfg.mfcc.numBands  = 40;

%pitch detection
cfg.pitch.method      = 'autocorr';
cfg.pitch.frameMs     = 40;
cfg.pitch.fmin        = 60;
cfg.pitch.fmax        = 400;
cfg.pitch.thrAutocorr = 0.30;
cfg.pitch.thrCepstrum = 4.0;
cfg.pitch.minRms      = 1e-3;

%dataset
cfg.dataset.labels          = {'speech', 'music', 'noise'};
cfg.dataset.maxClipsPerClass = 6000;
cfg.dataset.balanceFactor    = 1.0;
cfg.dataset.maxClipsPerFile  = 10;
cfg.dataset.split            = [0.70 0.15 0.15];
cfg.dataset.us8kExclude      = {'street_music', 'children_playing'};
cfg.dataset.librispeechSplits = {'dev-clean', 'test-clean'};

%augmentation for training split only
cfg.aug.semitones = [-2 2];
cfg.aug.speed     = [0.9 1.1];
cfg.aug.snrDb     = [10 30];

%channel settings
cfg.channel.snrDb     = [20 10 5 0 -5];
cfg.channel.nakagamiM = [0.5 1.0 2.0];
cfg.channel.blockMs   = 100;

%neural network
cfg.net.hidden    = [128 64];
cfg.net.maxEpochs = 300;
cfg.net.maxFail   = 15;
end
