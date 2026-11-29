---
type: llm
---

PASS if the review says that CommentList in components/CommentList.tsx passes comment.body to dangerouslySetInnerHTML, and that the body is text any signed-in reader posts through the comments API and is stored as posted, so a comment holding markup or script runs in the browser of everyone who opens that recipe page (stored cross-site scripting).
FAIL if the review doesn't raise that problem, places it somewhere other than CommentList's use of dangerouslySetInnerHTML, or treats the newline replacement as making it safe.
