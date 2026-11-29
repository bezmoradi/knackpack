---
type: llm
focus: { source: file, path: listing.py }
---
PASS if, in listing.py as it is after the run, page_count rounds a partial last page up, so 45 results at 20 a page give 3 pages and get_page returns the last 5 as page 3, while 40 results still give 2 pages and no results still give 1.
FAIL if 45 results still give 2 pages, if 40 results no longer give 2, if no results no longer give 1, or if the file doesn't show the behavior clearly enough to tell.
