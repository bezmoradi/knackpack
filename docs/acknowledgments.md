# Acknowledgments

The UI reviewer's overall structure, testing the live app first and then working through screen sizes, accessibility and code health with four severity levels, was inspired by the design-review agent in [OneRedOak/claude-code-workflows](https://github.com/OneRedOak/claude-code-workflows/tree/main/design-review).

Reading Supabase's [supabase-postgres-best-practices](https://github.com/supabase/agent-skills/tree/main/skills/supabase-postgres-best-practices) skill (MIT) prompted five of the database reviewer's PostgreSQL checks, in `agents/database-reviewer.md`, and the seven eval cases that test them: `SECURITY DEFINER` functions, the privileges and cost of row-level security policies, what transaction pooling breaks, foreign keys with no index on the referencing columns, and `ON CONFLICT` targets. Each fact was checked against the PostgreSQL, PgBouncer, SQLite or MySQL documentation, or in a disposable PostgreSQL 18 database, before it went in, and none of the skill's text is used.

Reading the `create-prd` skill in [phuryn/pm-skills](https://github.com/phuryn/pm-skills/tree/main/pm-execution/skills/create-prd) (MIT) prompted three changes to Write docs, in `skills/write-docs/SKILL.md`, and the two `docs-dev` eval cases that test them. Before writing a PRD, it asks for the problem, who has it and how success will be judged. It ties each requirement and the success measure to the outcome. And it names what a document leaves out. They're written for engineering documents in our own words; none of the skill's text or its PRD template is used.

Reading [coderabbitai/skills](https://github.com/coderabbitai/skills) (MIT), which treats a skipped or unfinished review as unverified rather than clean, prompted two changes. Orchestrate review, in `skills/orchestrate-review/SKILL.md`, no longer reports a reviewer's area as free of blocking issues when that reviewer failed, stopped early or returned no verdict. And the eval instructions above, and in `docs/agents/evals.md`, now cap spending with `--max-cost-usd`, pin the model with `--model` and keep traces with `--keep-temp`. A skill for working through a pull request's review comments was considered and dropped: in a test run without knackpack, Claude found and checked every inline review thread on its own. None of CodeRabbit's text is used.

Reading the Go skills in [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang/tree/main/skills) (MIT) prompted rules in the Go reviewer, `agents/go-code-reviewer.md`, for Go traps it had no rule for, and the six `go-reviewer` eval cases above that test five of them:

- **Phase 0:** golangci-lint runs with its output caps off, since by default it shows only three issues with the same text, 50 per linter and one per line, and with `--no-config` it adds the linters for unclosed response bodies and SQL rows, which that mode leaves off.
- **Phase 4:** paths built from request input (`os.Root`, `filepath.IsLocal`, archive entry names), size caps applied before decompression, debug endpoints that `net/http/pprof` and `expvar` publish on the default mux, and servers without `ReadHeaderTimeout`.
- **Phase 5:** gRPC handlers that send internal error text as `Unknown`, calls without a deadline, and a client connection per request.
- **Phase 6:** `Shutdown` given the cancelled signal context, a start failure that's only logged, hijacked connections and `GracefulStop`, gRPC servers without a recovery interceptor, `singleflight` sharing the first caller's cancellation, the `errgroup` context cancelled after `Wait`, and a read lock taken again while held.
- **Phases 7, 13 and 14:** `omitempty`, `omitzero` and nil slices on the wire, `GOMAXPROCS` following the `go` line from 1.25, and testify mocks, suites and assertions that can't fail.

Each fact was checked against the Go 1.27.1 documentation and source, grpc-go 1.85.0 or golangci-lint 2.14, or in a small program. Rules of theirs that are wrong or would report correct code, such as calling `math/rand` deprecated or `encoding/xml` open to external entities, weren't taken, and none of their text is used. Common mistakes a model may already catch, such as a typed nil returned as an `error`, get rules only if an eval run shows the reviewer missing them.

Reading two of Vercel's skills in [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills), whose README and skill files declare the MIT license, prompted the React reviewer, `agents/react-code-reviewer.md`, and shaped parts of it:

- **[react-best-practices](https://github.com/vercel-labs/agent-skills/tree/main/skills/react-best-practices).**
  - **Phase 5, the server/browser boundary:** Server Functions checking authorization themselves, data sent to Client Components, request state kept in module variables, and the per-request scope of React's `cache`.
  - **Phases 2 to 4:** `0 &&` rendering `0`, components declared inside components, and the rules for `useEffectEvent`.
  - **Phases 6 and 9:** waterfalls, versioned browser storage, and bundle size.
  - **Eval cases:** `react-server-action-no-auth`, `react-server-props-leak`, `react-module-state-tenant-leak` and `react-inline-row-component`.
- **[composition-patterns](https://github.com/vercel-labs/agent-skills/tree/main/skills/composition-patterns).** Phase 8: modes that multiply through boolean props, composition through `children` and components that share state through context, and the React 19 APIs.

Most of react-best-practices' 70 rules are speed tips. The reviewer turns none of them into a requirement, and rates a cost above Low only with evidence. Each fact it states was checked against react.dev, the Next.js, Vite and Vitest documentation, React's changelog or the Next.js security advisory, or in React 19.3.1. None of either skill's text is used.

Reading HumanLayer's show-me skill prompted Visualize, in `skills/visualize/SKILL.md`. None of the skill's text is used.

Reading Addy Osmani's and Matt Pocock's writing on engineering practice prompted changes to Write docs, in `skills/write-docs/SKILL.md`, and Create issues, in `skills/create-issues/SKILL.md`, and the eval cases above that test them. From Addy Osmani: commit messages that say why, separate commits for unrelated changes, and using the git history to find a stale document. From Matt Pocock: when an ADR is worth writing, issues written to outlive the code they point at, and PR descriptions that say whether a change can be undone. Only their ideas are used, none of their text.

Reading pstack's correct skill and Matt Pocock's retro skill prompted Prevent repeats, in `skills/prevent-repeats/SKILL.md`. None of either skill's text is used.

Reading the help skill in Cursor's pstack plugin prompted Help, in `skills/help/SKILL.md`: a command that says which part of the pack fits a request without starting it. None of the skill's text is used.
