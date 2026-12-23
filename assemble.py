"""Build a portable project overlay in a new directory."""
import argparse
from pathlib import Path
from shutil import copytree, copy2, ignore_patterns

ROOT = Path(__file__).resolve().parent
PACKS = ("Shared", "Elixir", "React", "iOS")
TARGETS = ("codex", "claude", "both")
VERIFY_SKILLS = ("psk-code-simplifier", "psk-comments-cleanup")


def copy_skill(source, output, folder):
    ignore = ignore_patterns("openai.yaml") if folder == ".claude/skills" else None
    copytree(source, output / folder / source.name, ignore=ignore)


def assemble(output, packs, target="both"):
    if target not in TARGETS:
        raise ValueError(f"Unknown target {target}")
    folders = []
    if target in ("codex", "both"):
        folders.extend((".agents/skills", ".codex/agents"))
    if target in ("claude", "both"):
        folders.extend((".claude/skills", ".claude/agents"))

    packs = tuple(dict.fromkeys(packs))
    output.mkdir()
    instructions = []
    for pack in packs:
        source = ROOT / pack
        if pack != "Shared":
            instructions.append((source / "AGENTS.md").read_text().strip())
        for folder in folders:
            directory = output / folder
            directory.mkdir(parents=True, exist_ok=True)
            origin = source / (".agents/skills" if folder == ".claude/skills" else folder)
            for entry in sorted(origin.glob("psk-*")):
                dest = directory / entry.name
                if dest.exists():
                    raise ValueError(f"Duplicate {entry.name} in {pack}")
                if entry.is_dir():
                    copy_skill(entry, output, folder)
                else:
                    copy2(entry, dest)
    # Platform-only installs need both cleanup steps without the rest of Shared.
    if "Shared" not in packs:
        for folder in folders:
            if folder.endswith("/skills"):
                for name in VERIFY_SKILLS:
                    copy_skill(ROOT / "Shared/.agents/skills" / name, output, folder)
    if not instructions:
        return
    guide = "\n\n".join(instructions) + "\n"
    if target in ("codex", "both"):
        (output / "AGENTS.md").write_text(guide)
    if target in ("claude", "both"):
        (output / "CLAUDE.md").write_text("@AGENTS.md\n" if target == "both" else guide)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=TARGETS, default="both",
                        help="Assistants to include (default: both)")
    parser.add_argument("output", type=Path, help="New directory under an existing parent")
    parser.add_argument("packs", choices=PACKS, nargs="+")
    args = parser.parse_intermixed_args()
    if args.output.exists() or args.output.is_symlink():
        parser.error("Choose a new directory to avoid overwriting existing files.")
    assemble(args.output, args.packs, args.target)
