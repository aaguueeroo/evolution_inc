// Exact-arithmetic helpers (architecture §10 D4, D5, D10).

/// Sum in ascending order of value, so the total never depends on which
/// species has the lower index (spec §7.2 #3). Two-term sums are exact in
/// either order, so short lists need no sort.
double sumAscending(Iterable<double> values) {
  final l = values.toList();
  if (l.length > 2) l.sort();
  var s = 0.0;
  for (final v in l) {
    s += v;
  }
  return s;
}

/// Integer ceiling division for durations (GENE-5, D10).
int ceilDiv(int a, int b) => (a + b - 1) ~/ b;

double clampDouble(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

int clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);
