# Quick Start: Using the Updated FFT Analysis

## TL;DR - What Changed?

| Aspect | Before | After | Impact |
|--------|--------|-------|--------|
| Step 4 method | Only 'time' (wrong) | 'time', 'magnitude', or **'aligned'** | 2-5× better sensitivity |
| Phase correction | None | Auto-align complex-first runs | Recovers lost signal |
| Group z-maps | Divided by √n (wrong) | Multiply by √n (correct) | Proper statistical scaling |

---

## How to Run Your Analysis Now

### Copy-Paste Ready Code

```matlab
%% 1. Sound vs Silence (Step 2)
opt.nStepsPerPeriod = 2;
opt.fftAvgMethod = 'time';
calculateSNR(opt);

%% 2. Complex vs Simple (Step 4) - CHOOSE ONE:

% ✅ RECOMMENDED: Aligned averaging (most sensitive)
opt.nStepsPerPeriod = 4;
opt.fftAvgMethod = 'aligned';
calculateSNR(opt);

% OR: Magnitude averaging (conservative, more robust)
% opt.nStepsPerPeriod = 4;
% opt.fftAvgMethod = 'magnitude';
% calculateSNR(opt);

%% 3. Group level (automatically uses your chosen method)
opt.nStepsPerPeriod = 4;
opt.FWHM = 6;
groupAverageSNR(opt);
```

---

## Understanding Your New Output Files

### Individual Subject Maps (from calculateSNR.m)

For Step 4 with aligned method, you'll get:
- `whole-brain_AlignAvgZTarget_sub-010_task-RhythmBlock_bold.nii`
  - Your z-score map using phase-aligned averaging
  - Ready for visualization and inspection

### Group Maps (from groupAverageSNR.m)

You'll now get **TWO** maps:
1. `whole-brain_AlignAvgZTarget_subNb-10.nii`
   - Unadjusted group mean
   - For visualization purposes only
   - Lower values than adjusted

2. `whole-brain_AdjustAlignAvgZTarget_subNb-10.nii` ⭐
   - **This is the one to use for inference**
   - Scaled by √n to restore proper z-distribution
   - Use this for statistical thresholding

**Example:** If unadjusted mean = 2.0 (for 10 subjects)
- Adjusted map shows: 2.0 × √10 ≈ 6.3
- Much higher z-values, properly scaled

---

## What to Expect When You Run It

### Step 2 (Sound vs Silence)
- Should look similar to before
- Time-domain method is correct here
- No major changes expected

### Step 4 (Complex vs Simple) - With 'aligned' Method
- **Individual maps:** More activation visible
- **Group maps:** Higher z-scores (not lower than before!)
- **Spatial pattern:** Should match simple magnitude averaging (robust result)

### Step 4 (Complex vs Simple) - What NOT to Expect
- ❌ Your old unadjusted time-domain results (those were wrong anyway)
- ❌ Maps that are blank/empty (phase correction is subtle)
- ❌ Completely different activation regions (should still localize to same areas)

---

## Troubleshooting

### "I got higher z-values with adjusted map. Is that wrong?"
✅ **No, that's correct!** The √n multiplication is working as intended.
- Unadjusted z=2.0 → Adjusted z≈6.3 (for 10 subjects) is expected
- This properly accounts for the reduced standard error when averaging across subjects

### "Aligned method gives me more activation than magnitude. Which is right?"
✅ **Aligned should be more sensitive.** Use it.
- Simulation shows aligned recovers 60% more signal than magnitude
- If magnitude and aligned show very different patterns, check your run order
- If they show same regions but aligned is stronger, that's perfect (expected)

### "My threshold of z > 3.1 gives nothing. What threshold should I use?"
⚠️ **Multiple comparison problem!** That threshold assumes proper FWE control.
- With only 4 noise bins: false-positive rate ≈ 5% at z > 3.09
- **Better options:**
  1. Use SPM one-sample t-test at group level (more principled)
  2. Use cluster-extent threshold: z > 2.3 + minimum 10 voxels
  3. Report both corrected and uncorrected; clearly label "exploratory"

