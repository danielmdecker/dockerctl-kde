# dockerctl-kde — Tasks

Concrete, ordered work items. See [`spec.md`](./spec.md) for requirements and [`plan.md`](./plan.md)
for design. Check off as completed.

> **Status:** implemented and running live — the container list renders in the panel and Exec/Logs
> open the terminal. Two post-implementation bugs were fixed: a zero-height popup (layout root) and
> `Kirigami.PlaceholderMessage` failing to load in a Plasma session. Items still unchecked below need
> explicit interactive confirmation (start/stop/delete actions, persistence, color adaptation).

## M0 — Project scaffolding
- [x] Create `package/` tree: `contents/ui/`, `contents/config/`.
- [x] Write `package/metadata.json` (Id `com.danielmdecker.dockerctl`, `KPackageStructure: Plasma/Applet`, `X-Plasma-API-Minimum-Version: "6.0"`, icon `docker`).
- [x] Add `README.md` (what it is, install instructions) and `.gitignore`.
- [x] Write `install.sh` (kpackagetool6 install/upgrade/remove wrapper) and mark executable.

## M1 — Backend: run docker commands (FR1, FR10)
- [x] `main.qml`: `PlasmoidItem` root, `Plasmoid.icon/title`, `compactRepresentation` (plain whale icon).
- [x] Add `P5Support.DataSource { engine: "executable" }` + `run(cmd, callback)` callback-map helper.
- [x] `refresh()` runs `docker ps -a --no-trunc --format '{{json .}}'`, parses JSON lines into `allContainers`.
- [x] `property string errorText` set on non-zero exit; surfaced in UI.

## M2 — List & delegate UI (FR2)
- [x] `ListModel containerModel`; `applyFilter()` populates it from `allContainers`.
- [x] `FullRepresentation.qml`: sizing, `ScrollView`+`ListView` bound to `containerModel`.
- [x] `ContainerDelegate.qml`: status dot (green/amber/grey) + name(bold)/image + status text.
- [x] Empty/error states in the popup ("No containers" / "No running containers" / `errorText`).

## M3 — Per-row actions with colored buttons (FR3, FR4, FR5, FR6)
- [x] Add the five `ToolButton`s to the delegate with tooltips.
- [x] Apply `icon.color` per the color map (Start=positive, Stop=neutral, Exec=highlight, Logs=link, Delete=negative).
- [x] State rules: Start visible when stopped; Stop visible when running; Exec enabled when running; Logs always; Delete enabled only when stopped.
- [x] `startContainer`/`stopContainer` → run + `refresh()`.
- [x] Delete: `Kirigami.PromptDialog` confirmation → `removeContainer(id)` → `refresh()`.
- [x] Default-terminal detection helper (kreadconfig6 → konsole fallback; settings override).
- [x] `openInTerminal()` with keep-open wrapper; wire `execContainer()` (bash/sh fallback) and `showLogs()` (`docker logs -f --tail 500`).

## M4 — Filter & persistence (FR8)
- [x] `main.xml`: `showRunningOnly` Bool (default false).
- [x] Header "Running only" `Switch` two-way bound to `Plasmoid.configuration.showRunningOnly`.
- [x] `Connections` → `onShowRunningOnlyChanged: applyFilter()` (re-filter cached list, no re-shell).
- [ ] Verify persistence across plasmashell restart. _(needs live session)_

## M5 — Settings dialog (FR9)
- [x] `main.xml`: add `refreshInterval`, `terminalApplication`, `dockerExecutable`.
- [x] `config.qml`: register General category.
- [x] `configGeneral.qml`: `Kirigami.FormLayout` with the four controls bound to config.

## M6 — Auto-refresh & polish (FR7)
- [x] `Timer` polling on `refreshInterval`, `running: root.expanded`; refresh on expand.
- [x] Tooltips, spacing, icon sizes via `Kirigami.Units`.
- [ ] Confirm color buttons adapt to light/dark color schemes. _(needs live session)_

## M7 — Packaging, install & test
- [x] Install via `./install.sh`; package registers as `com.danielmdecker.dockerctl`.
- [x] Add to panel and verify it loads (container list renders).
- [x] (Optional) `sudo pacman -S plasma-sdk` and iterate with `plasmoidviewer -a ./package`.
- [~] Run the end-to-end verification checklist from `plan.md`:
  - [x] container list + status render
  - [x] logs/exec open the terminal
  - [ ] start / stop / delete-when-stopped
  - [ ] persistence across restart, auto-refresh, daemon-down error, color adaptation

## Post-v0.1.0
- [x] Sortable `Name` / `Status` column headers: click cycles ascending → descending → off.
- [x] Status sorts by rank (running = 1, any stopped state = 0).
- [x] Cumulative multi-column sort following click order (first clicked = primary key).
- [x] Sort order persisted across sessions (`sortCriteria` config key, JSON).

## Backlog / future (out of v1 scope)
- [ ] Search box / name filter in the popup.
- [ ] Running-container count badge on the panel icon.
- [ ] `docker run` (create new container) and image/volume management.
- [ ] Compose project grouping.
