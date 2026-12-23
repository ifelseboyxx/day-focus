# Releasing `day-focus`

This runbook documents the release invariants, local signed packaging flow, automated CI release workflow, and GitHub Repository Rulesets for `day-focus`.

## Release Invariants

- **Single-segment SemVer tags**: Use `vX.Y.Z` or prerelease tags such as `vX.Y.Z-rc.N` (no `/` or `+` metadata).
- **Single changelog source**: Keep release notes in `CHANGELOG.md` under `## [X.Y.Z]` or `## [vX.Y.Z]` (Keep a Changelog format, zero pictographic emojis).
- **Bundle identifier**: `Scripts/package-app.sh` and `AppMetadata.bundleIdentifier` must use `com.ifelseboyxx.dayfocus`.
- **Zip asset for in-app updates**: Every release must include the `.zip` with `DayFocus.app` at its top level and the same version as the tag. Installed copies update from it, using the SHA-256 GitHub computes for each asset. The updater inside a published version cannot be fixed later, so test an update from the previous version before announcing a release.
- **Immutable public tags**: Never delete or force-move a published tag; fix forward with a new patch release.
- **No automatic commits or pushes**: Packaging and release scripts never run `git commit` or `git push`.

## Local Signed & Notarized Release Flow

For signed and Apple-notarized distribution outside CI:

1. Ensure `main` is synced and update `CHANGELOG.md` with the target version section.
2. Run the full verification gate:
   ```bash
   ./Scripts/verify.sh
   ```
3. Build, sign with Developer ID, notarize, staple, and package `.zip` + `.dmg`:
   ```bash
   DAY_FOCUS_VERSION=X.Y.Z ./Scripts/release.sh
   ```
   (`Scripts/release.sh` requires a `Developer ID Application` certificate in the login keychain and a stored `xcrun notarytool` profile via `NOTARY_PROFILE`.)

## Automated CI Release Flow

Pushing a `v*` tag triggers `.github/workflows/release.yml`:

1. **`gate` (`macos-15`)**: Validates SemVer tag format, checks `CHANGELOG.md` entry, verifies stable tags are reachable from `origin/main`, runs `./Scripts/verify.sh`, and executes `./Scripts/package-app.sh` and `./Scripts/build-dmg.sh` (using ad-hoc signing and headless DMG styling when Apple signing/notarization secrets are absent).
2. **`publish-release` (`ubuntu-latest`)**: Verifies the remote tag matches the gate-verified commit, extracts release notes from `CHANGELOG.md`, and idempotently creates or updates the GitHub Release with the `.dmg`, `.zip`, and `SHA256SUMS.txt`.

## Tagging Steps

```bash
git checkout main && git pull --ff-only origin main
git tag -a vX.Y.Z -m "vX.Y.Z"
git push origin vX.Y.Z
```

## GitHub Repository Rulesets Checklist

Configure under **Repository Settings -> Rules -> Rulesets**:

1. **`main` Branch Ruleset**:
   - Rules: `Restrict deletions`, `Block force pushes`, `Require a pull request before merging`, and `Require status checks to pass before merging` requiring `CI Gate` (which aggregates `Preflight (ubuntu-latest)` and conditional `Verify (macos-15)`).
2. **`v*` Tag Protection (Two-Ruleset Split)**:
   - Ruleset 1 (`Release Tag Immutability`, target `v*`): `Restrict updates`, `Restrict deletions`, `Block force pushes`, empty bypass list.
   - Ruleset 2 (`Release Tag Creation Gate`, target `v*`): `Restrict creations`, bypass restricted to `Repository admin`.
3. **Immutable Releases**:
   - Enable **Repository Settings -> General -> Releases -> Enable release immutability** to lock published tags and assets while allowing idempotent CI release-note updates.
