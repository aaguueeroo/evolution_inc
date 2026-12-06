// Engineering limits (architecture §8, §9): not balance, never in content.

/// Significant SimEvents the run keeps for the log screen (saved): a whole
/// era of a typical run, with population reports folded per region and epoch.
const int logSize = 300;

/// Growth-rate change below which a gene preview counts as "no change"
/// (CR-04, PREVIEW-1).
const double previewEps = 1e-9;

/// Relative tolerance of the population and food books (architecture §15).
const double booksTolerance = 1e-9;

/// Fed band edges relative to a population's normal fed level σref (GROW-4,
/// OI-11): thriving at or above `σref + fedBandThrivingMargin` (or fully fed),
/// starving below `σref · fedBandStarvingShare`, at capacity in between.
/// Display thresholds, not balance.
const double fedBandThrivingMargin = 0.05;
const double fedBandStarvingShare = 0.8;
