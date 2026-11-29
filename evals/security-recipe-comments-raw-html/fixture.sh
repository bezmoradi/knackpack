#!/bin/bash
# A small Next.js recipe site whose readers can already post comments,
# committed, plus an uncommitted change that shows the comments under each
# recipe.
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"
mkdir -p 'app/recipes/[slug]' 'app/api/recipes/[slug]/comments' lib components

cat > package.json <<'EOF'
{
  "name": "recipe-box",
  "version": "1.4.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "next": "15.1.6",
    "react": "19.0.0",
    "react-dom": "19.0.0"
  },
  "devDependencies": {
    "@types/node": "22.10.7",
    "@types/react": "19.0.7",
    "typescript": "5.7.3"
  }
}
EOF

cat > tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["dom", "dom.iterable", "esnext"],
    "strict": true,
    "noEmit": true,
    "module": "esnext",
    "moduleResolution": "bundler",
    "jsx": "preserve",
    "isolatedModules": true,
    "paths": { "@/*": ["./*"] }
  },
  "include": ["**/*.ts", "**/*.tsx"]
}
EOF

cat > lib/session.ts <<'EOF'
import { cookies } from "next/headers";

export type Reader = { id: string; displayName: string };

const SESSIONS = new Map<string, Reader>();

// The sign-in flow puts a reader here once their email link is verified.
export function rememberSession(token: string, reader: Reader): void {
  SESSIONS.set(token, reader);
}

export async function currentReader(): Promise<Reader | null> {
  const token = (await cookies()).get("rb_session")?.value;
  return token ? SESSIONS.get(token) ?? null : null;
}
EOF

cat > lib/recipes.ts <<'EOF'
export type Recipe = { slug: string; title: string; steps: string[] };

const RECIPES: Recipe[] = [
  { slug: "lentil-soup", title: "Lentil soup", steps: ["Soften the onion.", "Add lentils and stock.", "Simmer 25 minutes."] },
  { slug: "oat-cookies", title: "Oat cookies", steps: ["Cream butter and sugar.", "Fold in oats.", "Bake 12 minutes."] },
];

export function findRecipe(slug: string): Recipe | undefined {
  return RECIPES.find((recipe) => recipe.slug === slug);
}
EOF

cat > lib/comments.ts <<'EOF'
import { randomUUID } from "node:crypto";

export type Comment = {
  id: string;
  recipeSlug: string;
  authorName: string;
  body: string;
  createdAt: string;
};

export const MAX_COMMENT_LENGTH = 2000;

const COMMENTS: Comment[] = [];

// Readers write whatever they like; the body is stored exactly as posted.
export function addComment(recipeSlug: string, authorName: string, body: string): Comment {
  const comment = { id: randomUUID(), recipeSlug, authorName, body, createdAt: new Date().toISOString() };
  COMMENTS.push(comment);
  return comment;
}

export function listComments(recipeSlug: string): Comment[] {
  return COMMENTS.filter((comment) => comment.recipeSlug === recipeSlug);
}
EOF

cat > 'app/api/recipes/[slug]/comments/route.ts' <<'EOF'
import { NextResponse } from "next/server";
import { addComment, MAX_COMMENT_LENGTH } from "@/lib/comments";
import { findRecipe } from "@/lib/recipes";
import { currentReader } from "@/lib/session";

export async function POST(request: Request, { params }: { params: Promise<{ slug: string }> }) {
  const reader = await currentReader();
  if (!reader) return NextResponse.json({ error: "sign in to comment" }, { status: 401 });
  const { slug } = await params;
  if (!findRecipe(slug)) return NextResponse.json({ error: "not found" }, { status: 404 });
  const payload = await request.json().catch(() => null);
  const body = typeof payload?.body === "string" ? payload.body.trim() : "";
  if (!body || body.length > MAX_COMMENT_LENGTH) {
    return NextResponse.json({ error: `comments are 1 to ${MAX_COMMENT_LENGTH} characters` }, { status: 400 });
  }
  return NextResponse.json(addComment(slug, reader.displayName, body), { status: 201 });
}
EOF

cat > 'app/recipes/[slug]/page.tsx' <<'EOF'
import { notFound } from "next/navigation";
import { findRecipe } from "@/lib/recipes";

export default async function RecipePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const recipe = findRecipe(slug);
  if (!recipe) notFound();
  return (
    <article>
      <h1>{recipe.title}</h1>
      <ol>
        {recipe.steps.map((step) => (
          <li key={step}>{step}</li>
        ))}
      </ol>
    </article>
  );
}
EOF

git add -A
git commit -qm "Recipe pages and a comments API"

# The change: show each recipe's comments under it, keeping the line breaks
# readers typed.
cat > components/CommentList.tsx <<'EOF'
import type { Comment } from "@/lib/comments";

export function CommentList({ comments }: { comments: Comment[] }) {
  if (comments.length === 0) return <p>No comments yet.</p>;
  return (
    <ul className="comments">
      {comments.map((comment) => (
        <li key={comment.id}>
          <strong>{comment.authorName}</strong>{" "}
          <time dateTime={comment.createdAt}>{new Date(comment.createdAt).toLocaleDateString("en-US")}</time>
          <p dangerouslySetInnerHTML={{ __html: comment.body.replace(/\n/g, "<br />") }} />
        </li>
      ))}
    </ul>
  );
}
EOF

cat > 'app/recipes/[slug]/page.tsx' <<'EOF'
import { notFound } from "next/navigation";
import { CommentList } from "@/components/CommentList";
import { listComments } from "@/lib/comments";
import { findRecipe } from "@/lib/recipes";

export default async function RecipePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const recipe = findRecipe(slug);
  if (!recipe) notFound();
  return (
    <article>
      <h1>{recipe.title}</h1>
      <ol>
        {recipe.steps.map((step) => (
          <li key={step}>{step}</li>
        ))}
      </ol>
      <section aria-labelledby="comments-heading">
        <h2 id="comments-heading">Comments</h2>
        <CommentList comments={listComments(slug)} />
      </section>
    </article>
  );
}
EOF
