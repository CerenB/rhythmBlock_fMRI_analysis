% this is a quick and easy wat to convert the GLM tmaps into zmaps
% we are only converting the group level maps.
% subject level will be done elsewhere to SNR calculation see script
% calculatePeakSNR.m

% we only use GLM results - meaning only rhythmBlock design + GLM analysis
% tmap


df = 20; % number of subjects - 2
% mainpath = '/Users/battal/Cerens_files/fMRI/Processed/RhythmCateg/RhythmBlock/derivatives/cpp_spm-stats/group/task-RhythmBlock_space-MNI_FWHM-6_conFWHM-0/';

mainpath = ['/Users/battal/Cerens_files/fMRI/Processed/RhythmCateg/', ...
            'RhythmBlock/derivatives/cpp_spm-stats/group/', ...
            'task-RhythmBlock_space-MNI_FWHM-6_conFWHM-8_desc-allTappers'];

conditions = {'AllCateg', 'block_complex', 'block_simple', ...
              'CategA_gt_CategB', 'CategB_gt_CategA'}; %'block_nonmetric', 

for iCondition = 1: length(conditions)
    
    %find the path
    inputImagePath = fullfile(mainpath,conditions{iCondition});
    % select the file to be converted to zmap
    inputImgName = spm_select('FPList', inputImagePath, '.*spmT.nii$');
    %convert
    [img, outputName] = convertTstatsToZscore(inputImgName,  df);
    
end

% % all sounds
% inputImagePath = fullfile(mainpath,'AllCateg');
% inputImgName = fullfile(inputImagePath, 'Block_AllSounds_p005_fwe_s6_con0.nii');
% [img, outputName] = convertTstatsToZscore(inputImgName,  df);
% 
% 
% inputImgName = fullfile(inputImagePath, 'Block_AllSounds_p0001_uncorr_s6_con0.nii');
% [img, outputName] = convertTstatsToZscore(inputImgName,  df);
% 
% 
% % block_complex
% inputImagePath = fullfile(mainpath,'block_complex');
% inputImgName = fullfile(inputImagePath, 'ComplexvsRest_Block_p0001_uncorr.nii');
% [img, outputName] = convertTstatsToZscore(inputImgName,  df);
% 
% 
% % inputImgName = fullfile(inputImagePath, 'ComplexvsRest_Block_p005_fwe.nii');
% % [img, outputName] = convertTstatsToZscore(inputImgName,  df);
% 
% % block_simple
% inputImagePath = fullfile(mainpath,'block_simple');
% inputImgName = fullfile(inputImagePath, 'SimplevsRest_Block_p0001_uncorr.nii');
% [img, outputName] = convertTstatsToZscore(inputImgName,  df);
% 
% 
% 
% % block_simple vs. complex
% inputImagePath = fullfile(mainpath,'CategA_gt_CategB');
% inputImgName = fullfile(inputImagePath, 'SimplevsComplex_Block_p0001_uncorr.nii');
% [img, outputName] = convertTstatsToZscore(inputImgName,  df);




