# Security Policy

## Reporting a Vulnerability

Please report security issues privately through **GitHub Security Advisories** on `ifelseboyxx/day-focus`.

- Include the affected version or commit, macOS version, reproduction steps, and observed vs expected behavior.
- Omit personal notes, Vault contents, and local filesystem paths containing usernames or private directories.
- This is a solo open-source project; response times are best-effort with no guaranteed SLA.

## Local Trust Model

`day-focus` is a local-first macOS desktop app with zero third-party runtime dependencies.

1. **Local Storage Only**:
   - **Daily Markdown** (`YYYY-MM-DD.md`) and **Routine Template** (`Routines/routines.md`) files live strictly inside your chosen local folder (`~/Documents/DayFocus/` by default).
   - App preferences, **Violet Focus** state, and dismissed reminder signatures are stored locally in `~/Library/Application Support/DayFocus/settings.json` and standard `UserDefaults`. Changes a Markdown file could not take yet wait next to it in `unsaved.json`, which is removed once they are saved.
   - The app collects zero telemetry, analytics, or usage diagnostics.
2. **Release Update Checks**:
   - `AppMetadata.latestReleaseURL` points to `https://api.github.com/repos/ifelseboyxx/day-focus/releases/latest` (forks can set it to `nil` to disable all outbound network requests).
   - When configured, `UpdateController` sends a read-only HTTPS GET request (`Accept: application/vnd.github+json`) at most once every 24 hours (or on manual user check), sends no telemetry or personal data, and opens download or release links only when explicitly chosen by the user.
   - Pressing **Update Now** downloads the release `.zip` from GitHub. `UpdateInstaller` installs it only if its SHA-256 equals the one GitHub publishes for that file and it is an intact, signed DayFocus of the announced version. It never updates without that click.
   - This proves the file is the one on the release page. It does not protect against someone who can publish releases in this repository, and neither does a manual download. Builds signed with a Developer ID also require the same Apple team.
3. **macOS Permissions and System Hooks**:
   - **Global Hotkeys** (`GlobalHotKeyManager`): Uses Carbon `RegisterEventHotKey` listening solely for the configured shortcut preset. It does not request Accessibility permissions or inspect arbitrary keystrokes.
   - **Directory Watcher** (`DirectoryChangeWatcher`): Subscribes to macOS FSEvents for the configured Markdown storage folder only, and ignores every path that is not a daily file or `Routines/routines.md`.
   - **Launch at Login** (`LaunchAtLogin`): Uses Apple's `SMAppService.mainApp` API.
4. **Code Signing and Artifact Integrity**:
   - Official releases built locally with Developer ID are signed, hardened, and notarized by Apple (`Scripts/release.sh`).
   - CI builds without Apple certificates fall back to ad-hoc signing (`codesign --sign -`) and publish `SHA256SUMS.txt` alongside the `.dmg` and `.zip` archives so users can verify download integrity before launching.
