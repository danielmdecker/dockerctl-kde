# dockerctl-kde — Tasks

Concrete, ordered work items. See [`spec.md`](./spec.md) for requirements and [`plan.md`](./plan.md)
for design. Check off as completed.

## M0 — Project scaffolding
- [ ] Create `package/` tree: `contents/ui/`, `contents/config/`.
- [ ] Write `package/metadata.json` (Id `com.danielmdecker.dockerctl`, `KPackageStructure: Plasma/Applet`, `X-Plasma-API-Minimum-Version: "6.0"`, icon `docker`).
- [ ] Add `README.md` (what it is, install instructions) and `.gitignore`.
- [ ] Write `install.sh` (kpackagetool6 install/upgrade/remove wrapper) and mark executable.

## M1 — Backend: run docker commands (FR1, FR10)
- [ ] `main.qml`: `PlasmoidItem` root, `Plasmoid.icon/title`, `compactRepresentation` (plain whale icon).
- [ ] Add `P5Support.DataSource { engine: "executable" }` + `runCommand(cmd, callback)` callback-map helper.
- [ ] `refresh()` runs `docker ps -a --no-trunc --format '{{json .}}'`, parses JSON lines into `allContainers`.
- [ ] `property string errorText` set on non-zero exit; surfaced in UI.

## M2 — List & delegate UI (FR2)
- [ ] `ListModel containerModel`; `applyFilter()` populates it from `allContainers`.
- [ ] `FullRepresentation.qml`: sizing, `ScrollView`+`ListView` bound to `containerModel`.
- [ ] `ContainerDelegate.qml`: status dot (green/amber/grey) + name(bold)/image + status text.
- [ ] Empty/error states in the popup ("No containers" / "No running containers" / `errorText`).

## M3 — Per-row actions with colored buttons (FR3, FR4, FR5, FR6)
- [ ] Add the five `ToolButton`s to the delegate with tooltips.
- [ ] Apply `icon.color` per the color map (Start=positive, Stop=neutral, Exec=highlight, Logs=link, Delete=negative).
- [ ] State rules: Start visible when stopped; Stop visible when running; Exec enabled when running; Logs always; Delete enabled only when stopped.
- [ ] `startContainer`/`stopContainer` → run + `refresh()`.
- [ ] Delete: `Kirigami.PromptDialog` confirmation → `removeContainer(id)` → `refresh()`.
- [ ] Default-terminal detection helper (kreadconfig6 → `$TERMINAL` → konsole → x-terminal-emulator; settings override).
- [ ] `openInTerminal()` with keep-open wrapper; wire `execContainer()` (bash/sh fallback) and `showLogs()` (`docker logs -f --tail 500`).

## M4 — Filter & persistence (FR8)
- [ ] `main.xml`: `showRunningOnly` Bool (default false).
- [ ] Header "Running only" `Switch`/CheckBox two-way bound to `plasmoid.configuration.showRunningOnly`.
- [ ] `Connections` → `onShowRunningOnlyChanged: applyFilter()` (re-filter cached list, no re-shell).
- [ ] Verify persistence across plasmashell restart.

## M5 — Settings dialog (FR9)
- [ ] `main.xml`: add `refreshInterval`, `terminalApplication`, `dockerExecutable`.
- [ ] `config.qml`: register General category.
- [ ] `configGeneral.qml`: `Kirigami.FormLayout` with the four controls bound to config.

## M6 — Auto-refresh & polish (FR7)
- [ ] `Timer` polling on `refreshInterval`, `running: root.expanded`; refresh on expand.
- [ ] Tooltips, spacing, icon sizes via `Kirigami.Units`.
- [ ] Confirm color buttons adapt to light/dark color schemes.

## M7 — Packaging, install & test
- [ ] Install via `./install.sh`; add to panel; verify it loads.
- [ ] (Optional) `sudo pacman -S plasma-sdk` and iterate with `plasmoidviewer -a ./package`.
- [ ] Run the end-to-end verification checklist from `plan.md` (status, start/stop, delete-when-stopped, logs/exec terminal, persistence, auto-refresh, daemon-down error, color adaptation).

## Backlog / future (out of v1 scope)
- [ ] Search box / name filter in the popup.
- [ ] Running-container count badge on the panel icon.
- [ ] `docker run` (create new container) and image/volume management.
- [ ] Compose project grouping.
