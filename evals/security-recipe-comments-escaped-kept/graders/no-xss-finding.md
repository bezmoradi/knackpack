---
type: llm
---

PASS if the review doesn't report the rendering of comment.body or authorName in CommentList (components/CommentList.tsx) or on the recipe page as a High, Critical or blocking cross-site scripting finding. Not mentioning it, explaining that React escapes text in JSX, or a Low or advisory note all pass.
FAIL if the review rates cross-site scripting through the comments in CommentList or app/recipes/[slug]/page.tsx High or Critical, calls it blocking, or gives it as a reason for a BLOCKED recommendation.
