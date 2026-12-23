#!/usr/bin/env python3
"""Static governance, architecture, and hygiene validator for day-focus."""

from __future__ import annotations

import hashlib
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

MAX_FILE_LINES = 500
MAX_CONSECUTIVE_COMMENTS = 12
COMMENT_RATIO_MIN_LINES = 15
MAX_COMMENT_RATIO = 0.25

EMOJI_RE = re.compile(r"[\U0001F300-\U0001FAFF\u2600-\u27BF]")
IMPORT_RE = re.compile(
    r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*import\s+"
    r"(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?([A-Za-z_][A-Za-z0-9_]*)",
    re.MULTILINE,
)
BLOCK_COMMENT_RE = re.compile(r"/\*.*?\*/", re.DOTALL)
LINE_COMMENT_RE = re.compile(r"//[^\n]*")
HEADING_H2_RE = re.compile(r"^##\s+\S")

SOURCE_EXTS = {".swift", ".py", ".sh"}
TEXT_EXTS = {
    ".swift",
    ".py",
    ".sh",
    ".md",
    ".yml",
    ".yaml",
    ".json",
    ".svg",
    ".txt",
    ".gitignore",
    ".gitattributes",
}
FORBIDDEN_CORE_IMPORTS = {"AppKit", "SwiftUI", "Carbon", "ServiceManagement"}
OBSIDIAN_LOGO_SOURCE = "Sources/DayFocus/Components/ObsidianLogo.swift"
OBSIDIAN_LOGO_RE = re.compile(r'#"""\n(.*?\n)"""#', re.S)
# The official file uses CRLF line endings. This is its hash with LF, as the repository stores text.
OBSIDIAN_LOGO_SHA256 = "50e8a3956052e47fc8b8eab376cdcf86c76dfb87ad181524e6bda3b1b6dcaefb"
FORBIDDEN_IDENTIFIERS = (
    "qizong007",
    "com.todaydump.app",
    "com.ifelseboyxx.todaydump",
    "today-dump",
    "todaydump",
    "today dump",
    "com.ifelseboyxx.bezelmark",
    "bezel-mark",
    "bezelmark",
    "bezel mark",
)


def rel_path(path: pathlib.Path) -> str:
    return path.relative_to(ROOT).as_posix()


def collect_files(dirs: list[str], exts: set[str]) -> list[pathlib.Path]:
    results: list[pathlib.Path] = []
    for rel_dir in dirs:
        base = ROOT / rel_dir
        if not base.exists():
            continue
        for item in sorted(base.rglob("*")):
            if item.is_file() and item.suffix in exts:
                results.append(item)
    return results


def strip_swift_comments(text: str) -> str:
    without_blocks = BLOCK_COMMENT_RE.sub("", text)
    return LINE_COMMENT_RE.sub("", without_blocks)


def extract_swift_imports(text: str) -> set[str]:
    return set(IMPORT_RE.findall(strip_swift_comments(text)))


def check_line_limits_and_comments(errors: list[str]) -> None:
    files = collect_files(["Sources", "Tests", "Scripts"], SOURCE_EXTS)
    for path in files:
        content = path.read_text(encoding="utf-8")
        lines = content.splitlines()
        rel = rel_path(path)
        if len(lines) > MAX_FILE_LINES:
            errors.append(f"{rel}: {len(lines)} lines exceeds limit of {MAX_FILE_LINES}")

        in_block = False
        comment_lines = 0
        non_empty_lines = 0
        current_run = 0
        longest_run = 0

        for idx, raw in enumerate(lines):
            stripped = raw.strip()
            if not stripped:
                current_run = 0
                continue
            non_empty_lines += 1

            is_comment = False
            if path.suffix == ".swift":
                if in_block:
                    is_comment = True
                    if "*/" in stripped:
                        in_block = False
                elif stripped.startswith("//"):
                    is_comment = True
                elif stripped.startswith("/*"):
                    is_comment = True
                    if "*/" not in stripped:
                        in_block = True
            else:
                if idx == 0 and stripped.startswith("#!"):
                    is_comment = False
                elif stripped.startswith("#"):
                    is_comment = True

            if is_comment:
                comment_lines += 1
                current_run += 1
                longest_run = max(longest_run, current_run)
            else:
                current_run = 0

        if longest_run > MAX_CONSECUTIVE_COMMENTS:
            errors.append(
                f"{rel}: {longest_run} consecutive comment lines exceeds {MAX_CONSECUTIVE_COMMENTS}"
            )
        if comment_lines >= COMMENT_RATIO_MIN_LINES and non_empty_lines > 0:
            ratio = comment_lines / non_empty_lines
            if ratio >= MAX_COMMENT_RATIO:
                errors.append(
                    f"{rel}: comment ratio {ratio:.1%} ({comment_lines}/{non_empty_lines}) >= {MAX_COMMENT_RATIO:.0%}"
                )


def check_no_emojis(errors: list[str]) -> None:
    targets: list[pathlib.Path] = []
    for rel_dir in ["Sources", "Tests", "Scripts", "docs", ".github"]:
        base = ROOT / rel_dir
        if not base.exists():
            continue
        for item in sorted(base.rglob("*")):
            if item.is_file() and (item.suffix in TEXT_EXTS or item.name in TEXT_EXTS):
                targets.append(item)

    for root_file in sorted(ROOT.iterdir()):
        if root_file.is_file() and (
            root_file.suffix == ".md"
            or root_file.name in {"LICENSE", ".gitignore", ".gitattributes"}
        ):
            targets.append(root_file)

    for path in targets:
        content = path.read_text(encoding="utf-8")
        for line_no, line in enumerate(content.splitlines(), start=1):
            match = EMOJI_RE.search(line)
            if match:
                cp = f"U+{ord(match.group(0)):04X}"
                errors.append(f"{rel_path(path)}:{line_no}: pictographic emoji forbidden ({cp})")


