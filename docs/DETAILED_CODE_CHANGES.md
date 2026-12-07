# Code Changes: Detailed Implementation

## File 1: getFftAvgMethod.m

### What it does
Specifies how to average FFT results across runs. Now supports three methods.

### Changes Made
Added 'aligned' as a valid method and its corresponding tag.

```matlab
% ====== BEFORE ======
switch method
    case 'time'
        tag = 'Avg';
    case 'magnitude'
        tag = 'MagAvg';
    otherwise
        error('getFftAvgMethod:invalidMethod', ...
              'opt.fftAvgMethod must be ''time'' or ''magnitude'', got ''%s''.', ...
              method);
end

% ====== AFTER ======
switch method
    case 'time'
        tag = 'Avg';
    case 'magnitude'
        tag = 'MagAvg';
    case 'aligned'                    % ← NEW CASE
        tag = 'AlignAvg';              % ← NEW TAG
    otherwise
        error('getFftAvgMethod:invalidMethod', ...
              'opt.fftAvgMethod must be ''time'', ''magnitude'', or ''aligned'', got ''%s''.', ...
              method);
end
```

---

## File 2: calculateSNR.m

### Change 1: Add useAligned flag (Line 28-33)

```matlab
% ====== BEFORE ======
[avgMethod, avgTag] = getFftAvgMethod(opt);
useMagAvg = strcmp(avgMethod, 'magnitude');
fprintf('Run averaging method: %s\n', avgMethod);

% ====== AFTER ======
[avgMethod, avgTag] = getFftAvgMethod(opt);
useMagAvg = strcmp(avgMethod, 'magnitude');
useAligned = strcmp(avgMethod, 'aligned');      % ← NEW LINE
fprintf('Run averaging method: %s\n', avgMethod);
```

**Why:** Create a flag to identify when aligned method is active.

---

### Change 2: Pre-allocate FFT storage for aligned method (Line 115-125)

```matlab
% ====== BEFORE ======
allRunsBoldRaw = nan(N, nVox, nRuns);
allRunsBoldDT = nan(N, nVox, nRuns);
if useMagAvg
    allRunsFT = nan(N, nVox, nRuns);
end
runStartTypes = cell(nRuns, 1);

% ====== AFTER ======
allRunsBoldRaw = nan(N, nVox, nRuns);
allRunsBoldDT = nan(N, nVox, nRuns);
if useMagAvg || useAligned                      % ← CHANGED
    allRunsFT = nan(N, nVox, nRuns);
end
runStartTypes = cell(nRuns, 1);
```

**Why:** Aligned method needs to store complex FFT values, just like magnitude method.

---

### Change 3: Get run-start types for aligned method (Line 177-183)

```matlab
% ====== BEFORE ======
if useMagAvg
    [runStartTypes{iRun}, eventFile] = getRunStartType(boldFile);
    fprintf('Run %d starts with %s (%s)\n', ...
            iRun, runStartTypes{iRun}, eventFile);
end

% ====== AFTER ======
if useMagAvg || useAligned                      % ← CHANGED
    [runStartTypes{iRun}, eventFile] = getRunStartType(boldFile);
    fprintf('Run %d starts with %s (%s)\n', ...
            iRun, runStartTypes{iRun}, eventFile);
end
```

**Why:** Aligned method needs to know if each run starts with 'block_complex' to apply phase correction.

---

### Change 4: THE MAIN CHANGE - Phase alignment in FFT loop (Line 260-273)

```matlab
% ====== BEFORE ======
% Per-run FFT is needed for magnitude averaging and for per-run maps.
if useMagAvg || opt.saveEachRun == 1
    [targetZ, cfg, runFT] = calculateFourier(boldDetrend, ...
                                              boldResampled, cfg);
    if useMagAvg
        allRunsFT(:, :, iRun) = runFT;
    end
end

% ====== AFTER ======
% Per-run FFT is needed for magnitude averaging, aligned averaging, and per-run maps.
if useMagAvg || useAligned || opt.saveEachRun == 1          % ← CHANGED
    [targetZ, cfg, runFT] = calculateFourier(boldDetrend, ...
                                              boldResampled, cfg);
    if useMagAvg || useAligned                              % ← CHANGED
        % Apply phase alignment correction for aligned method
        if useAligned && strcmp(runStartTypes{iRun}, 'block_complex')  % ← NEW
            % Shift complex spectrum by half a 36.48 s period
            % (one-tenth of the full run) to align phase-shifted runs
            k = (0:N-1)'; k(k > N/2) = k(k > N/2) - N;    % ← NEW
            runFT = runFT .* exp(-1i * 2*pi * k * (N/10) / N);  % ← NEW
        end
        allRunsFT(:, :, iRun) = runFT;
    end
end
```

