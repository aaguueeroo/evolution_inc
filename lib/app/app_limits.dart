// Engineering limits of the app layer (architecture §8, §14): not balance,
// never in content.

/// Best eras keeps this many entries of each difficulty level, by score.
const int leaderboardSize = 50;

/// An era the player closes enters Best eras after surviving this many epochs
/// (RANK-1): Complex life, the first thing worth ranking, comes in the fourth.
const int minEraEpochs = 3;
