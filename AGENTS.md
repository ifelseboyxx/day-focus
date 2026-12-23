# AGENTS.md

Guidelines for agents working in the `day-focus` repository.

## Project invariants

- **Zero external dependencies**: Keep `Package.swift` free of third-party Swift package dependencies, keep `Scripts/validate-repo.py` restricted to the Python 3 standard library, and rely only on built-in macOS frameworks (`Foundation`, `Observation`, `CryptoKit`, `Security`, `AppKit`, `SwiftUI`, `Carbon`, `ServiceManagement`).
- **Verification gate**: After changing code, scripts, manifests, or docs, run `./Scripts/verify.sh` and confirm zero errors and zero warnings across `Scripts/validate-repo.py`, `swift build -Xswiftc -warnings-as-errors`, and `swift test`.
- **Module boundaries**:
  - `Sources/DayFocusCore/` must never import `AppKit`, `SwiftUI`, `Carbon`, or `ServiceManagement`.
  - `Sources/DayFocus/Theme/DrawerTheme.swift` must only import `SwiftUI`.
- **Maintainability bounds**: Keep every `.swift`, `.py`, and `.sh` file under `Sources/`, `Tests/`, and `Scripts/` at `<= 500` lines, keep consecutive comment runs `<= 12` lines, and keep comment ratio `< 25%` on files with `>= 15` comment lines.
- **Zero pictographic emojis**: Never place pictographic emojis anywhere in `Sources/`, `Tests/`, `Scripts/`, `docs/`, `.github/`, or root Markdown and config files.
- **Test layout**: Place all Swift tests under `Tests/DayFocusCoreTests/`, never inside `Sources/`.
- **Bilingual doc parity**: Keep `README.md` and `README.zh-CN.md` aligned with the exact same number of `##` headings.
- **Obsidian logo**: Keep the SVG in `Sources/DayFocus/Components/ObsidianLogo.swift` identical to the official file apart from line endings, never recolor or redraw it, and show it only when a Vault is detected. Obsidian's [brand guidelines](https://obsidian.md/brand) require this and ask for contact before commercial use.
- **Fork hygiene**: Keep `Sources/` and `Scripts/package-app.sh` free of `qizong007`, `com.todaydump.app`, `com.ifelseboyxx.todaydump`, `today-dump`, `todaydump`, `today dump`, `com.ifelseboyxx.bezelmark`, `bezel-mark`, `bezelmark`, and `bezel mark`.
- **Git hygiene**: Never run `git commit` or `git push` without explicit user authorization; leave edits in the working tree for review.

## References

- **Swift 6 concurrency, persistence, and test standards**: [CODING_STANDARDS.md](CODING_STANDARDS.md)
- **Canonical domain terminology**: [GLOSSARY.md](GLOSSARY.md)
- **Layering, storage flow, and concurrency architecture**: [docs/architecture.md](docs/architecture.md)
- **Releasing, signing, and branch rulesets**: [RELEASING.md](RELEASING.md)
- **Local trust model and vulnerability reporting**: [SECURITY.md](SECURITY.md)
- **Contribution workflow**: [CONTRIBUTING.md](CONTRIBUTING.md)
- **Domain modeling and ADR discipline**: [docs/agents/domain.md](docs/agents/domain.md)
- **Specs and local tickets** (`.scratch/<feature-slug>/`, gitignored): [docs/agents/issue-tracker.md](docs/agents/issue-tracker.md)
- **Ticket `Status:` triage vocabulary**: [docs/agents/triage-labels.md](docs/agents/triage-labels.md)
