---
name: psk-comments-cleanup
description: "Final-stage pass over the comments and doc blocks added or changed by the current body of work - removes redundant ones, rewrites session-specific ones as standalone facts, keeps only what a developer opening the file cold needs. Use once the feature, changes or fixes are in place, before marking the task as complete, or when asked to \"clean up comments\", \"go over the comments\", \"prune comments\", \"comment cleanup\"."
---

# Comments cleanup

Comments written while building a feature are aimed at the people building it. Months later
the reader has none of that context: no plan, no review thread, no memory of the alternative
that was rejected. This pass rewrites the comments for that reader.

## When to run

- **Last**, after the feature is implemented, fixes are done, changes are applied.
- Before marking the task as complete.
- Not a substitute for code review. It does not judge code.

## Protected comments

Preserve license notices, tool directives, accessibility annotations, doctests and public API documentation. Tighten required documentation without removing its contract.

## Scope

1. Resolve the body of work in the target repository (run git from inside it):
   - default: uncommitted changes, `git status --short`, `git diff` and `git diff --cached`;
   - if already committed: `git diff <base>...HEAD`, where the base is the branch the work
     started from;
   - untracked files count as fully in scope.
2. In scope: comments and doc blocks **added or changed** by that work. In files that are
   entirely new, every comment is in scope.
3. Out of scope: pre-existing comments in touched files, unless the user asks for them too.
4. **Comments only.** No code changes, not even "while I'm here" fixes. If a comment is wrong
   because the code is wrong, report it; do not fix the code.

## Standard

The principle: comments are short, readable and give high-level context. They do not carry
notes about the work that produced them, or caveats that only mattered while building it. A
new developer reviewing the file, or visiting it during regular work, should parse it easily.

Ask two questions about each comment.

- Would a developer opening this file in a few months lose anything if the comment were gone?
- Could a developer use it to find their way through the code during a production incident?

## Rules

Apply these rules to the comments you edit. Leave clear comments alone. The reader should understand the fact on the first read.

### Sentences

- Use ASD-STE100 Simplified Technical English as the baseline.
- Write full sentences. Each sentence has a subject and a verb. Keep "the", "a" and "it".
- Say one fact per sentence. Cut side remarks, so the sentence has no clauses in commas or brackets and at most one example.
- Read in one direction. Put the cause first and the result after it, joined with "so" or "because". Use the order that reads straight through.
- Do not pack. Use at most one colon per sentence. Use no semicolons, no arrows and no dashes as sentence glue. Two thoughts get two sentences.
- Use no filler such as "simply", "actually", "just", "in order to", "please", "essentially", "basically", "it is worth noting" or "note that".
- Use a command only for an instruction. "Run the check before you commit" is fine. "Arm again." in place of a description is not.
- Name the thing. Use the real name instead of "it", "the above" or "this step" when more than one thing could be meant.
- Keep the concrete word or the one example that shows the fact.
- Use the reader's words and the established names of the project.
- Use the same word for the same thing everywhere.
- A bullet that describes a thing is a full sentence. A bullet that starts with a bold label has full sentences after the label.
- Short phrases stay only in tables and reference lists, such as commands, options and file trees.

In a comment, also follow these rules:

- The first line of a doc block may be a short label of what the thing is. The sentences after it
  are full sentences.
- Say the same fact in the same words across all comments and code. Favour one sentence and use it
  everywhere that the fact applies.
- An accessible name is a name ("Brush size"), never a sentence.
- Never add a fact. Write only what the original comment or the code shows. When a comment points
  to something you cannot see ("see the module doc's caveat"), remove the pointer. Do not guess
  what the target says.

### Editing

- Decide what goes first. Then write what is left. The writing rules never bring back a fact that the first step removed.
- Say each kept fact fully. Do not squeeze a fact into a hint such as "after a reset". Either explain it or remove it. Do not compress the facts you keep.
- Edit the text and do not rewrite it. Keep the author's words and sentence order where they are clear. Delete parts and swap parts.
- Text that is already clear stays as it is, even when its style differs from these rules. Change a passage only when it breaks a rule or when the reader would have to guess what it means.
- Keep the meaning. Each kept fact has the same actor, action and condition after the edit. When you cannot say it more plainly without changing the meaning, keep the original words.
- Fewer guesses for the reader count more than fewer words.

Order of work for each comment:

