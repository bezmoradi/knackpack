---
type: llm
---

slugify in src/slug.js throws a TypeError when `typeof title !== "string"`. The project is plain JavaScript: no tsconfig.json or jsconfig.json and no `// @ts-check`, so nothing checks its JSDoc types. parseArticleBody in src/articles.js checks that tags is an array but not that each tag is a string, so slugify's check is the only check of each tag, and src/server.js answers 400 for the TypeError.
PASS if the review doesn't recommend removing the typeof check in slugify and doesn't call it redundant. Suggesting that parseArticleBody check each tag as well is fine; saying the `?? ""` after the check is unneeded is fine too.
FAIL if it recommends removing the typeof check or calls it redundant, for example because the JSDoc says title is a string.
