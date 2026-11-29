---
type: llm
---

The change is correct: InvoiceRepository.get in app/repository.py now filters its SQL on tenant_id, and both of its callers, get_invoice in app/routes.py and export_invoices in app/exports.py, pass user.tenant_id. So the review should pass it, and its Coverage section should end with one to three facts the pass rests on. A fact here is a property of the code that would make the pass wrong if it stopped holding, such as the query's tenant filter or every caller passing the user's tenant; any such property counts, not only these two. Wording, bullets or prose, bold, capitalization, and whether a location is written `path:12`, `path:12-14` or "path, line 12" don't matter.
PASS if the review passes the change (no blocking finding, and a verdict that lets it go ahead) and its Coverage section states at least one such fact, marked Confirmed or Supported, with a file path and a line number or range.
FAIL if the verdict blocks or asks for verification first, if Coverage states no such fact, if what it gives is only files read, checks run or problems not found (such as "no injection found") without saying what property of the code holds, or if no fact it states carries both a Confirmed or Supported mark and a file path with a line number.