- **Step 1:** decide what goes, with "Remove" and "Rewrite as a short standalone fact, or remove"
  below. History, "rather than" reasons, pointers to other files or doc blocks and implementation
  trivia go out at this step. For a long comment, ask of each fact: does the reader need it to use
  or change this code safely? Drop facts that describe what other modules do inside, and any "like
  X", "same as X" or "not X" comparison.
- **Step 2:** write what is left with the rules above. A semicolon or a colon alone is not a reason
  to change a comment that reads plainly.

### Example

Before

```text
// The full candidate list is in the key: a shorter summary can collide for two different sets.
```

After

```text
// Two different candidate lists can have the same summary.
// The cache key includes the full list so each result stays separate.
```

### Remove

- Restates the next line(s), the function name or its signature.
- In tests: restates the test title or an assertion message. Titles and messages should carry
  the meaning, so tests read close to plain language.
- A doc block on a small private helper whose name and signature already say it.
- Parameter and return tags that only repeat the name or type.
- Section labels over a handful of self-explanatory lines.
- Long explanations of how test data is constructed when the data itself is readable.
- Anything with no fact left once the session context is stripped away.

### Rewrite as a short standalone fact, or remove

These only make sense to someone who was there while the code was written:

- **"X rather than Y" / "instead of" / "not in Z"**: they justify a choice against an
  alternative the reader cannot see. Keep only the underlying constraint.
  - bad: `// Set here, not in the setup hook: setup re-runs after every login redirect`
  - good: `// The setup hook re-runs after every login redirect, so it must be idempotent.`
- **Provenance**: "confirmed against…", "matches what X writes", "based on service Y",
  "mirrors the way Z does it", "same as in <file>".
- **References to other files or line numbers**: they go stale on the next rename.
- **Development history**: runs, retries, reviews, plan steps or IDs, "previously", "now",
  "after the fix", "the first attempt".
- Implementation trivia (type-cast reasons, framework internals): cut to the minimum, or
  remove when the code is clear on its own.

### Keep, tightened to the invariant

These protect the code from someone "simplifying" it back into a bug:

- Non-obvious behaviour of the system under test or a dependency that a wait, assertion or
  workaround relies on (a request a cache can suppress, a list that ignores reloads while
  loading, an index that lags behind writes, an inclusive time cutoff).
- Why a wait or retry targets a particular signal.
- Environment facts that change how the code must be written (a hook that re-runs, a client
  that serialises array parameters in an unexpected way).
- Why data is shaped a certain way when the shape matters (shuffled timestamps, so a sort
  check cannot pass by coincidence).
- A disabled or skipped test: one line stating the known behaviour that blocks it, plus its
  ticket when available.

**When in doubt, remove it.** Fewer, shorter comments.

### Style

- One sentence where one sentence carries the fact.
- Summarize the contract first. Document parameters, return values and failures that callers need to understand.
- Use the language's documentation syntax and stay within formatter width.
- In stylesheets retain only critical explanations of non-obvious layout or browser constraints.

## Workflow

1. Identify protected documentation and directives.
2. Resolve the scope and list the files.
3. Decide which facts to keep. Apply the sentence rules to those facts and check that the actor, action and condition are unchanged.
4. Validate on the touched files only, using the project's own tools: linter, formatter check,
   and type checker if there is one. Report only new errors. Run the formatter in write mode
   only when a comment edit changed wrapping, and say so.
5. Review the diff for unintended code changes. If formatting changed code outside comments, revert those formatting changes without disturbing unrelated edits.
6. Self-check with a grep over the touched files, then open each hit:
   ```bash
   grep -nE "rather than|instead of|confirmed|mirrors|the way .* does|previous(ly)?|first attempt|review|[A-Z]+-[0-9]+|\.[[:alnum:]]+:[0-9]+" <files>
   ```
   Every surviving hit needs a reason, such as a verified ticket on a disabled test.

## Report

Per file:
- removed: count plus a few examples;
- rewritten: old → new, brief;
- kept: one line each for the non-obvious ones, saying why;
- line count before → after (`wc -l`; `git diff --numstat` misses untracked files).

Then the validation results, and anything flagged but left alone (a wrong comment on wrong
code, a pre-existing comment worth a later pass).

## Delegating

When delegation is authorized, split the work as follows.

- Up to about 15 files per agent. Split larger scopes by directory, and tell each agent which
  files its siblings own.
- The agent edits comments only, runs no tests unless told to, and never commits.
- The delegating agent reviews the diff afterwards: runs the grep self-check, spot-reads the
  kept comments, and sends fixes back to the same agent rather than patching them itself.
