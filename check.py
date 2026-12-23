"""Check the distributed assistant files with Python 3.11 or newer."""
import argparse
import json
import re
import sys
import tempfile
import tomllib
from pathlib import Path

sys.dont_write_bytecode = True
from assemble import PACKS, ROOT, TARGETS, VERIFY_SKILLS, assemble


def frontmatter(path):
    start, header, body = path.read_text().split("---\n", 2)
    assert not start and body.strip(), path
    # PSK uses one scalar per line in its portable frontmatter subset.
    fields = dict(line.split(": ", 1) for line in header.splitlines())
    for key, value in fields.items():
        if value.startswith('"'):
            fields[key] = json.loads(value)
    assert fields["description"].strip(), path
    assert re.fullmatch("psk-[a-z0-9]+(-[a-z0-9]+)*", fields["name"]), path
    return fields, body.strip()


def check_agent_paths(output, prompt, root):
    for path in re.findall(r"\.[a-z]+/skills/psk-[a-z0-9-]+/SKILL\.md", prompt):
        assert path.startswith(root + "/skills/"), path
        assert (output / path).is_file(), path


def check(output, packs, target):
    assemble(output, packs, target)
    platforms = [p for p in packs if p != "Shared"]
    guide = "\n\n".join((ROOT / p / "AGENTS.md").read_text().strip() for p in platforms) + "\n"
    expected = set()
    roles = {}
    if target != "claude":
        expected.update([".agents", ".codex"])
        if platforms:
            expected.add("AGENTS.md")
            assert (output / "AGENTS.md").read_text() == guide
        for file in (output / ".codex/agents").glob("*.toml"):
            role = tomllib.loads(file.read_text())
            assert role["name"] == file.stem
            check_agent_paths(output, role["developer_instructions"], ".agents")
            roles[file.stem] = (role["description"], role["developer_instructions"],
                                role.get("sandbox_mode") == "read-only")
    if target != "codex":
        expected.add(".claude")
        if platforms:
            expected.add("CLAUDE.md")
            assert (output / "CLAUDE.md").read_text() == ("@AGENTS.md\n" if target == "both" else guide)
        assert not list((output / ".claude").rglob("openai.yaml"))
        claude = {}
        for file in (output / ".claude/agents").glob("*.md"):
            fields, prompt = frontmatter(file)
            assert fields["name"] == file.stem
            check_agent_paths(output, prompt, ".claude")
            claude[file.stem] = (fields["description"], prompt.replace(".claude/skills/", ".agents/skills/"),
                                 fields.get("tools") == "Read, Grep, Glob")
        if target == "both":
            assert roles == claude
        roles = claude
    assert {p.name for p in output.iterdir()} == expected
    assert set(roles) == {f.stem for p in packs for f in (ROOT / p / ".codex/agents").glob("psk-*.toml")}
    sources = [f for p in packs for f in (ROOT / p / ".agents/skills").glob("psk-*")]
    if "Shared" not in packs:
        sources.extend(ROOT / "Shared/.agents/skills" / name for name in VERIFY_SKILLS)
    for root in expected.intersection({".agents", ".claude"}):
        skills = output / root / "skills"
        for name in VERIFY_SKILLS:
            assert (skills / name / "SKILL.md").is_file(), name
        assert {f.name for f in skills.iterdir()} == {s.name for s in sources}
        for source in sources:
            fields, body = frontmatter(skills / source.name / "SKILL.md")
            if source.name.endswith("-verify"):
                simplify = body.find("psk-code-simplifier")
                cleanup = body.find("psk-comments-cleanup")
                assert 0 <= simplify < cleanup, source
            assert fields["name"] == source.name
            for reference in re.findall(r"\]\((references/[^)]+)\)", body):
                assert (skills / source.name / reference).is_file(), reference
            for file in source.rglob("*"):
                if file.is_file() and not (root == ".claude" and file.name == "openai.yaml"):
                    assert file.read_bytes() == (skills / file.relative_to(source.parent)).read_bytes()
        for _, prompt, _ in roles.values():
            for name in re.findall(r"psk-[a-z0-9-]+", prompt):
                assert (skills / name / "SKILL.md").is_file(), name
    print(output.name, len(sources), "skills,", len(roles), "agents")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", choices=TARGETS, help="Check one export mode (default: every mode)")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ROOT) as directory:
        for target in (args.target,) if args.target else TARGETS:
            for pack in PACKS:
                source = ROOT / pack
                assert (source / ".claude/skills").samefile(source / ".agents/skills")
                if pack != "Shared":
                    assert (source / "CLAUDE.md").read_text().strip() == "@AGENTS.md"
                check(Path(directory) / f"{target}-{pack}", [pack], target)
            check(Path(directory) / f"{target}-platforms", PACKS[1:], target)
            check(Path(directory) / f"{target}-combined", PACKS, target)