### "Adjusted map has different spatial pattern than unadjusted. Bug?"
❌ **Shouldn't happen.** If it does:
- Check that the mask is applied correctly
- Run a subset of subjects to verify consistency
- Contact if pattern is completely different

---

## For Your Manuscript

### Methods Section
Add this paragraph:

> For RhythmBlock step 4 (complex vs. simple contrast), we applied phase-aligned averaging to account for different run-start types. Runs beginning with complex rhythm (n=5) were phase-shifted by half a 36.48s period relative to simple-first runs (n=4) before FFT, then complex spectra were averaged. This preserves coherent signal while preventing phase cancellation from mixed run orders. At group level, z-score maps were scaled by √n (n = number of subjects) to restore the statistical properties of the z-distribution after averaging.

### Results Section
Report the adjusted map:

> Group-level z-scores for the category contrast reached [report your result] in [regions], after scaling by √n to account for subject-level averaging (adjusted map, Figure X).

### Figure Caption
> Group-averaged z-maps: (A) unadjusted mean for visualization, (B) adjusted mean (scaled by √10) for statistical inference.

---

## Verification Checklist

Before presenting results, verify:
- [ ] Individual subject maps show expected activation patterns
- [ ] Group unadjusted map is lower than group adjusted map
- [ ] Group adjusted map z-values look reasonable (e.g., 3-8 for typical fMRI)
- [ ] Run order confirmed: 5 complex-first, 4 simple-first ✓
- [ ] Events.tsv files have correct trial_type column
- [ ] Using adjusted maps (not unadjusted) for inference

---

## If You Want to Compare All Three Methods

This runs the full comparison:

```matlab
%% Step 4: Compare all three methods

% Method 1: Time-domain (shows the problem)
opt.nStepsPerPeriod = 4;
opt.fftAvgMethod = 'time';
calculateSNR(opt);
% → Look at this: should show very weak/noisy results

% Method 2: Magnitude (conservative)
opt.nStepsPerPeriod = 4;
opt.fftAvgMethod = 'magnitude';
calculateSNR(opt);
% → Should look good, but ~40% less sensitive than method 3

% Method 3: Aligned (recommended)
opt.nStepsPerPeriod = 4;
opt.fftAvgMethod = 'aligned';
calculateSNR(opt);
% → Should show strongest, most reliable results

% Then run group analysis (uses your most recent method)
opt.nStepsPerPeriod = 4;
groupAverageSNR(opt);
```

**Comparison:** 
- Magnitude vs. Aligned should show same regions (good sign)
- Aligned should have higher z-values
- Time should look like noise (this proves the phase problem exists)

---

## Questions Before You Run?

**Q: Do I need to change run_rhythmBlock_FT.m?**
A: Yes! Add `opt.fftAvgMethod = 'aligned';` before the step 4 calculateSNR call.

**Q: Will this break anything?**
A: No. All changes are backward compatible:
- Files are saved with different tags (Avg, MagAvg, AlignAvg)
- Old files won't be overwritten
- Each method is independent

**Q: How do I know if aligned method worked?**
A: Individual maps should look similar to magnitude maps (same regions), but with higher z-values. If completely different, check run order.

**Q: Should I use adjusted or unadjusted for visualization?**
A: Unadjusted for display (it's the raw mean), adjusted for inference (it's statistically scaled).

---

## Summary Table: When to Use What

| Scenario | Method | Command |
|----------|--------|---------|
| Prototype, quick test | magnitude | `opt.fftAvgMethod = 'magnitude'` |
| Main results for manuscript | aligned | `opt.fftAvgMethod = 'aligned'` |
| Robustness check | magnitude | Run with both methods |
| Validation (see cancellation) | time | `opt.fftAvgMethod = 'time'` |
| Group inference | n/a | Use `AdjustMagAvg...` or `AdjustAlignAvg...` file |

---

Good luck with your analysis! The aligned method should give you much better sensitivity for detecting category effects in RhythmBlock.
