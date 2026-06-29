import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: fullRep

    property var backend
    property string pendingId: ""
    property string pendingName: ""

    // Size hints read by the Plasma popup.
    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 14
    Layout.preferredWidth: Kirigami.Units.gridUnit * 22
    Layout.preferredHeight: Kirigami.Units.gridUnit * 22
    implicitWidth: Kirigami.Units.gridUnit * 22
    implicitHeight: Kirigami.Units.gridUnit * 22

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        // ---- header: title, running-only filter, refresh ----
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                level: 2
                text: i18n("Docker")
            }

            QQC2.Switch {
                text: i18n("Running only")
                checked: Plasmoid.configuration.showRunningOnly
                onToggled: Plasmoid.configuration.showRunningOnly = checked
            }

            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                display: QQC2.AbstractButton.IconOnly
                text: i18n("Refresh")
                onClicked: fullRep.backend.refresh()
                QQC2.ToolTip.text: text
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }

        // ---- error banner ----
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Error
            text: fullRep.backend.errorText
            visible: fullRep.backend.errorText.length > 0
        }

        // ---- container list ----
        QQC2.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                clip: true
                model: fullRep.backend.listModel
                boundsBehavior: Flickable.StopAtBounds

                delegate: ContainerDelegate {
                    width: listView.width
                    backend: fullRep.backend
                    onDeleteClicked: function (id, name) {
                        fullRep.pendingId = id
                        fullRep.pendingName = name
                        confirmDialog.open()
                    }
                }

                // Empty state. Built from primitives rather than
                // Kirigami.PlaceholderMessage, which can fail to load inside a
                // running Plasma session (IconPropertiesGroup type conflict).
                ColumnLayout {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Kirigami.Units.gridUnit * 2,
                                    Kirigami.Units.gridUnit * 16)
                    spacing: Kirigami.Units.smallSpacing
                    visible: listView.count === 0 && fullRep.backend.errorText.length === 0

                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Kirigami.Units.iconSizes.large
                        implicitHeight: Kirigami.Units.iconSizes.large
                        source: fullRep.backend.dockerIcon
                        opacity: 0.5
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        text: Plasmoid.configuration.showRunningOnly
                            ? i18n("No running containers")
                            : i18n("No containers")
                    }
                }
            }
        }
    }

    // ---- delete confirmation ----
    Kirigami.PromptDialog {
        id: confirmDialog
        title: i18n("Remove container")
        subtitle: i18n("Remove container “%1”? This cannot be undone.", fullRep.pendingName)
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: fullRep.backend.removeContainer(fullRep.pendingId)
    }

    Component.onCompleted: backend.refresh()
}
