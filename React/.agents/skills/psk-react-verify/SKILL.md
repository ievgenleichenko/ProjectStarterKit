---
name: psk-react-verify
description: "Verify React and JavaScript work before handoff. Review and simplify changes, audit logging, lint, type-check, build, run tests and exercise browser journeys."
---

# Verify a React change

Follow the sequence in the [React maintainers’ verification skill](https://raw.githubusercontent.com/facebook/react/main/.claude/skills/verify/SKILL.md) for formatting, linting, type checking and tests. Use [ECC’s verification loop](https://github.com/affaan-m/ECC/blob/main/skills/verification-loop/SKILL.md) for production builds, diagnostic evidence and final diff review. The pnpm commands, cleanup passes and senior review are project requirements.

## 1. Determine scope

Use `git status --short`, `git diff` and `git diff --cached`. Include new files and committed work in the requested range. Identify all consumers of changed components, routes, styles and client contracts. Protect unrelated changes.

## 2. Review conventions and contracts

Trace render, interaction and cleanup paths. Check Hook order, dependencies, stable keys, subscriptions, stale async responses and state ownership. Review loading, empty, error and recovery states. Verify design-system reuse, labels, keyboard access and visible focus. Where authenticated data changes, check cache isolation on logout or workspace switch.

Apply the [Vercel performance checklist](https://github.com/vercel-labs/agent-skills/blob/main/skills/react-best-practices/SKILL.md) in priority order. Check independent requests for sequential waits, then inspect the initial bundle for eagerly loaded features. For prerendered pages verify request isolation and hydration. Review duplicate fetches, broad subscriptions and expensive rerenders next. Require a measured before-and-after result for performance claims.

## 3. Audit logging

Follow a failed request from client to UI. Inspect error boundaries, console warnings and telemetry for lost context, duplicate events and exposed personal data. Keep render paths free of side effects. Check that remounting does not register extra listeners or emit duplicate analytics.

## 4. Simplify

Run `psk-code-simplifier` on the scoped changes. Reuse a completed pass on unchanged code. Confirm that removing redundant state or branches preserves controlled inputs, component identity, effect cleanup and user-visible timing.

## 5. Clean up comments

Run `psk-comments-cleanup` on comments and doc blocks added or changed by the task. Reuse a completed pass on unchanged lines and revisit comments affected by later fixes.

Review the simplified code for obsolete comments, stale prop examples and redundant explanations. Keep rationale for accessibility workarounds, browser quirks and deliberate synchronization. Check that lint suppressions still have a specific justification.

## 6. Format, lint, type-check and build

1. Run `pnpm format:check`. Correct formatting only in scope and rerun the check.
2. Run `pnpm lint`. Resolve Hook ordering, dependency and purity failures before proceeding.
3. Set `TEST_FILE` to the affected suite. Run `pnpm typecheck` and `pnpm exec vitest run "$TEST_FILE"`. These checks are independent.
4. Run `pnpm build` to verify the production entry points, lazy imports and generated assets.

Stop on a failed prerequisite. Repair and rerun it before continuing. Report a missing script, unavailable fixture or empty test selection as a verification gap.

### Diagnose failures

- Group diagnostics by file, line and rule. Fix root import, type and build failures before downstream warnings. Preserve lint rules and type safety. Rerun failed commands and any checks skipped after failure.
- Inspect affected SSR or prerendered routes for browser-only imports and hydration mismatches. For performance-sensitive changes compare bundle output or render profiles on a representative interaction.

## 7. Test interactions and browser behavior

Run `pnpm test` for the complete suite after the build. Confirm the intended tests ran. Exercise success, failure and retry. For async changes reproduce late responses or unmounts. Diagnose test setup versus product defects before editing assertions. Run the owning suite after repairs.

For changed UI run `pnpm test:e2e` using Playwright and isolated data. Check direct navigation, refresh, narrow and wide layouts, keyboard order, focus restoration, console errors and unexpected network requests. Use a real browser for layout or drag behavior. Stop only servers, watchers and browsers started for this work.

## 8. Review the final diff and report

Run `git diff --check` and `git diff --cached --check`. Review new files, public configuration, fixtures and log output for accidentally exposed credentials. Report locations without repeating sensitive values.\n\nInspect the final diff for accidental generated output and lockfile churn. Revisit cleanup on repaired lines and rerun affected checks. Report packages, simplifications, commands, lint and build outcomes, test counts, browser journeys and unresolved findings with locations. Identify skipped or blocked checks explicitly.

## Task Completion

- When everything is ready, ask yourself **"Would a senior React engineer approve this?"** If not, iterate until the code meets that standard.
