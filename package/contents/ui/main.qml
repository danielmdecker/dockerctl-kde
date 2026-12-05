import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ---- state ----
    property var allContainers: []          // last parsed `docker ps` result (JS array)
    property string errorText: ""           // non-empty when the last docker call failed
    property string detectedTerminal: ""    // auto-detected default terminal

    // Expose the view model to the full representation.
    property alias listModel: containerModel

    // Bundled whale icon, used as a fallback so the panel still renders when the
    // active icon theme has no "docker-desktop" icon.
    readonly property url bundledIcon: Qt.resolvedUrl("../icons/docker.svg")

    // Prefer the theme's docker-desktop icon; fall back to the bundled copy.
    // `valid` only checks that `source` is non-empty, so test `status` instead.
    readonly property var dockerIcon: iconProbe.status === Kirigami.Icon.Ready ? "docker-desktop" : bundledIcon

    // Probes whether the active icon theme provides "docker-desktop".
    // Kirigami.Icon skips loading at 0x0, so the probe needs a nonzero size.
    Kirigami.Icon {
        id: iconProbe
        source: "docker-desktop"
        visible: false
        width: 1
        height: 1
    }

    Plasmoid.icon: dockerIcon
    Plasmoid.title: i18n("Docker Control")
    toolTipMainText: i18n("Docker Control")
    toolTipSubText: errorText.length > 0
        ? errorText
        : i18np("%1 container", "%1 containers", allContainers.length)

    preferredRepresentation: compactRepresentation

    ListModel { id: containerModel }

    // ---- command execution (Plasma 6 executable engine) ----
    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        property var callbacks: ({})

        onNewData: function (sourceName, data) {
            var cb = callbacks[sourceName]
            delete callbacks[sourceName]
            disconnectSource(sourceName)
            if (cb) {
                cb(data["stdout"] || "", data["stderr"] || "", data["exit code"])
            }
        }

        // Run `cmd` once; `cb(stdout, stderr, exitCode)` is optional (null = fire and forget).
        function run(cmd, cb) {
            if (cb) {
                callbacks[cmd] = cb
            }
            connectSource(cmd)
        }
    }

    // ---- helpers ----
    function dockerExe() {
        return Plasmoid.configuration.dockerExecutable || "docker"
    }

    function terminalExe() {
        if (Plasmoid.configuration.terminalApplication) {
            return Plasmoid.configuration.terminalApplication
        }
        return detectedTerminal || "konsole"
    }

    // POSIX single-quote a string for safe embedding in `sh -c '...'`.
    function shQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    // ---- docker actions ----
    function refresh() {
        executable.run(dockerExe() + " ps -a --no-trunc --format '{{json .}}'",
            function (stdout, stderr, code) {
                if (code !== 0) {
                    root.errorText = (stderr.trim() || i18n("Failed to query Docker."))
                    return
                }
                root.errorText = ""
                var list = []
                var lines = stdout.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim()
                    if (line.length === 0) {
                        continue
                    }
                    try {
                        var obj = JSON.parse(line)
                        list.push({
                            containerId: obj.ID,
                            name: obj.Names,
                            image: obj.Image,
                            containerState: obj.State,
                            status: obj.Status
                        })
                    } catch (e) {
                        // ignore malformed line
                    }
                }
                root.allContainers = list
                applyFilter()
            })
    }

    // Status sort value: 1 = any running state, 0 = any stopped state.
    function statusRank(c) {
        return c.containerState === "running" ? 1 : 0
    }

    // The persisted, ordered list of sort criteria: [{c: "name"|"status", d: 1|-1}].
    // List order is sort priority (first entry is the primary key).
    function sortCriteria() {
        try {
            var s = Plasmoid.configuration.sortCriteria
            if (!s) {
                return []
            }
            var arr = JSON.parse(s)
            return Array.isArray(arr) ? arr : []
        } catch (e) {
            return []
        }
    }

    // Cycle a column through ascending -> descending -> unsorted. A newly added
    // column is appended (lowest priority), so cumulative sorts follow click order.
    function cycleSort(column) {
        var arr = sortCriteria()
        var found = -1
        for (var i = 0; i < arr.length; i++) {
            if (arr[i].c === column) {
                found = i
                break
            }
        }
        if (found === -1) {
            arr.push({ c: column, d: 1 })
        } else if (arr[found].d === 1) {
            arr[found].d = -1
        } else {
            arr.splice(found, 1)
        }
        Plasmoid.configuration.sortCriteria = JSON.stringify(arr)
        applyFilter()
    }

    function applyFilter() {
        var runningOnly = Plasmoid.configuration.showRunningOnly
        var arr = []
        for (var i = 0; i < allContainers.length; i++) {
            var c = allContainers[i]
            if (runningOnly && c.containerState !== "running") {
                continue
            }
            arr.push(c)
        }

        var criteria = sortCriteria()
        if (criteria.length > 0) {
            arr.sort(function (a, b) {
                for (var k = 0; k < criteria.length; k++) {
                    var crit = criteria[k]
                    var cmp = 0
                    if (crit.c === "name") {
                        var na = (a.name || "").toLowerCase()
                        var nb = (b.name || "").toLowerCase()
                        cmp = na < nb ? -1 : (na > nb ? 1 : 0)
                    } else if (crit.c === "status") {
                        cmp = statusRank(a) - statusRank(b)
                    }
                    if (cmp !== 0) {
                        return cmp * crit.d
                    }
                }
                return 0
            })
        }

        containerModel.clear()
        for (var j = 0; j < arr.length; j++) {
            containerModel.append(arr[j])
        }
    }

    function startContainer(id) {
        executable.run(dockerExe() + " start " + id, function () { root.refresh() })
    }

    function stopContainer(id) {
        executable.run(dockerExe() + " stop " + id, function () { root.refresh() })
    }

    function removeContainer(id) {
        executable.run(dockerExe() + " rm " + id, function () { root.refresh() })
    }

    // Open `innerCmd` in the user's terminal, keeping the window open after it exits.
    function openInTerminal(innerCmd) {
        var keepOpen = "printf '\\n[process exited - press any key to close] '; "
                     + "read -n 1 -s -r _ 2>/dev/null || read _"
        var full = innerCmd + "; " + keepOpen
        executable.run(terminalExe() + " -e sh -c " + shQuote(full), null)
    }

    function execContainer(id) {
        openInTerminal(dockerExe() + " exec -it " + id
            + " sh -c 'command -v bash >/dev/null 2>&1 && exec bash || exec sh'")
    }

    function showLogs(id) {
        openInTerminal(dockerExe() + " logs -f --tail 500 " + id)
    }

    function detectTerminal() {
        executable.run("kreadconfig6 --file kdeglobals --group General --key TerminalApplication",
            function (stdout) {
                var t = (stdout || "").trim()
                root.detectedTerminal = t.length > 0 ? t : "konsole"
            })
    }

    // ---- representations ----
    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.fill: parent
            source: root.dockerIcon
            active: parent.containsMouse
        }
    }

    fullRepresentation: FullRepresentation {
        backend: root
    }

    // ---- lifecycle ----
    Component.onCompleted: detectTerminal()

    onExpandedChanged: {
        if (root.expanded) {
            refresh()
        }
    }

    Timer {
        interval: Math.max(1, Plasmoid.configuration.refreshInterval) * 1000
        repeat: true
        running: root.expanded
        onTriggered: root.refresh()
    }

    Connections {
        target: Plasmoid.configuration
        function onShowRunningOnlyChanged() {
            root.applyFilter()
        }
    }
}
