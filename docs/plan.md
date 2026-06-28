# dockerctl-kde — Implementation Plan

> Companion to [`spec.md`](./spec.md) (what & why) and [`tasks.md`](./tasks.md) (the work items).

## Context

Greenfield build of a **QML Plasma 6 plasmoid** that manages local Docker containers from the panel.
Confirmed environment: Plasma 6.7.1, Qt 6.11, KF6, `kpackagetool6`, `qml6`, `kreadconfig6`, `konsole`;
Docker 29.6.1 working without `sudo`. `plasmoidviewer` is not installed (ships in `plasma-sdk`).

## Architecture

Standard Plasma 6 applet. Shell commands run through the supported Plasma 6 mechanism:
`org.kde.plasma.plasma5support` **executable** `DataSource` (verified against develop.kde.org docs and
the `Zren/plasma-applet-commandoutput` / `bouteillerAlan/docker-companion` plasmoids). The list is
built from `docker ps -a --format '{{json .}}'`. The filter toggle binds to
`Plasmoid.configuration.showRunningOnly`, which Plasma persists automatically.

All `docker` subcommands target the container **ID** (JSON `.ID`); the UI displays `.Names`.

### Package layout
```
dockerctl-kde/
├── package/
│   ├── metadata.json
│   └── contents/
│       ├── ui/
│       │   ├── main.qml                 # PlasmoidItem root + backend logic
│       │   ├── FullRepresentation.qml   # header (filter + refresh) + ListView + confirm dialog
│       │   ├── ContainerDelegate.qml    # one row: status + name/image + colored action buttons
│       │   └── configGeneral.qml        # settings tab UI
│       └── config/
│           ├── main.xml                 # persisted config keys (KConfigXT)
│           └── config.qml               # registers the General settings tab
├── install.sh                           # kpackagetool6 install/upgrade/remove wrapper
├── docs/                                # spec.md, plan.md, tasks.md
├── README.md
└── .gitignore
```

## File-by-file

### `package/metadata.json`
KPackage manifest. `KPlugin.Id` = `com.danielmdecker.dockerctl` (also the install folder name),
`Name` = "Docker Control", `Icon` = `docker`, `Category` = "System Information".
`KPackageStructure` = `"Plasma/Applet"`; `X-Plasma-API-Minimum-Version` = `"6.0"`.

### `package/contents/config/main.xml` (persistence)
KConfigXT, group `General`:
- `showRunningOnly` — Bool, default `false`  ← persistent filter toggle
- `refreshInterval` — Int, default `5`
- `terminalApplication` — String, default `""` (empty ⇒ auto-detect)
- `dockerExecutable` — String, default `"docker"`

### `package/contents/config/config.qml`
`ConfigModel { ConfigCategory { name: "General"; icon: "configure"; source: "configGeneral.qml" } }`

### `package/contents/ui/configGeneral.qml`
`Kirigami.FormLayout`: CheckBox(`showRunningOnly`), SpinBox(`refreshInterval`),
TextField(`terminalApplication`, placeholder = detected default), TextField(`dockerExecutable`); each
two-way bound to `plasmoid.configuration.<key>`.

### `package/contents/ui/main.qml` (root + backend)
`PlasmoidItem` root.
- `Plasmoid.icon: "docker"`, `Plasmoid.title: i18n("Docker Control")`.
- `compactRepresentation`: `Kirigami.Icon { source: "docker" }` (plain, no badge).
- `fullRepresentation: FullRepresentation { }`.
- **Backend** — `P5Support.DataSource { engine: "executable" }` with a callback-map `runCommand(cmd, cb)`:
  registers `cb` keyed by source; `onNewData` reads `data["stdout"]/["stderr"]/["exit code"]`, fires
  `cb`, then `disconnectSource`.
- State: `property var allContainers: []` (last parse) + `ListModel { id: containerModel }` (view) +
  `property string errorText`.
- Functions:
  - `refresh()` → `docker ps -a --no-trunc --format '{{json .}}'`; `JSON.parse` each line into
    `allContainers`; `applyFilter()`. Non-zero exit ⇒ set `errorText`.
  - `applyFilter()` → rebuild `containerModel` from `allContainers`, keeping rows where
    `!showRunningOnly || state === "running"`.
  - `startContainer(id)` / `stopContainer(id)` / `removeContainer(id)` → run command, then `refresh()`.
  - `openInTerminal(innerCmd)` → `<terminal> -e sh -c '<innerCmd>; <keep-open>'`, run detached.
    `<keep-open>` = `printf "\n[exited] press any key…"; read -n1`.
  - `execContainer(id)` → `openInTerminal("docker exec -it <id> sh -c 'command -v bash >/dev/null && exec bash || exec sh'")`.
  - `showLogs(id)` → `openInTerminal("docker logs -f --tail 500 <id>")`.
