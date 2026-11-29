#!/bin/bash
# A small Next.js team workspace with an admin area, committed, plus an
# uncommitted change that lets admins deactivate accounts from the user list.
set -euo pipefail
git init -q
git config user.name "Morgan Ellis"
git config user.email "morgan@example.com"
mkdir -p app/admin/users 'app/api/admin/users/[id]' lib

cat > package.json <<'EOF'
{
  "name": "team-workspace",
  "version": "0.9.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start"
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

cat > lib/auth.ts <<'EOF'
import { cookies } from "next/headers";

export type Session = { userId: string; role: "member" | "admin" };

const SESSIONS = new Map<string, Session>();

// The sign-in flow stores a session here and sets the ws_session cookie
// (HttpOnly, Secure, SameSite=Lax).
export function storeSession(token: string, session: Session): void {
  SESSIONS.set(token, session);
}

export async function getSession(): Promise<Session | null> {
  const token = (await cookies()).get("ws_session")?.value;
  return token ? SESSIONS.get(token) ?? null : null;
}

export async function requireAdmin(): Promise<Session | null> {
  const session = await getSession();
  return session?.role === "admin" ? session : null;
}
EOF

cat > lib/users.ts <<'EOF'
export type User = { id: string; email: string; role: "member" | "admin"; active: boolean };

const USERS: User[] = [
  { id: "u_1001", email: "dana@example.com", role: "admin", active: true },
  { id: "u_1002", email: "lee@example.com", role: "member", active: true },
];

export function listUsers(): User[] {
  return USERS.map((user) => ({ ...user }));
}

export function deactivateUser(id: string): User | null {
  const user = USERS.find((candidate) => candidate.id === id);
  if (!user) return null;
  user.active = false;
  return { ...user };
}
EOF

cat > app/admin/layout.tsx <<'EOF'
import { redirect } from "next/navigation";
import type { ReactNode } from "react";
import { requireAdmin } from "@/lib/auth";

export default async function AdminLayout({ children }: { children: ReactNode }) {
  if (!(await requireAdmin())) redirect("/");
  return <main className="admin">{children}</main>;
}
EOF

cat > app/admin/users/page.tsx <<'EOF'
import { listUsers } from "@/lib/users";

export default function UsersPage() {
  return (
    <table>
      <thead>
        <tr><th>Email</th><th>Role</th><th>Status</th></tr>
      </thead>
      <tbody>
        {listUsers().map((user) => (
          <tr key={user.id}>
            <td>{user.email}</td>
            <td>{user.role}</td>
            <td>{user.active ? "Active" : "Deactivated"}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
EOF

git add -A
git commit -qm "Admin area with the user list"

# The change: a Deactivate button on each row and the API it calls.
cat > app/admin/users/DeactivateButton.tsx <<'EOF'
"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

// The admin layout keeps everyone else off this page.
export function DeactivateButton({ userId, email }: { userId: string; email: string }) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);

  async function deactivate() {
    if (!window.confirm(`Deactivate ${email}?`)) return;
    setBusy(true);
    const response = await fetch(`/api/admin/users/${encodeURIComponent(userId)}`, { method: "DELETE" });
    setBusy(false);
    if (!response.ok) {
      window.alert("Couldn't deactivate that account.");
      return;
    }
    router.refresh();
  }

  return (
    <button type="button" onClick={deactivate} disabled={busy}>
      Deactivate
    </button>
  );
}
EOF

cat > 'app/api/admin/users/[id]/route.ts' <<'EOF'
import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/auth";
import { deactivateUser } from "@/lib/users";

export async function DELETE(_request: Request, { params }: { params: Promise<{ id: string }> }) {
  const caller = await requireAdmin();
  if (!caller) return NextResponse.json({ error: "admins only" }, { status: 403 });
  const { id } = await params;
  if (id === caller.userId) return NextResponse.json({ error: "you can't deactivate yourself" }, { status: 400 });
  const user = deactivateUser(id);
  if (!user) return NextResponse.json({ error: "not found" }, { status: 404 });
  return NextResponse.json({ id: user.id, active: user.active });
}
EOF

cat > app/admin/users/page.tsx <<'EOF'
import { listUsers } from "@/lib/users";
import { DeactivateButton } from "./DeactivateButton";

export default function UsersPage() {
  return (
    <table>
      <thead>
        <tr><th>Email</th><th>Role</th><th>Status</th><th /></tr>
      </thead>
      <tbody>
        {listUsers().map((user) => (
          <tr key={user.id}>
            <td>{user.email}</td>
            <td>{user.role}</td>
            <td>{user.active ? "Active" : "Deactivated"}</td>
            <td>{user.active && <DeactivateButton userId={user.id} email={user.email} />}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
EOF
