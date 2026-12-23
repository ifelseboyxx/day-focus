# Glossary

## Language

These canonical terms govern English engineering documentation, issue specs, and tests. Localized user-facing docs (`README.zh-CN.md`) use natural Chinese equivalents while preserving fixed technical names such as `Big 3`, `Markdown`, and `Vault`.

**Top Bezel Strip**:
The collapsed, ambient top-edge pill anchored at the top center of the active display (flush within any physical camera housing with zero horizontal protrusion, dropping an under-notch bay when a **Violet Focus** task or due reminder is active), displaying **Status Dots** and active focus or due reminder summaries.
_Avoid_: Notch bar, mini pill, status bar strip

**Bezel Drawer**:
The expanded obsidian-black top-bezel floating `NSPanel` canvas containing **Big 3**, **Unified Inbox**, archive browsing, and capture input.
_Avoid_: Dropdown window, popup panel, side drawer

**Menu Bar Card**:
The **Bezel Drawer** shown as a free-standing rounded card right below the menu bar icon, used whenever that icon opened it. Hover, click, and the shortcut always open it from the top bezel.
_Avoid_: Popover, detached drawer, menu window

**Big 3**:
The ordered list of 0 to 3 daily top priorities rendered as cards at the top of the **Bezel Drawer** and persisted under `## Big 3` in **Daily Markdown**, without empty placeholder slots.
_Avoid_: Top 3, pinned goals, priority slots

**Violet Focus**:
The single active priority highlight mode on an incomplete **Big 3** item (`isFocused`), styled with luminous iris-violet accents inside the **Bezel Drawer** and surfaced in the collapsed **Top Bezel Strip**, persisted quietly in `settings.json` without cluttering **Daily Markdown**.
_Avoid_: Highlighted task, active pin, spotlight mode

**Status Dots**:
The live circular indicators rendered inside the **Top Bezel Strip** reflecting **Big 3** states (muted lavender for done, luminous iris violet for focusing, ring or dim for pending or empty).
_Avoid_: Traffic lights, progress LEDs, indicator dots

**Unified Inbox**:
The filterable chronological stream of Todos and Quick Notes (`All`, `Tasks`, `Notes`) below **Big 3** inside the **Bezel Drawer**, persisted under `## Tasks` and `## Notes` in **Daily Markdown**.
_Avoid_: Capture stream, task feed, scratchpad list

**Morning Whisper**:
The dismissible banner shown at the top of today's **Bezel Drawer** after a midnight rollover (when `midnightResetEnabled` is true) offering one-click carryover of yesterday's unfinished **Big 3** and Todos (`MorningCarryover`).
_Avoid_: Rollover banner, carryover prompt, yesterday modal

**Routine Template**:
A recurring daily task template stored in `<storagePath>/Routines/routines.md` (with optional `@HH:mm` reminder time) that auto-populates into today's Todos once per date key.
_Avoid_: Recurring rule, habit list, daily preset

**Daily Markdown**:
The plain-text `YYYY-MM-DD.md` single source of truth stored in `storagePath` (`~/Documents/DayFocus/` by default) that drives two-way sync between the app and external editors.
_Avoid_: Day log, journal file, scratch note

**Managed Line**:
A line in **Daily Markdown** or the **Routine Template** file that belongs to one item shown in DayFocus, together with the indented details under it. Every other line belongs to the user and is never changed.
_Avoid_: Owned line, app line, synced row

**Vault Marker**:
The unmodified Obsidian logo in the footer and settings (`VaultBadgeIcon`), shown only when `ObsidianVaultDetector` finds an enclosing `.obsidian` directory within ancestor folders of `storagePath`.
_Avoid_: Obsidian badge, folder indicator, sync icon

**Past-Day Cherry-Pick**:
Inspecting a historical `DayArchive` in the archive browser and copying a single **Big 3** item or **Unified Inbox** entry into today's active document (`syncArchivedBig3ToToday` / `syncArchivedInboxItemToToday`).
_Avoid_: History copy, archive import, backlog move
