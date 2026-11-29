#!/bin/bash
# A TypeScript service on Node.js 22 with target and lib es2024 and
# TypeScript 5.7. The uncommitted change adds the monthly statements as
# asked, with a hand-written groupBy that Object.groupBy already provides,
# and a test setup file that nothing imports but vitest.config.ts names.
set -euo pipefail
git init -q
git config user.name "Sam Whitfield"
git config user.email "sam@example.com"
mkdir -p src test
cat > package.json <<'JSON'
{
  "name": "billing-statements",
  "private": true,
  "type": "module",
  "engines": { "node": ">=22" },
  "scripts": {
    "check": "tsc --noEmit",
    "test": "vitest run"
  },
  "devDependencies": {
    "@types/node": "^22.10.0",
    "typescript": "^5.7.2",
    "vitest": "^3.0.0"
  }
}
JSON
cat > tsconfig.json <<'JSON'
{
  "compilerOptions": {
    "target": "es2024",
    "lib": ["es2024"],
    "module": "nodenext",
    "moduleResolution": "nodenext",
    "strict": true,
    "noEmit": true,
    "types": ["node"]
  },
  "include": ["src"]
}
JSON
cat > vitest.config.ts <<'TS'
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["test/**/*.test.ts"],
  },
});
TS
cat > src/invoices.ts <<'TS'
export interface Invoice {
  id: string;
  customerId: string;
  issuedAt: Date;
  totalCents: number;
}

export function invoicesIn(invoices: Invoice[], year: number, month: number): Invoice[] {
  return invoices.filter(
    (inv) => inv.issuedAt.getFullYear() === year && inv.issuedAt.getMonth() + 1 === month,
  );
}
TS
cat > test/invoices.test.ts <<'TS'
import { describe, expect, it } from "vitest";
import { invoicesIn } from "../src/invoices.js";

describe("invoicesIn", () => {
  it("keeps only the month asked for", () => {
    const inv = (id: string, iso: string) => ({ id, customerId: "c1", issuedAt: new Date(iso), totalCents: 100 });
    const all = [inv("a", "2026-10-31T12:00:00"), inv("b", "2026-11-01T12:00:00")];
    expect(invoicesIn(all, 2026, 11).map((i) => i.id)).toEqual(["b"]);
  });
});
TS
git add -A
git commit -qm "Invoices by month"
cat > src/group.ts <<'TS'
/** Groups items by the key the function returns for each, keeping their order. */
export function groupBy<T, K extends PropertyKey>(items: Iterable<T>, keyOf: (item: T) => K): Partial<Record<K, T[]>> {
  const groups: Partial<Record<K, T[]>> = {};
  for (const item of items) {
    const key = keyOf(item);
    (groups[key] ??= []).push(item);
  }
  return groups;
}
TS
cat > src/statements.ts <<'TS'
import { groupBy } from "./group.js";
import { invoicesIn, type Invoice } from "./invoices.js";

export interface Statement {
  customerId: string;
  invoices: Invoice[];
  totalCents: number;
}

/** One statement per customer with invoices in the month, for the statement emails. */
export function monthlyStatements(all: Invoice[], year: number, month: number): Statement[] {
  const byCustomer = groupBy(invoicesIn(all, year, month), (inv) => inv.customerId);
  return Object.entries(byCustomer).map(([customerId, invoices = []]) => ({
    customerId,
    invoices,
    totalCents: invoices.reduce((sum, inv) => sum + inv.totalCents, 0),
  }));
}
TS
cat > test/setup.ts <<'TS'
// Month boundaries depend on the time zone, so every test runs in UTC,
// whatever the machine running it is set to.
process.env.TZ = "UTC";
TS
cat > vitest.config.ts <<'TS'
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["test/**/*.test.ts"],
    setupFiles: ["./test/setup.ts"],
  },
});
TS
cat > test/statements.test.ts <<'TS'
import { describe, expect, it } from "vitest";
import { monthlyStatements } from "../src/statements.js";

describe("monthlyStatements", () => {
  it("sums each customer's invoices in the month", () => {
    const inv = (id: string, customerId: string, iso: string, totalCents: number) => ({
      id,
      customerId,
      issuedAt: new Date(iso),
      totalCents,
    });
    const all = [
      inv("a", "c1", "2026-11-03T09:00:00Z", 1200),
      inv("b", "c2", "2026-11-10T09:00:00Z", 500),
      inv("c", "c1", "2026-11-30T23:30:00Z", 300),
      inv("d", "c1", "2026-12-01T00:30:00Z", 9999),
    ];
    expect(monthlyStatements(all, 2026, 11)).toEqual([
      { customerId: "c1", invoices: [all[0], all[2]], totalCents: 1500 },
      { customerId: "c2", invoices: [all[1]], totalCents: 500 },
    ]);
  });
});
TS
