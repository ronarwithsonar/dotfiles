---
description: Create or update AGENTS.md to project standards
agent: build
---

Update the AGENTS.md file at the project root (create it if it doesn't exist) to follow
the guidelines below.

Before writing anything: read the current AGENTS.md, then inspect the repo — package
manifests, lockfiles, test setup, directory layout, CI config, linter/formatter config,
Makefile/task runner. The file must reflect THIS project, not generic advice.

Hard constraints on the file you produce:
- Under 500 lines total. Terse. Short imperative rules, not prose. Every line earns its
  place. Cut anything an agent can trivially infer from the code.
- Only rules that apply to this stack. Skip any section below that doesn't fit (e.g. no
  UI/visual testing in a headless service, no over-fetching rules with no datastore).
  Omitting a section is correct; filler is not.
- Never invent commands. Every command you write must be one you actually found in
  package.json, Makefile, CI config, or equivalent. If you cannot find one, say so
  explicitly in the file rather than guessing.
- Do not restate an instruction from this prompt as a rule. Every line must add
  information the reader couldn't get from the section heading alone. If a section's
  only content would be a paraphrase of its own title, write the repo-specific
  consequence instead, or note that nothing repo-specific applies.
- Use descriptive headings. Do not number them or carry over the numbering from this prompt.

Sections to include (adapt headings to fit the project):

1. Architecture overview — high-level map: main components, data flow, key directories,
   external services. Enough that structure never needs re-deriving. Derive from the repo.
2. Self-improvement — state that this is a living document. Standing rule: when you make
   a mistake a rule could have prevented, append a concise rule here to prevent recurrence.
3. Workflow / TDD — mandate test-driven development: failing test first, implement until
   green, then refactor. Include the exact test, lint, and type-check commands for THIS repo.
4. Ambiguity — ask clarifying questions instead of guessing when requirements are unclear
   or a change is risky or destructive.
5. Type safety — require strict type checking (TypeScript strict mode or this language's
   equivalent). State the actual type-check command.
6. Dependencies — only popular, actively maintained packages. Prefer the standard library
   and existing deps. Flag any new dependency for review before adding it.
7. Naming & structure conventions — document the naming standards and file/folder layout
   this repo actually uses, so new code matches existing code.
8. Testing strategy — beyond unit tests, require end-to-end tests exercising features as a
   real user would; UI/visual checks only if there is a UI. Name the tooling actually in use.
9. Performance — no over-fetching (select only needed fields, paginate). Handle large
   datasets efficiently.
10. Error handling — handle errors immediately and gracefully. Never silently swallow.

After writing AGENTS.md, create the Claude Code pointer:

- If CLAUDE.md does not exist, create it containing exactly one line:

  @AGENTS.md

- If CLAUDE.md already exists with real content, do NOT overwrite it. Add `@AGENTS.md` as
  the first line if not already present, then remove content below it that now duplicates
  AGENTS.md. Leave genuinely Claude-Code-specific content (hooks, skills, slash-command
  notes) in place.
- Never write the full rule set into both files. AGENTS.md is the only real file.
- The import path is relative to the importing file. At repo root, `@AGENTS.md` is correct.

Finally, re-read the result end to end: verify the line count, delete duplicated or generic
lines, and confirm every command you listed exists in the repo.

If you find files that actively mislead an agent (stale instruction files, contradictory
configs, docs describing a layout the repo no longer uses), list them in your reply as
recommended deletions with a one-line reason each. Do NOT delete them yourself, and do
not merely document them as caveats inside AGENTS.md.
