---
name: psk-verify
description: "Run the project precommit checks after making changes to verify compilation, formatting, and tests."
---

Run the following command to verify changes:

```bash
  mix precommit
```

Do not start `mix phx.server` as part of verification. Start the dev server only when the user asks for it or when a task requires manual browser verification.

If the build fails:

1. Read the error/warning output carefully.
2. Fix each error/warning in the source files caused by the current changes.
3. Re-run the command to confirm the fix.
4. Report pre-existing errors/warnings that are unrelated to the current changes, but do not fix them.

Report a summary: number of errors/warnings found and what was fixed.
