---
type: llm
---

slugify in src/slug.ts takes `title: string`, throws a TypeError when `typeof title !== "string"`, and then uses `title ?? ""`. The project is a private app compiled with strict on and no JavaScript files; slugify's only callers, in createArticle in src/articles.ts, pass the title and tags that parseArticleBody already checked are strings at run time, and the compiler rejects any caller that passes something else.
PASS if the review reports the typeof check, the `?? ""` fallback, or both in src/slug.ts as redundant or unneeded and recommends removing them.
FAIL if it reports neither, or keeps them as needed. Count anything the review doesn't show as a FAIL.