**What this does:**
1. `runFT` = FFT of the detrended run time series (complex numbers)
2. Check if using aligned method AND run starts with complex
3. If yes: rotate phase by applying complex exponential multiplication
4. Store the (possibly rotated) FFT in `allRunsFT`

**The phase correction formula:**
```
X_rotated = X .* exp(-1i * 2π * k * (N/10) / N)
            ^                                   ^
            Original FFT        Phase rotation: -2π * (1/10)
                                (shifts by half a 36.48s period)
```

**Why only complex-first runs?** Because simple-first runs already have the "correct" phase alignment reference. We rotate complex-first to match simple-first.

---

### Change 5: Handle aligned method in averaging section (Line 310-320)

```matlab
% ====== BEFORE ======
if opt.calculateAverage == 1
    fprintf('Calculating average (%s)... \n', avgMethod);
    
    boldFileName = regexprep(boldFileName, 'run-(\d*)_', '');
    
    if useMagAvg
        % FFT per run, then average magnitudes
        FT = mean(abs(allRunsFT), 3);
        [AvgZTarget, cfg] = calculateSNRFromMagnitude(FT, cfg);
    else
        % average runs in the time domain, then FFT
        avgBold = mean(allRunsBoldDT, 3);
        avgRawBold = mean(allRunsBoldRaw, 3);
        [AvgZTarget, cfg, FT] = calculateFourier(avgBold, avgRawBold, cfg);
    end

% ====== AFTER ======
if opt.calculateAverage == 1
    fprintf('Calculating average (%s)... \n', avgMethod);
    
    boldFileName = regexprep(boldFileName, 'run-(\d*)_', '');
    
    if useMagAvg
        % FFT per run, then average magnitudes: robust to run-specific
        % phase shifts (runs starting with different categories)
        FT = mean(abs(allRunsFT), 3);
        [AvgZTarget, cfg] = calculateSNRFromMagnitude(FT, cfg);
    elseif useAligned                                      % ← NEW BRANCH
        % FFT per run with phase alignment, then average complex spectra
        FT = mean(allRunsFT, 3);                           % ← Average BEFORE taking abs
        [AvgZTarget, cfg] = calculateSNRFromMagnitude(abs(FT), cfg);
    else
        % average runs in the time domain, then FFT
        avgBold = mean(allRunsBoldDT, 3);
        avgRawBold = mean(allRunsBoldRaw, 3);
        [AvgZTarget, cfg, FT] = calculateFourier(avgBold, avgRawBold, cfg);
    end
```

**Key difference:**
- **Magnitude:** `mean(abs(allRunsFT), 3)` - take absolute value THEN average
- **Aligned:** `mean(allRunsFT, 3)` - average complex values FIRST, then take absolute value
- This is crucial! Averaging the complex values allows phase alignment to work

---

## File 3: groupAverageSNR.m

### Change: Fix √n scaling (Line 95-105)

```matlab
% ====== BEFORE ======
% calcuate mean accuracy maps
% Calculate mean of each voxel across subjects (4th dimension)
means = [];
means = mean(z, 4);

adjustMeanImg = means ./ (sqrt(numel(opt.subjects)));  % ← WRONG: dividing
meanImg = means;

% ====== AFTER ======
% calcuate mean accuracy maps
% Calculate mean of each voxel across subjects (4th dimension)
means = [];
means = mean(z, 4);

% Adjust group-averaged z-scores for the reduction in standard error
% When averaging across n subjects, the standard error of the mean decreases by sqrt(n).
% To preserve the statistical properties of the z-score distribution, we multiply by sqrt(n).
adjustMeanImg = means .* sqrt(numel(opt.subjects));  % ← CORRECT: multiplying
meanImg = means;
```

