%% DOWNLOAD_DATA  Fetch the raw datasets into data/raw/
%   MUSAN subset (Hugging Face) and UrbanSound8K (Zenodo) are downloaded here.
%   GTZAN Music/Speech is a manual download, see check_gtzan below.

root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root, 'src'));
cfg = config();

raw = cfg.paths.raw;
if ~isfolder(raw), mkdir(raw); end

download_musan(raw);
download_urbansound8k(raw);
check_gtzan(raw);

%% ---------------------------------------------------------------- helpers
function download_musan(raw)
out  = fullfile(raw, 'musan');
repo = 'FluidInference/musan';
opts = weboptions('Timeout', 120);

fprintf('MUSAN: listing files of %s ...\n', repo);
items = webread(['https://huggingface.co/api/datasets/' repo '/tree/main?recursive=true'], opts);
n = numel(items);
if n >= 1000
    warning(['The file listing returned %d entries and may be truncated. ' ...
             'If speech/music folders look incomplete, download the repo manually ' ...
             'from https://huggingface.co/datasets/%s into %s'], n, repo, out);
end

done = 0;
for i = 1:n
    if iscell(items), it = items{i}; else, it = items(i); end
    if ~strcmp(it.type, 'file'), continue; end
    p = it.path;
    if ~startsWith(p, {'music/', 'speech/', 'noise/'}), continue; end

    dest = fullfile(out, strrep(p, '/', filesep));
    if isfile(dest), continue; end
    folder = fileparts(dest);
    if ~isfolder(folder), mkdir(folder); end
    websave(dest, ['https://huggingface.co/datasets/' repo '/resolve/main/' p], opts);

    done = done + 1;
    if mod(done, 25) == 0, fprintf('  %d files downloaded\n', done); end
end
fprintf('MUSAN: %d new files in %s\n', done, out);
end

function download_urbansound8k(raw)
out = fullfile(raw, 'urbansound8k');
if isfile(fullfile(out, 'metadata', 'UrbanSound8K.csv'))
    fprintf('UrbanSound8K already present.\n');
    return
end
archive = fullfile(raw, 'UrbanSound8K.tar.gz');
if ~isfile(archive)
    fprintf('UrbanSound8K: downloading ~6 GB, this takes a while ...\n');
    websave(archive, 'https://zenodo.org/record/1203745/files/UrbanSound8K.tar.gz?download=1', ...
        weboptions('Timeout', 3600));
end
fprintf('UrbanSound8K: extracting ...\n');
untar(archive, raw);
movefile(fullfile(raw, 'UrbanSound8K'), out);
delete(archive);
fprintf('UrbanSound8K ready in %s\n', out);
end

function check_gtzan(raw)
out = fullfile(raw, 'gtzan_music_speech');
zipFile = fullfile(raw, 'gtzan_music_speech.zip');
if isfolder(out) && ~isempty(dir(fullfile(out, '**', '*.wav')))
    fprintf('GTZAN Music/Speech already present.\n');
elseif isfile(zipFile)
    unzip(zipFile, out);
    delete(zipFile);
    fprintf('GTZAN Music/Speech extracted to %s\n', out);
else
    fprintf(['GTZAN Music/Speech is a manual download:\n' ...
             '  1. On Kaggle search "GTZAN music speech" (folders music_wav and speech_wav, ~280 MB).\n' ...
             '  2. Save the zip as %s\n  3. Run this script again.\n'], zipFile);
end
end
