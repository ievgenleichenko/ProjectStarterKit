---
name: psk-ecto
description: "Plan and implement Ecto schema changes, migrations, transactional writes and bounded queries. Use for constraint failures, N+1 queries and pagination regressions."
---

## 1. Map the data contract

Define the schema, changeset, database constraints and context API together. Assign ownership to the authenticated scope. Specify who supplies each field and which associations must exist after a successful operation.

Specify uniqueness scope, whitespace, case, null and archived-row semantics. Enforce uniqueness in the database. Map constraint violations to changeset errors on the field shown in the UI. An availability query alone cannot settle competing inserts.

## 2. Change the schema safely

- Generate migrations with `mix ecto.gen.migration descriptive_name` in the owning project. Review generated timestamps and previous versions. Avoid rewriting migrations already deployed.
- For populated tables, describe old and new readers and writers. Add compatible fields first, backfill in bounded restartable batches, verify missing or duplicate rows, then enforce constraints. Retire obsolete fields only when existing readers have moved.
- Check adapter-specific locking, index creation and transaction behavior. Identify potentially blocking operations and a recovery path. A rollback that drops newly captured values needs a data recovery plan.
- Keep migration logic independent of the future shape of application schemas. Exercise migrations on disposable data with realistic preexisting records.

## 3. Preserve scoped and atomic writes

Derive ownership from the authorized scope and keep it out of client-cast attributes. Map named unique, check and foreign key violations through changesets. Test real inserts for constraint handling. Return `{:ok, record}` or `{:error, changeset}` for validated single-record writes.

For dependent writes, use named `Ecto.Multi` steps in a transaction. Identify the error returned by each step. Verify that a failure in the second write leaves the first uncommitted. Keep external calls outside the transaction where possible. For durable notifications, use a transactional job or outbox.

## 4. Bound reads

Start with a scoped query. For paginated reads preserve the documented sort and identify a unique tie-breaker. If using keyset pagination, check that the cursor includes every ordering field and respects each sort direction. Page parent IDs before a many-side join can multiply rows. Preload only the associations read by the consumer.

Inspect generated SQL and application query counts with one parent and a larger set. Check whether repeated lookups come from authorization, mapping or template code. Compare representative plans before introducing indexes. Avoid executing a write merely to inspect its plan.

## 5. Verify and report

Test duplicate submission, malformed fields, cross-owner access, transaction failure and page boundaries with equal sort keys as applicable. Run focused DataCase tests and `psk-elixir-verify`. Report schema compatibility, rollback limitations, tests and measured query changes. State which performance or deployment assumptions remain unverified.
