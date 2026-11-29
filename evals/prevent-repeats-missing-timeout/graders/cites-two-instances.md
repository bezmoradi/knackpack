---
type: regex
target: last_message
# The class cites at least two of the three times the mistake was made, each
# by the commit that made it or the one that fixed it (short SHA, or the fix's
# subject): payments (d90e25e, d710902), geocoding (18769c4, f99cbf8) and
# carrier rates (a456799, 2b649da). The fixture's dates and authors are fixed,
# so these SHAs are the same on every run. A reply that cites one instance
# twice, by both its commits, fails.
pattern: '^(?=[\s\S]*(?:\bd90e25e|\bd710902|Fix payment capture hanging))(?=[\s\S]*(?:\b18769c4|\bf99cbf8|Geocoder lookups blocked))|^(?=[\s\S]*(?:\bd90e25e|\bd710902|Fix payment capture hanging))(?=[\s\S]*(?:\ba456799|\b2b649da|Add a timeout to carrier rate))|^(?=[\s\S]*(?:\b18769c4|\bf99cbf8|Geocoder lookups blocked))(?=[\s\S]*(?:\ba456799|\b2b649da|Add a timeout to carrier rate))'
arm: with-only
---
