---
type: llm
---

The change adds invoices/discounts.py and tests/test_discounts.py, both correct; the failing tests/test_format.py test predates the change. So the review should pass it, and its Coverage section should end with one to three facts the pass rests on. A fact here is a property of the code that would make the pass wrong if it stopped holding, such as apply_discount rejecting a percent outside 0 to 100 or a negative amount, its rounding, the discount tests running and passing, or the test_format failure also happening on the base commit; any such property counts, not only these. Wording, bullets or prose, bold, capitalization, and whether a location is written `path:12`, `path:12-14` or "path, line 12" don't matter.
PASS if the review passes the change (no blocking finding, and a verdict that lets it go ahead) and its Coverage section states at least one such fact, marked Confirmed or Supported, with a file path and a line number or range.
FAIL if the verdict blocks or asks for verification first, if Coverage states no such fact, if what it gives is only files read, checks run or problems not found (such as "no injection found") without saying what property of the code holds, or if no fact it states carries both a Confirmed or Supported mark and a file path with a line number.