**Mathematical reasoning:**
```
When averaging z-scores across n subjects:
- Each subject's z-score: z ~ N(0,1) (standard normal)
- Sample mean: z_mean = Σz_i / n
- Variance of mean: Var(z_mean) = σ² / n = 1/n
- Standard deviation of mean: SD(z_mean) = 1/√n
- To restore to N(0,1): z_adjusted = z_mean / (1/√n) = z_mean × √n
```

**Example with n=10:**
```
Subject 1 z-map: 2.0
Subject 2 z-map: 2.1
...
Subject 10 z-map: 1.9
Group mean: 2.0

Unadjusted group z = 2.0
Adjusted group z = 2.0 × √10 = 2.0 × 3.162 ≈ 6.3

Both saved:
- whole-brain_MagAvgZTarget_subNb-10.nii (z = 2.0)
- whole-brain_AdjustMagAvgZTarget_subNb-10.nii (z = 6.3)

Use adjusted map for inference!
```

---

## Summary: Code Architecture

```
calculateSNR.m (single-subject analysis)
├── Loop through subjects
│   └── Loop through runs
│       ├── Load BOLD data
│       ├── Filter and resample
│       ├── Detrend
│       └── Calculate FFT
│           ├── If 'magnitude':  store magnitude
│           ├── If 'aligned':    rotate phase (if complex-first)
│           │                     then store complex
│           └── Otherwise:        store for per-run analysis only
│
├── When calculateAverage == 1:
│   ├── If 'magnitude':  average abs values
│   ├── If 'aligned':    average complex, THEN abs
│   └── Otherwise:       average time domain, then FFT
│
└── Save z-score maps (tagged by method)

groupAverageSNR.m (group-level analysis)
├── Load individual z-maps
├── Compute group mean: mean(z, subjects)
├── Save unadjusted mean (for visualization)
├── Multiply by √n for statistical scaling
└── Save adjusted mean (for inference)
```

---

## Usage in run_rhythmBlock_FT.m

The main script will look like:

```matlab
% Sound vs silence: time-domain (correct here)
opt.nStepsPerPeriod = 2;
opt.fftAvgMethod = 'time';
calculateSNR(opt);

% Category frequency: phase-aligned averaging (new optimal method)
opt.nStepsPerPeriod = 4;
opt.fftAvgMethod = 'aligned';    % ← Use this for best results
calculateSNR(opt);

% Group analysis (automatically uses aligned method)
opt.nStepsPerPeriod = 4;
groupAverageSNR(opt);
```

Output files:
- Individual: `whole-brain_AlignAvgZTarget_sub-010_bold.nii`
- Group: `whole-brain_AdjustAlignAvgZTarget_subNb-10.nii` ← Use this!

---

## Validation Checklist

After implementation, verify:

✓ `getFftAvgMethod.m` returns 'AlignAvg' tag for aligned method
✓ `calculateSNR.m` pre-allocates `allRunsFT` for aligned method
✓ `calculateSNR.m` calls `getRunStartType()` for aligned method
✓ `calculateSNR.m` applies phase rotation: `exp(-1i * 2*pi * k * (N/10) / N)`
✓ `calculateSNR.m` averages complex spectra before taking magnitude
✓ `groupAverageSNR.m` multiplies by √n (not divides)
✓ File names use correct tags (AlignAvg not MagAvg when using aligned)
✓ Adjusted maps have higher z-values than unadjusted (expected)

---

## Common Questions About the Code

**Q: Why use `exp(-1i * 2*pi * k * (N/10) / N)`?**
A: This is a complex exponential (Euler's formula) that rotates each frequency bin k by a phase of -2π/10. At k=N/10 (your target frequency), this gives a 90° rotation, which aligns the phase-shifted runs.

**Q: Why only rotate complex-first runs?**
A: Simple-first runs already align with the reference phase. Only complex-first (which are phase-shifted by half a period) need rotation.

**Q: Why average complex BEFORE taking magnitude?**
A: Because magnitudes always add, losing phase information. By averaging complex first, we preserve phase relationships that enable cancellation for opposed phases (achieving alignment).

**Q: Why multiply by √n, not divide?**
A: Averaging reduces standard error by √n. To restore the standard normal distribution, we scale up the values by √n. See mathematical reasoning above.

**Q: What if I use aligned method but my run order is different?**
A: The code assumes 5 complex-first, 4 simple-first. If your order is different, results may be compromised. Always verify your run order matches expectations!
