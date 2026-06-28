# dockerctl-kde — Product Spec (PRD)

## Overview

`dockerctl-kde` is a **KDE Plasma 6.7 panel widget (plasmoid)** that gives quick, mouse-driven
control over the Docker containers on the local machine. Clicking the panel icon opens a dropdown
listing every container with its status and per-row action buttons, so common lifecycle operations
(start, stop, delete, exec, view logs) are one click away without opening a terminal or a heavyweight
GUI.

## Goals

- See all containers and their run status at a glance from the panel.
- Perform start / stop / delete / exec / show-logs per container directly from the list.
- Filter to running containers only, with the choice remembered across restarts.
- Feel native to Plasma 6 (KDE styling, theme-aware colors, default-terminal integration).

## Target user

A developer/operator on KDE Plasma who runs Docker locally (member of the `docker` group, so `docker`
works without `sudo`) and wants lightweight, always-available container control from the panel.

## Functional requirements

### FR1 — Panel presence
- The widget shows a Docker (whale) icon in the panel.
- Clicking it toggles a popup (the "dropdown"). Plain icon, **no count badge**.

### FR2 — Container list
- The popup lists **all** containers (`docker ps -a`), one row each.
- Each row displays: **container name**, **image**, **run status** (e.g. "Up 3 hours" / "Exited"),
  and a status indicator (colored dot: green = running, amber = paused, grey = stopped).
- The list updates automatically while the popup is open (see FR7) and can be refreshed manually.

### FR3 — Per-row actions (icon buttons)
Each row has colored icon buttons. Visibility/enablement is state-driven:

| Action | Icon | Color (Kirigami semantic) | Shown / enabled when | Command |
|--------|------|---------------------------|----------------------|---------|
| **Start** | `media-playback-start` | green — `positiveTextColor` | container **not** running | `docker start <id>` |
| **Stop**  | `media-playback-stop`  | amber — `neutralTextColor` | container running | `docker stop <id>` |
| **Exec**  | `utilities-terminal`   | blue — `highlightColor`    | enabled only when running | open default terminal → `docker exec -it <id> <shell>` |
| **Logs**  | `view-list-text`       | teal — `linkColor`         | always enabled | open default terminal → `docker logs -f --tail 500 <id>` |
| **Delete**| `edit-delete`          | red — `negativeTextColor`  | **enabled only when stopped** | confirm dialog → `docker rm <id>` |

- Colors are applied via each ToolButton's `icon.color` using `Kirigami.Theme.*` so they adapt to the
  active light/dark color scheme.
- All commands target the container **ID** (never the name) to avoid shell-quoting issues.

### FR4 — Start / Stop
- Start a stopped container; Stop a running one. After the command completes, refresh the list so the
  status reflects the new state.

### FR5 — Delete (safe)
- Delete is **disabled while the container is running** — the user must Stop it first.
- Clicking Delete on a stopped container shows a **confirmation dialog** naming the container; on
  confirm, run `docker rm <id>` and refresh.

### FR6 — Exec & Logs in the default terminal
- Both open in the user's **default terminal application** (not hardcoded to Konsole).
- The default terminal is auto-detected from KDE settings
  (`kdeglobals → [General] → TerminalApplication`), with fallbacks `$TERMINAL` → `konsole` →
  `x-terminal-emulator`, and is **overridable in widget settings**.
- **Exec** opens an interactive shell inside the container (`bash` if available, else `sh`).
- **Logs** follows the log (`docker logs -f`). The terminal stays open after the process ends.

### FR7 — Auto-refresh
- While the popup is open, the list polls on a configurable interval (default **5 s**).
- Polling stops when the popup is closed. A manual **Refresh** button is always available.

### FR8 — Persistent running-only filter
- A **"Running only"** toggle at the top of the popup filters the list to running containers.
- The toggle is backed by persistent plasmoid configuration (`showRunningOnly`) and **survives
  restarts** (logout/login, plasmashell restart).

### FR9 — Settings
Widget configuration (standard plasmoid settings dialog) exposes:
- `showRunningOnly` (Bool, default false) — same value as the in-popup toggle.
- `refreshInterval` (Int seconds, default 5).
- `terminalApplication` (String, default empty = auto-detect).
- `dockerExecutable` (String, default `docker`).

### FR10 — Error handling
- If a `docker` command exits non-zero (daemon down, no permission, etc.), show the error message in
  the popup instead of crashing or silently failing.

## Non-functional requirements
- Native Plasma 6 / KF6 / Qt6 QML; theme-aware (Kirigami semantic colors, Plasma components).
- No background polling while the popup is closed (low idle cost).
- No external runtime dependencies beyond the `docker` CLI and a terminal emulator.

## Non-goals (out of scope, v1)
- Creating new containers (`docker run`), images, volumes, or networks.
- Managing remote Docker hosts or Docker contexts.
- Podman support.
- In-panel embedded log viewer or embedded terminal (exec/logs use an external terminal).
- Compose project grouping, resource graphs, or stats.

## Success criteria
- Installs as a Plasma applet and appears in "Add Widgets".
- Lists real containers with correct status; actions work end-to-end.
- "Running only" persists across a plasmashell restart.
- Icon buttons are colored per the table above and adapt to light/dark themes.
