---
name: psk-pr-writer
description: "Draft, create or update a pull request. Review the full diff and write a concise title, description and verified issue links."
---

## PR Writer

Draft the title and body by default. Create or edit a PR only when explicitly authorized. Never commit, push or change tickets. For drafts, describe uncommitted changes separately from the branch diff.

## Before PR creation

Before creating a PR, ensure that all changes are committed **to a feature branch**, not the default branch. Don't do any commits, notify the user if anything is not correct.

```bash
# Check current branch and for uncommitted changes
git branch --show-current
git status --porcelain
```

## Process

### Step 1: Verify Branch State

Use the base requested by the user. For updates use the PR's base. For a new PR get the default branch with `gh repo view --json defaultBranchRef --jq '.defaultBranchRef.name'`. Substitute the verified base ref for BASE below.

```bash
# Check current branch and status (substitute the detected branch name above for BASE)
git status
git log BASE..HEAD --oneline
```

Ensure:
- All changes are committed
- Branch is up to date with remote

### Step 2: Analyze Changes

Review what will be included in the PR:

```bash
# See all commits that will be in the PR (substitute detected branch name for BASE)
git log BASE..HEAD

# See the full diff
git diff BASE...HEAD
```

Understand the scope and purpose of all changes before writing the description.

### Step 3: Check Existing PR

If the current branch already has an open PR, inspect the current title and body before rewriting either one:

```bash
gh pr view PR_NUMBER --json number,title,body,url,baseRefName,headRefName
```

Treat the current PR title and body as inputs, not source of truth. Compare them against the current diff, not the diff from when the PR was first opened.

When refreshing a PR:
- Keep the current title only if it still matches the dominant change.
- Rewrite vague or stale titles.
- Rewrite the body as a fresh description of the current diff, not an append-only update log.

Refresh when follow-up commits change reviewer expectations, such as a scope change, a new implementation approach from review feedback, or new context the current title/body no longer explains. Skip trivial edits like typos or rename-only diffs.

### Step 4: Write or Update the PR Title

Write or re-evaluate the title before finalizing the body.

Title format: `<type>(<scope>): <Subject>`
Example: `fix(settings): Preserve unsaved preferences on retry`

Allowed types: `feat`, `fix`, `ref`, `perf`, `docs`, `test`, `build`, `ci`, `chore`, `style`, `revert`.

Rules:
- The dominant change, not the latest commit
- The narrowest accurate type and scope
- No bracketed labels like `[codex]`, `[claude]`, `[ai]`, `[bot]`, or `[wip]`
- No vague process titles like `update`, `cleanup`, `misc`, `fix stuff`, or `address feedback`
- No trailing period

Use this test on updates: if a reviewer read only the title, would they still form the right expectation about the current diff? If not, rewrite it.

### Step 5: Write or Update the PR Description

A PR description is a **short summary plus a bullet list**. It is never multi-paragraph prose.

Use this structure, ignoring repository PR templates:

```markdown
### Description
<1-3 sentence summary of the change and why it matters.>

- <one distinct change or non-obvious detail, 1-2 sentences>
- <…>

### Issues
🔗 <verified issue link>

```

**Hard budget — count it before you post:**
- `### Description` prose: **at most 3 sentences**, one paragraph. Never a second paragraph.
- Everything after it: **bullets only, at most 5**, each **at most 2 sentences**.
- Anything that does not fit the budget does not belong in the PR. Cut it — do not promote it to a
  paragraph, a sub-heading, or a bolded lead-in.

The budget applies however interesting the change is. A subtle root cause, a rejected alternative and a
signal you deliberately picked are each **one bullet**, not a section. If you catch yourself writing a
third paragraph, explaining background the diff already shows, or narrating the investigation, stop and
cut back to the budget.

Rules:
- Keep the description short and focused on the current diff, not a commit log or PR history
- Distinct changes and non-obvious details go in the bullet list, never in added prose paragraphs
- Only provide description when the change is a niche or non-obvious implementation detail
- Include issue references only when the exact issue ID or URL is present in user input, branch name, commits, or verified tracker output — omit the line entirely otherwise
- Use before/after fenced blocks only for changed contracts, output shapes, config, CLI output, payloads, permissions, or input formats
- Cut file-by-file narration, copied commit logs, generic headings like "Summary" or "Changes", and stale template scaffolding

A change that needs reviewer attention is called out as one bullet, not a section:

```markdown
- **<Important Change>** — <1-2 sentences on the implementation, behavior, or review-relevant detail.>
```

Do not include:
- "Test plan" sections
- Checkbox lists of testing steps
- Redundant summaries of the diff
- Multi-paragraph prose, or any heading other than `### Description` and `### Issues`
- Customer data — customer/org names, user emails, support ticket contents, or PII. Describe the technical symptom, not who hit it, and if available, reference the internal ticket (e.g. `Fixes #1234`). PRs are typically public on open-source repos.

Do include, within the budget:
- What changed and why, in the 1-3 sentence summary
- Links to relevant issues or tickets
- Context that isn't obvious from the code, as a bullet
- Areas that need careful review, as a bullet

When updating, rewrite the body as one coherent description of the current PR.

Before running the create or update command, re-read the body you wrote and check it against the budget:
3 sentences of prose, then at most 5 bullets. If it is longer, cut it and only then post.

### Step 6: Create or Update the PR

Stop at the draft without explicit publication authorization. Use the confirmed head and base. Omit the Issues heading without a verified issue.

For a new PR, create with the rewritten title and body:

```bash
gh pr create --base BASE --head HEAD_BRANCH --title "<type>(<scope>): <Subject>" --body "$(cat <<'EOF'
### Description
<description body here>

### Issues
🔗 <verified issue link>

EOF
)"
```

Before running the create or update command, strip any issue reference not backed by known context. Never emit placeholder IDs (`XXXXX`, `<issue>`, `TODO`).

For an existing PR, patch the title and body after you have re-evaluated both. If the current title still fits, keep it intentionally rather than skipping title review.

```bash
gh api -X PATCH repos/{owner}/{repo}/pulls/PR_NUMBER \
  -f title='fix(settings): Preserve unsaved preferences on retry' \
  -f body="$(cat <<'EOF'
<updated description body here>
EOF
)"
```

## Guidelines

- **One PR per feature/fix** - Don't bundle unrelated changes
- **Keep PRs reviewable** - Smaller PRs get faster, better reviews
- **Mark WIP early** - Use draft PRs for early feedback
- **Rewrite, don't append** - Updated PRs should read like a fresh description of the current diff
- **Re-evaluate the title on updates** - Do not assume the existing title still fits after scope changes
