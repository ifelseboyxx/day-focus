#!/bin/zsh
# Flags spacing numbers off the 4 pt grid, and views nudged with offset or position.
# Usage: Scripts/grid-lint.sh [folder] (default: Sources/DayFocus)
# Allowed raw numbers: 0, 1, 2, and multiples of 4. Token files are excluded.
# Silence a justified hardware/optical exception with: // grid: ok <reason>
set -euo pipefail
dir=${1:-${0:A:h:h}/Sources/DayFocus}
find "$dir" -name '*.swift' \
  -not -name 'DrawerTheme.swift' \
  -not -name 'Grid.swift' \
  -not -name 'StatusDotPalette.swift' \
  -not -name 'DrawerSilhouetteShape.swift' \
  -not -name 'TopBezelGeometry.swift' \
  -print0 | xargs -0 perl -ne '
  BEGIN { $count = 0 }
  if (!/grid: ok/) {
    my @bad;
    while (/(?:\.padding\((?:\.\w+|\[[^\]]*\])?,?\s*|spacing:\s*|(?<![A-Za-z])(?:min|max|ideal)?(?:[Ww]idth|[Hh]eight):\s*|cornerRadius:\s*)(-?\d+(?:\.\d+)?)\b/g) {
      my $n = $1;
      push @bad, $n unless $n == 0 || $n == 1 || $n == 2 || ($n == int($n) && $n % 4 == 0);
    }
    push @bad, "offset" if /\.offset\(/;
    push @bad, "position" if /\.position\(/;
    if (@bad) { $count++; my $l = $_; $l =~ s/^\s+//; print "$ARGV:$.: off grid (", join(", ", @bad), "): $l"; }
  }
  close ARGV if eof;
  END { if ($count) { print "FAIL grid-lint: $count lines off the grid\n"; exit 1 } print "PASS grid-lint\n" }'
