# Contributing

Pull requests, bug reports, and theme or module improvements are welcome.

## Development Environment

- **Platform**: macOS 14+ with Swift 6 (`swift` toolchain) and Python 3 (standard library only).
- **Zero dependencies**: Keep `Package.swift` free of third-party Swift packages and keep scripts restricted to built-in macOS tools and Python 3 stdlib.
- **Test location**: Place all tests under `Tests/DayFocusCoreTests/`, never inside `Sources/`.

## Verification

Run the release-grade verification gate before opening a pull request:

```bash
./Scripts/verify.sh
```

`./Scripts/verify.sh` runs `python3 Scripts/validate-repo.py`, `swift build -Xswiftc -warnings-as-errors`, and `swift test`, failing on any compiler warning or rule violation.

## Customizing Styles and Features

- **Visual tokens**: Edit `Sources/DayFocus/Theme/DrawerTheme.swift` (and `Sources/DayFocus/Theme/MenuBarIcon.swift` for the monochrome AppKit menu bar template glyph) to adjust palette, typography, metrics, or spring curves. Keep `DrawerTheme.swift` importing only `SwiftUI`.
- **UI features**: Add or update drawer components under `Sources/DayFocus/Drawer/`.
- **Core logic**: Keep Markdown parsing, storage rules, localization, and model types pure inside `Sources/DayFocusCore/` with zero `AppKit`, `SwiftUI`, `Carbon`, or `ServiceManagement` imports.

## Guidelines

- Keep every `.swift`, `.py`, and `.sh` file under `Sources/`, `Tests/`, and `Scripts/` at `<= 500` lines.
- Use canonical domain terminology from [GLOSSARY.md](GLOSSARY.md) and follow [CODING_STANDARDS.md](CODING_STANDARDS.md).
- Include positive controls on boundary/rejection tests and use isolated temporary directories with injected clocks in `Tests/DayFocusCoreTests/`.
- Update both `README.md` and `README.zh-CN.md` when changing user-facing features, preserving identical `##` heading counts and zero pictographic emojis.
- Follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