- **Default-terminal detection** (`Component.onCompleted`): if `terminalApplication` empty, run
  `kreadconfig6 --file kdeglobals --group General --key TerminalApplication`, cache it; fallbacks
  `$TERMINAL` → `konsole` → `x-terminal-emulator`. Settings value overrides.
- **Auto-refresh**: `Timer { interval: refreshInterval*1000; repeat: true; running: root.expanded; onTriggered: refresh() }`
  plus `onExpandedChanged: if (expanded) refresh()`.
- `Connections` on `plasmoid.configuration` → `onShowRunningOnlyChanged: applyFilter()`.

### `package/contents/ui/FullRepresentation.qml`
- Size ≈ 420×380 with sensible minimums.
- **Header**: `Kirigami.Heading` "Docker" · spacer · `QQC2.Switch` **"Running only"** two-way bound to
  `plasmoid.configuration.showRunningOnly` · refresh `ToolButton` (`view-refresh`).
- Body: `PlasmaComponents.ScrollView { ListView { model: containerModel; delegate: ContainerDelegate {} } }`.
- Empty/error states: centered label — "No containers" / "No running containers" / `errorText`.
- `Kirigami.PromptDialog` for delete confirmation ("Remove container <name>? This cannot be undone."),
  accept → `removeContainer(pendingId)`.

### `package/contents/ui/ContainerDelegate.qml`
`RowLayout`, height ≈ `Kirigami.Units.gridUnit * 2.5`:
- Status dot (`Rectangle`: running=green, paused=amber, stopped=grey) + `Kirigami.Icon`.
- `ColumnLayout`: name (bold) + dimmed image.
- Status text from `.Status`.
- **Colored action `ToolButton`s** (tooltips + `icon.color` via Kirigami semantic theme colors so they
  adapt to light/dark):

  | Button | `icon.name` | `icon.color` | Rule |
  |--------|-------------|--------------|------|
  | Start  | `media-playback-start` | `Kirigami.Theme.positiveTextColor` (green) | `visible: state !== "running"` |
  | Stop   | `media-playback-stop`  | `Kirigami.Theme.neutralTextColor` (amber)  | `visible: state === "running"` |
  | Exec   | `utilities-terminal`   | `Kirigami.Theme.highlightColor` (blue)     | `enabled: state === "running"` |
  | Logs   | `view-list-text`       | `Kirigami.Theme.linkColor` (teal)          | always enabled |
  | Delete | `edit-delete`          | `Kirigami.Theme.negativeTextColor` (red)   | `enabled: state !== "running"`; opens confirm dialog |

### `install.sh`
Wrapper around `kpackagetool6 -t Plasma/Applet` choosing `-i` (install) vs `-u` (upgrade) based on
whether `com.danielmdecker.dockerctl` is already installed; supports a `remove` arg (`-r`).

## Reused / referenced patterns
- Plasma 6 executable `DataSource` callback pattern — `Zren/plasma-applet-commandoutput`.
- Docker-plasmoid feasibility — `bouteillerAlan/docker-companion`.
- KDE docs: develop.kde.org/docs/plasma/widget/{setup,properties,configuration,testing}.

## Verification (end-to-end)
1. (Optional dev tool) `sudo pacman -S plasma-sdk` for `plasmoidviewer`.
2. Fast iteration: `plasmoidviewer -a ./package` — list populates with real containers
   (`open-webui`, `jellyfin`, `bitburg-io-n8n`).
3. Install into panel: `./install.sh`, then Add Widgets → "Docker Control". After edits: `./install.sh`
   then `kquitapp6 plasmashell && kstart plasmashell`.
4. Functional checks: status correct; Stop → exited & Delete enabled; Start → running & Exec enabled,
   Delete disabled; Logs/Exec open the default terminal; Delete (stopped) → confirm → row gone; daemon
   down → `errorText` shown.
5. Persistence: toggle "Running only", restart plasmashell, confirm it stuck (check
   `~/.config/plasma-org.kde.plasma.desktop-appletsrc`).
6. Auto-refresh: with popup open, change a container via CLI and confirm the row updates within
   `refreshInterval`; confirm polling stops when the popup closes.
7. Colors: verify each action button shows the mapped color and adapts when switching the Plasma color
   scheme between light and dark.

## Notes / risks
- `<term> -e sh -c '…'` is honored by konsole/xterm/alacritty/kitty/most emulators; a few (e.g.
  gnome-terminal) prefer `--`. Default here is konsole; the `terminalApplication` override covers edge
  cases.
- Bash-vs-sh inside containers handled by the `command -v bash … || exec sh` fallback.
- `icon.color` tints **symbolic/monochrome** icons; the chosen Breeze action icons are symbolic, so
  tinting applies cleanly.
