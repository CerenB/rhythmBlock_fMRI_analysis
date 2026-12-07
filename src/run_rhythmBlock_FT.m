clear;
clc;

pth = fullfile(fileparts(mfilename('fullpath')), '..');
addpath(pth);

% add FFT analysis lib
addpath(genpath(fullfile(pth, 'lib', 'FFT_fMRI_analysis')));

%% set paths
% set spm
[~, hostname] = system('hostname');
warning('off');

if strcmp(deblank(hostname), 'tux')
  addpath(genpath('/home/tomo/Documents/MATLAB/spm12'));
elseif strcmp(deblank(hostname), 'mac-114-168.local')
  warning('off');
  addpath(genpath('/Users/battal/Documents/MATLAB/spm12'));
end

% add cpp repo
run ../lib/CPP_BIDS_SPM_pipeline/initCppSpm.m;

% get all the parameters needed
opt = getOptionBlock();

%% FFT analysis

opt.anatMask = 0;
opt.maskType = 'whole-brain';
opt = getMaskFile(opt);

% opt.maskType = 'neurosynth';
% opt.funcMask = getMaskFile(opt);

% not sure why we added this option, but 
opt.calculateAverage = 1;

% want to save each run FFT results
opt.saveEachRun = 0;

for iSmooth = [6] % 0 2 

  opt.FWHM = iSmooth; % 0 2 3 or 6mm smoothing

  % Sound versus silence: average the run time courses before the FFT.
  opt.nStepsPerPeriod = 2;
  opt.fftAvgMethod = 'time';
  calculateSNR(opt);

  % Category frequency: average magnitudes to avoid cancellation across runs.
  opt.nStepsPerPeriod = 4;
  opt.fftAvgMethod = 'magnitude';
  calculateSNR(opt);
end

%%
% group analysis - for now only in MNI
% individual space would require fsaverage
opt.nStepsPerPeriod = 4;
opt.FWHM = 6;
opt = groupAverageSNR(opt);

%% visualisation - 18.11.2021
% threshold group averaged FT map
% in block design with FFT analysis - All sounds contrast
opt.nStepsPerPeriod = 4;
opt.FWHM = 6;
pvalue = 1e-3; % 1e-3
opt.save.zmap = true;
groupLevelzMapThreshold (opt, pvalue)
