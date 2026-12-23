---
name: psk-elixir-verify
description: "Verify Elixir and Phoenix work before handoff. Review and simplify the diff, audit logging, compile, lint, exercise ExUnit and run the app’s precommit checks."
---

## 1. Determine scope

Use `git status --short`, `git diff` and `git diff --cached`. Include new files and the requested commit range. Cover affected migrations, HEEx, assets and tests. Preserve unrelated edits.

## 2. Review conventions and contracts

Trace changed routes and events through plugs or live sessions, scope checks, contexts and queries. Verify that private context calls pass scope last. Check function-clause order, changeset errors, transaction rollback and whether callers handle each return shape. Inspect list paths for unbounded loads and per-row queries. For LiveView check new controls against the design system, form assigns and stable DOM IDs. For JSON endpoints check status, keys and error bodies against clients.

## 3. Audit logging

Trace one failed request or job through its layers. Check that unexpected failures, retries and abandoned work can be diagnosed without logging request bodies, tokens or personal fields. Use structured Logger metadata and Telemetry events for failures and timing. Avoid duplicating framework logs or emitting an event per row.

## 4. Simplify

Run `psk-code-simplifier` on the scoped changes. Reuse a completed pass on unchanged code. Check that simplified pipelines still preserve error tuples, query execution and process message order.

## 5. Clean up comments

Run `psk-comments-cleanup` on comments and doc blocks added or changed by the task. Reuse a completed pass on unchanged lines and revisit comments affected by later fixes.

Review the resulting diff. Keep public docs and specs consistent with return values and error cases. Retain reasoning about locks, idempotency or supervision. Remove stale edit history and commentary that repeats the code.

## 6. Build, lint and repair

- Run `mix format --check-formatted`, `mix compile --warnings-as-errors` and `mix precommit`. Fix every failure caused by the current change. Report unrelated pre-existing failures without changing them. Keep unrelated edits intact.
- Run `mix assets.build` for changes to frontend assets. Verify generated routes and rendered templates for changed UI.
- Record the file, line and diagnostic. Resolve root compilation failures before warnings and lint findings. Include affected callers when fixing regressions. Rerun failed steps and any downstream tasks the alias skipped.

## 7. Exercise behavior

Run focused cases with `mix test path/to/file_test.exs:LINE` and the owning suite with `mix test` unless already covered. For regressions read the assertion and implementation, reproduce with the reported seed, repair the cause and rerun the suite. Avoid timing sleeps or weakened assertions.

For changed authorization test a second owner and denied writes. For migrations exercise existing data, constraints and reversible rollback on a disposable database. For LiveView exercise validation and submit. For APIs verify the response contract. Check workers for termination and test isolation when affected.

## 8. Report

Recheck the final diff including generated files and lockfiles. Revisit simplification and comments on repairs and repeat affected checks. Report the app and environment, significant cleanup, commands, compiler and lint results, test counts, remaining findings with locations and any blocked checks. Stop temporary processes started for verification.

## Task Completion

- When everything is ready, ask yourself **"Would a senior Elixir engineer approve this?"** If not, iterate until the code meets that standard.