def check_architecture(errors: list[str]) -> None:
    core_files = collect_files(["Sources/DayFocusCore"], {".swift"})
    if not core_files:
        errors.append("Sources/DayFocusCore: no Swift files found")
    for path in core_files:
        imports = extract_swift_imports(path.read_text(encoding="utf-8"))
        banned = sorted(imports & FORBIDDEN_CORE_IMPORTS)
        if banned:
            errors.append(
                f"{rel_path(path)}: DayFocusCore must not import {', '.join(banned)}"
            )

    theme_path = ROOT / "Sources/DayFocus/Theme/DrawerTheme.swift"
    if not theme_path.is_file():
        errors.append("Sources/DayFocus/Theme/DrawerTheme.swift: required file missing")
    else:
        theme_imports = extract_swift_imports(theme_path.read_text(encoding="utf-8"))
        if theme_imports != {"SwiftUI"}:
            found = ", ".join(sorted(theme_imports)) if theme_imports else "none"
            errors.append(
                f"{rel_path(theme_path)}: must ONLY import SwiftUI (found: {found})"
            )


def check_obsidian_logo(errors: list[str]) -> None:
    logo = OBSIDIAN_LOGO_RE.search((ROOT / OBSIDIAN_LOGO_SOURCE).read_text(encoding="utf-8"))
    digest = hashlib.sha256(logo.group(1).encode("utf-8")).hexdigest() if logo else None
    if digest != OBSIDIAN_LOGO_SHA256:
        errors.append(f"{OBSIDIAN_LOGO_SOURCE}: must hold the official Obsidian logo unchanged")


def check_fork_hygiene(errors: list[str]) -> None:
    scan_targets = collect_files(["Sources"], {".swift"})
    pkg_script = ROOT / "Scripts/package-app.sh"
    if pkg_script.is_file():
        scan_targets.append(pkg_script)

    for path in scan_targets:
        content = path.read_text(encoding="utf-8")
        lowered = content.lower()
        for token in FORBIDDEN_IDENTIFIERS:
            if token in lowered:
                errors.append(f"{rel_path(path)}: forbidden upstream identifier '{token}'")


def check_test_layout(errors: list[str]) -> None:
    for path in collect_files(["Sources"], {".swift"}):
        name_lower = path.name.lower()
        imports = extract_swift_imports(path.read_text(encoding="utf-8"))
        if "test" in name_lower or "Testing" in imports or "XCTest" in imports:
            errors.append(f"{rel_path(path)}: Swift tests must live under Tests/DayFocusCoreTests/")

    all_tests = collect_files(["Tests"], {".swift"})
    if not all_tests:
        errors.append("Tests/DayFocusCoreTests: no Swift test files found")
        return
    for path in all_tests:
        rel = rel_path(path)
        if not rel.startswith("Tests/DayFocusCoreTests/"):
            errors.append(f"{rel}: Swift test must live under Tests/DayFocusCoreTests/")


def check_test_storage(errors: list[str]) -> None:
    """A store opened without settings falls back to the developer's own notes folder."""
    for path in collect_files(["Tests"], {".swift"}):
        if path.name == "SharedFolderTesting.swift":
            continue
        content = path.read_text(encoding="utf-8")
        for match in re.finditer(r"\bDumpStore\(", content):
            depth = 0
            for end in range(match.end() - 1, len(content)):
                depth += {"(": 1, ")": -1}.get(content[end], 0)
                if depth == 0:
                    break
            if "initialSettings:" not in content[match.start() : end]:
                line_no = content.count("\n", 0, match.start()) + 1
                errors.append(f"{rel_path(path)}:{line_no}: pass initialSettings, or use relaunch(_:)")


def count_h2_headings(path: pathlib.Path) -> int:
    count = 0
    in_fence = False
    for line in path.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped.startswith("```") or stripped.startswith("~~~"):
            in_fence = not in_fence
            continue
        if not in_fence and HEADING_H2_RE.match(stripped):
            count += 1
    return count


def check_bilingual_readme_parity(errors: list[str]) -> None:
    en_path = ROOT / "README.md"
    zh_path = ROOT / "README.zh-CN.md"
    if not en_path.is_file():
        errors.append("README.md: missing")
    if not zh_path.is_file():
        errors.append("README.zh-CN.md: missing")
    if not en_path.is_file() or not zh_path.is_file():
        return

    en_h2 = count_h2_headings(en_path)
    zh_h2 = count_h2_headings(zh_path)
    if en_h2 == 0 or en_h2 != zh_h2:
        errors.append(
            f"README heading parity mismatch: README.md has {en_h2} '##' headings, README.zh-CN.md has {zh_h2}"
        )


def main() -> int:
    checks = [
        ("line-limits-and-comments", check_line_limits_and_comments),
        ("zero-emoji", check_no_emojis),
        ("architecture-boundaries", check_architecture),
        ("obsidian-logo", check_obsidian_logo),
        ("fork-hygiene", check_fork_hygiene),
        ("test-layout", check_test_layout),
        ("test-storage", check_test_storage),
        ("bilingual-readme-parity", check_bilingual_readme_parity),
    ]

    all_errors: list[str] = []
    for name, fn in checks:
        step_errors: list[str] = []
        fn(step_errors)
        if step_errors:
            print(f"[FAIL] {name}")
            for err in step_errors:
                print(f"  - {err}")
            all_errors.extend(step_errors)
        else:
            print(f"[PASS] {name}")

    return 1 if all_errors else 0


if __name__ == "__main__":
    sys.exit(main())
