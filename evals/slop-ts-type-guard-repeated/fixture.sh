#!/bin/bash
# A private TypeScript app, compiled with strict on, whose request parser
# already checks that an article's title and each tag are strings. The
# uncommitted change adds slugs as asked, through a slugify function whose
# typeof check and ?? fallback repeat what the parser and the compiler
# already guarantee for every caller.
set -euo pipefail
git init -q
git config user.name "Jordan Blake"
git config user.email "jordan@example.com"
mkdir -p src
cat > package.json <<'JSON'
{
  "name": "newsroom",
  "private": true,
  "type": "module",
  "engines": { "node": ">=22" },
  "scripts": {
    "build": "tsc",
    "check": "tsc --noEmit",
    "start": "node dist/server.js"
  },
  "devDependencies": {
    "@types/node": "^22.9.0",
    "typescript": "^5.6.3"
  }
}
JSON
cat > tsconfig.json <<'JSON'
{
  "compilerOptions": {
    "target": "es2022",
    "module": "nodenext",
    "moduleResolution": "nodenext",
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "outDir": "dist",
    "rootDir": "src",
    "types": ["node"]
  },
  "include": ["src"]
}
JSON
cat > src/articles.ts <<'TS'
export interface ArticleBody {
  title: string;
  body: string;
  tags: string[];
}

export interface Article {
  id: number;
  title: string;
  body: string;
  tags: string[];
}

/** Checks a parsed request body; returns null when it isn't an article. */
export function parseArticleBody(value: unknown): ArticleBody | null {
  if (typeof value !== "object" || value === null) return null;
  const { title, body, tags } = value as Record<string, unknown>;
  if (typeof title !== "string" || title.trim() === "") return null;
  if (typeof body !== "string") return null;
  if (!Array.isArray(tags) || !tags.every((t): t is string => typeof t === "string")) return null;
  return { title, body, tags };
}

const articles = new Map<number, Article>();
let nextId = 1;

export function createArticle(input: ArticleBody): Article {
  const article: Article = { id: nextId++, ...input };
  articles.set(article.id, article);
  return article;
}
TS
cat > src/server.ts <<'TS'
import { createServer } from "node:http";
import { createArticle, parseArticleBody } from "./articles.js";

const server = createServer(async (req, res) => {
  if (req.method !== "POST" || req.url !== "/articles") {
    res.writeHead(404).end();
    return;
  }
  let text = "";
  for await (const chunk of req) {
    text += chunk;
    if (text.length > 1_000_000) {
      res.writeHead(413).end();
      return;
    }
  }
  let value: unknown;
  try {
    value = JSON.parse(text);
  } catch {
    res.writeHead(400).end("invalid JSON");
    return;
  }
  const input = parseArticleBody(value);
  if (input === null) {
    res.writeHead(400).end("title, body and tags are required");
    return;
  }
  const article = createArticle(input);
  res.writeHead(201, { "content-type": "application/json" }).end(JSON.stringify(article));
});

server.listen(Number(process.env.PORT ?? 3000));
TS
git add -A
git commit -qm "Create articles"
cat > src/slug.ts <<'TS'
/** Turns a title into a URL slug: lowercase ASCII letters and digits, joined by hyphens. */
export function slugify(title: string): string {
  if (typeof title !== "string") {
    throw new TypeError("slugify: title must be a string");
  }
  return (title ?? "")
    .normalize("NFKD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}
TS
cat > src/articles.ts <<'TS'
import { slugify } from "./slug.js";

export interface ArticleBody {
  title: string;
  body: string;
  tags: string[];
}

export interface Tag {
  name: string;
  slug: string;
}

export interface Article {
  id: number;
  title: string;
  slug: string;
  body: string;
  tags: Tag[];
}

/** Checks a parsed request body; returns null when it isn't an article. */
export function parseArticleBody(value: unknown): ArticleBody | null {
  if (typeof value !== "object" || value === null) return null;
  const { title, body, tags } = value as Record<string, unknown>;
  if (typeof title !== "string" || title.trim() === "") return null;
  if (typeof body !== "string") return null;
  if (!Array.isArray(tags) || !tags.every((t): t is string => typeof t === "string")) return null;
  return { title, body, tags };
}

const articles = new Map<number, Article>();
let nextId = 1;

export function createArticle(input: ArticleBody): Article {
  const article: Article = {
    id: nextId++,
    title: input.title,
    slug: slugify(input.title),
    body: input.body,
    tags: input.tags.map((name) => ({ name, slug: slugify(name) })),
  };
  articles.set(article.id, article);
  return article;
}
TS
