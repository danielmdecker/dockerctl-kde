# Docker Control — KDE Plasma 6 plasmoid

A panel widget for KDE Plasma 6 that lists your Docker containers and lets you start, stop, delete,
exec into, and view logs for each one — directly from the panel.

![status](https://img.shields.io/badge/Plasma-6.7-blue) ![license](https://img.shields.io/badge/license-MIT-green)

## Features

- Dropdown list of **all** containers with name, image, and run status.
- Per-row, colour-coded action buttons:
  - **Start** (green) — start a stopped container
  - **Stop** (amber) — stop a running container
  - **Exec** (blue) — open an interactive shell in your terminal (running containers only)
  - **Logs** (teal) — follow `docker logs -f` in your terminal
  - **Delete** (red) — remove a container (disabled while running; asks for confirmation)
- **"Running only"** filter toggle that persists across restarts.
- Auto-refreshes while the popup is open (interval configurable).
- Uses your **default terminal** (auto-detected from KDE settings, overridable).

## Requirements

- KDE Plasma 6 (developed against 6.7), KF6 / Qt 6.
- `docker` CLI usable without `sudo` (your user is in the `docker` group).
- A terminal emulator (Konsole by default).

## Install

```bash
./install.sh            # install or upgrade
./install.sh remove     # uninstall
```

The script wraps `kpackagetool6`. After installing, add **Docker Control** from the panel's
*Add Widgets* menu. If the widget was already on the panel, reload Plasma:

```bash
kquitapp6 plasmashell && kstart plasmashell
```

## Development / testing

Install the Plasma SDK to get `plasmoidviewer` for rapid iteration:

```bash
sudo pacman -S plasma-sdk          # Arch / CachyOS
plasmoidviewer -a ./package        # run the widget in a standalone window
```

## Configuration

Right-click the widget → *Configure* to set:

- **Show running containers only** (same as the in-popup toggle)
- **Auto-refresh interval** (seconds)
- **Terminal application** (blank = auto-detect)
- **Docker executable** (path or name, default `docker`)

## Notes

- Action buttons are tinted with Kirigami semantic theme colours, so they adapt to light/dark schemes.
- All `docker` subcommands target the container **ID**, never the name, to avoid quoting issues.
- See [`docs/`](docs/) for the product spec, implementation plan, and task list.

## License

MIT
