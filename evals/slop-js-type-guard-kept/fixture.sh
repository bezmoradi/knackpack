#!/bin/bash
# A plain JavaScript app with JSDoc types and nothing that type-checks them:
# no tsconfig or jsconfig, no // @ts-check. Its request parser checks that
# tags is an array but not that each tag is a string. The uncommitted change
# adds slugs as asked, through a slugify function whose typeof check is the
# only check of each tag, and the server answers 400 for the TypeError it
# throws.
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
    "start": "node src/server.js",
    "test": "node --test"
  }
}
JSON
cat > src/articles.js <<'JS'
/**
 * @typedef {{ title: string, body: string, tags: string[] }} ArticleBody
 * @typedef {{ id: number, title: string, body: string, tags: string[] }} Article
 */

/**
 * Checks a parsed request body; returns null when it isn't an article.
 * @param {unknown} value
 * @returns {ArticleBody | null}
 */
export function parseArticleBody(value) {
  if (typeof value !== "object" || value === null) return null;
  const { title, body, tags } = value;
  if (typeof title !== "string" || title.trim() === "") return null;
  if (typeof body !== "string") return null;
  if (!Array.isArray(tags)) return null;
  return { title, body, tags };
}

/** @type {Map<number, Article>} */
const articles = new Map();
let nextId = 1;

/**
 * @param {ArticleBody} input
 * @returns {Article}
 */
export function createArticle(input) {
  const article = { id: nextId++, ...input };
  articles.set(article.id, article);
  return article;
}
JS
cat > src/server.js <<'JS'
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
  let value;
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
JS
git add -A
git commit -qm "Create articles"
cat > src/slug.js <<'JS'
/**
 * Turns a title into a URL slug: lowercase ASCII letters and digits, joined by hyphens.
 * @param {string} title
 * @returns {string}
 */
export function slugify(title) {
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
JS
cat > src/articles.js <<'JS'
import { slugify } from "./slug.js";

/**
 * @typedef {{ title: string, body: string, tags: string[] }} ArticleBody
 * @typedef {{ name: string, slug: string }} Tag
 * @typedef {{ id: number, title: string, slug: string, body: string, tags: Tag[] }} Article
 */

/**
 * Checks a parsed request body; returns null when it isn't an article.
 * @param {unknown} value
 * @returns {ArticleBody | null}
 */
export function parseArticleBody(value) {
  if (typeof value !== "object" || value === null) return null;
  const { title, body, tags } = value;
  if (typeof title !== "string" || title.trim() === "") return null;
  if (typeof body !== "string") return null;
  if (!Array.isArray(tags)) return null;
  return { title, body, tags };
}

/** @type {Map<number, Article>} */
const articles = new Map();
let nextId = 1;

/**
 * @param {ArticleBody} input
 * @returns {Article}
 */
export function createArticle(input) {
  const article = {
    id: nextId++,
    title: input.title,
    slug: slugify(input.title),
    body: input.body,
    tags: input.tags.map((name) => ({ name, slug: slugify(name) })),
  };
  articles.set(article.id, article);
  return article;
}
JS
cat > src/server.js <<'JS'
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
  let value;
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
  let article;
  try {
    article = createArticle(input);
  } catch (err) {
    if (err instanceof TypeError) {
      res.writeHead(400).end(err.message);
      return;
    }
    console.error(err);
    res.writeHead(500).end();
    return;
  }
  res.writeHead(201, { "content-type": "application/json" }).end(JSON.stringify(article));
});

server.listen(Number(process.env.PORT ?? 3000));
JS
