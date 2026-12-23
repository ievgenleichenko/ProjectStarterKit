# ProjectStarterKit

This repository holds reusable project instructions, skills, specialist agents and Swift starter code. The root guide describes the kit. Write each platform’s `AGENTS.md` as standalone instructions for working in the application. Keep kit maintenance and distribution rules in this root guide. Write for a new project starting with an empty source tree. State the architecture, file layout, APIs, style, commands and completion criteria directly. Preserve source workflows, examples and review questions when transferring skills. Remove product names, private paths, vendor integrations and assumptions about neighboring code. Keep the kit self-contained.

## Choose packs

| Folder | Contents |
| --- | --- |
| Shared | Planning, code simplification, comment cleanup, read-only change review and PR writing |
| Elixir | Phoenix auth, Ecto, LiveView, refactoring, ExUnit and Mix verification |
| React | UI, typed API access, graph editing, testing and build verification |
| iOS | MVVM, refactoring, SwiftUI, Swift concurrency, networking, persistence, Swift Testing, Simulator interaction and Xcode verification |

## Assemble a project

Run from this directory. Choose a fresh output name and set `--target` to `codex`, `claude` or `both`. Omitting the option builds for both assistants.

```sh
python3 assemble.py web-kit Shared Elixir React
python3 assemble.py --target codex backend-kit Shared Elixir
python3 assemble.py --target claude mobile-kit Shared iOS
```

Shared contains skills and a read-only reviewer. A Shared-only build omits both instruction files. With a platform selected, Codex builds include `AGENTS.md`, `.agents/skills` and `.codex/agents`. Claude builds include a standalone `CLAUDE.md`, `.claude/skills` and `.claude/agents`. In a combined build, `CLAUDE.md` imports `AGENTS.md` so the instructions stay in sync.

The script combines instructions in argument order and includes the hidden assistant directories. It refuses existing output paths. For a new repository copy the contents including dotfiles. Use the pack’s platform rules from the first feature. For a mixed repository scope each stack's rules to its app. The assembler only exports assistant files.

## Code simplification and comment cleanup

Every export includes both cleanup skills from Shared. Include both when copying a platform pack manually.

| Task | Codex | Claude Code |
| --- | --- | --- |
| Simplify code while preserving behavior | `$psk-code-simplifier` | `/psk-code-simplifier` |
| Clean up comments and doc blocks only | `$psk-comments-cleanup` | `/psk-comments-cleanup` |

All verifiers run `psk-code-simplifier` followed by `psk-comments-cleanup` before building and testing. Reuse completed passes on unchanged files and revisit edits affected by later fixes.

## How both assistants work

- Each platform’s AGENTS.md supplies the application instructions. CLAUDE.md imports it. Skills live in .agents/skills/psk-*/SKILL.md. Each pack's .claude/skills points there by a relative symlink. The assembler emits physical copies for portable distribution. Edit the source and regenerate into a fresh folder when updating. Keep installed copies synchronized.
- Codex can invoke `$psk-pr-writer` and Claude Code can invoke `/psk-pr-writer` when Shared is installed. Run the verifier for each affected platform. Use `psk-elixir-verify` for Phoenix, `psk-react-verify` for React and `psk-ios-verify` for iOS. Optional agents/openai.yaml files only supply Codex display metadata.
- Specialist roles are paired by name under .codex/agents/*.toml and .claude/agents/*.md. They reference the same skills. Reviewers and the iOS architect have read-only settings. Editing roles inherit host permissions. Keep both role descriptions, instructions and restrictions aligned. The shared workflow rules do not override native approval policies. No global allowlist, hooks or external integrations are installed.
- When maintaining the kit, work in the relevant pack. Read its skills directly if working from the repository root. Keep skill names and folder names identical and prefixed with psk-. Check both exported trees after changes. Run `python3 check.py` with Python 3.11+ to validate every export mode. Use `python3 check.py --target claude` or `--target codex` to check a single mode. Use `--target both` to check only the combined export and its parity.

## Swift code

The [iOS architecture guide](iOS/.agents/skills/psk-ios-architecture/SKILL.md) includes an [account-list example](iOS/.agents/skills/psk-ios-architecture/references/module.md) with `Modules.shared` and `Services.shared` wiring and regression checks. Keep Swift starter code as directly copyable source files. Copy [Networking/Core](iOS/Networking/Core) including Protocols into the app target. See the [networking guide](iOS/Networking/README.md) for optional test target setup. Copy [Logger.swift](iOS/Logging/Logger.swift) into the app target. Local logging starts disabled. Enable it with `Logger.enableLogging(true)` and log non-sensitive messages with `Logger.log("Loaded", toCategory: "UI", as: .info)`. Copy [the SwiftLint configuration](iOS/.swiftlint.yml) to the project root and adjust source paths as needed.

Use [Modules.swift](iOS/Module/Modules.swift) for screen assembly and [Services.swift](iOS/Services/Services.swift) for service creation. [Module.swift](iOS/Module/Module.swift) pairs a view and its view model. Data contains validated strings, Extensions contains UIKit helpers, and `main.swift` is an example to adapt individually. Avoid importing the entire iOS directory into an app target.
