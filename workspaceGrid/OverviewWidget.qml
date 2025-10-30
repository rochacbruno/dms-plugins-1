import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Common
import qs.Services
import qs.Widgets

Item {
    id: root

    // Should be configurable
    property int overviewRows: 3
    property int overviewColumns: 3
    // END: Should be configurable

    required property var panelWindow
    required property bool overviewOpen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)

    readonly property var allWorkspaces: Hyprland.workspaces?.values || []

    readonly property var thisMonitorWorkspaceIds: {
        const workspaces = allWorkspaces;
        const mon = monitor;
        if (!workspaces || workspaces.length === 0 || !mon)
            return [];
        try {
            const filtered = workspaces.filter(ws => ws?.monitor?.name == mon.name);
            return filtered.map(ws => ws?.id).filter(id => id !== null && id !== undefined).sort((a, b) => a - b);
        } catch (e) {
            return [];
        }
    }

    property real scale: SettingsData.overviewScale
    property color activeBorderColor: Theme.primary

    property real workspaceImplicitWidth: ((monitor.width / monitor.scale) * root.scale)
    property real workspaceImplicitHeight: ((monitor.height / monitor.scale) * root.scale)

    property real workspaceSpacing: 5

    property int draggingFromWorkspace: -1
    property int draggingTargetWorkspace: -1

    implicitWidth: overviewBackground.implicitWidth + Theme.spacingL * 2
    implicitHeight: overviewBackground.implicitHeight + Theme.spacingL * 2

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshMonitors();
    }

    onOverviewOpenChanged: {
        if (overviewOpen) {
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
            Hyprland.refreshMonitors();
        }
    }

    Rectangle {
        id: overviewBackground
        property real padding: 10
        anchors.fill: parent
        anchors.margins: Theme.spacingL

        implicitWidth: workspaceColumnLayout.implicitWidth + padding * 2
        implicitHeight: workspaceColumnLayout.implicitHeight + padding * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainer

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.5
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 4
            shadowColor: Theme.shadowStrong
            shadowOpacity: 1
            blurMax: 32
        }

        ColumnLayout {
            id: workspaceColumnLayout

            anchors.centerIn: parent
            spacing: root.workspaceSpacing

            Repeater {
                model: root.overviewRows
                delegate: RowLayout {
                    id: row
                    property int rowIndex: index
                    spacing: root.workspaceSpacing

                    Repeater {
                        model: root.overviewColumns

                        delegate: Rectangle {
                            id: workspace
                            property int colIndex: index
                            property int workspaceIndex: rowIndex * root.overviewColumns + colIndex
                            property int workspaceValue: root.thisMonitorWorkspaceIds[workspaceIndex]
                            property bool workspaceExists: true
                            property var workspaceObj: (workspaceExists && Hyprland.workspaces?.values) ? Hyprland.workspaces.values.find(ws => ws?.id === workspaceValue) : null
                            property list<var> toplevels: workspaceObj?.toplevels?.values || []
                            property bool isActive: workspaceObj?.active ?? false
                            property bool isOnThisMonitor: (workspaceObj && root.monitor) ? (workspaceObj.monitor?.name === root.monitor.name) : true
                            property bool hasWindows: toplevels > 0
                            property string workspaceMonitorName: workspaceObj?.monitor?.name ?? ""
                            property color defaultWorkspaceColor: workspaceExists ? Theme.surfaceContainer : Theme.withAlpha(Theme.surfaceContainer, 0.3)
                            property color hoveredWorkspaceColor: Qt.lighter(defaultWorkspaceColor, 1.1)
                            property color hoveredBorderColor: Theme.surfaceVariant
                            property bool hoveredWhileDragging: false
                            property bool shouldShowActiveIndicator: isActive && isOnThisMonitor
                            visible: workspaceValue !== -1

                            implicitWidth: root.workspaceImplicitWidth
                            implicitHeight: root.workspaceImplicitHeight
                            color: hoveredWhileDragging ? hoveredWorkspaceColor : defaultWorkspaceColor
                            radius: Theme.cornerRadius
                            border.width: 2
                            border.color: hoveredWhileDragging ? hoveredBorderColor : (shouldShowActiveIndicator ? root.activeBorderColor : "transparent")

                            // Label
                            Item {
                                width: root.workspaceImplicitWidth
                                height: root.workspaceImplicitHeight
                                z: 9999

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: Theme.spacingS
                                    width: monitorNameText.contentWidth + Theme.spacingS * 2
                                    height: monitorNameText.contentHeight + Theme.spacingXS * 2
                                    radius: Theme.cornerRadius
                                    color: Theme.surface
                                    visible: workspace.workspaceExists && workspace.workspaceMonitorName !== ""

                                    StyledText {
                                        id: monitorNameText
                                        anchors.centerIn: parent
                                        text: workspace.workspaceMonitorName
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                        color: Theme.surfaceText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: workspaceValue
                                font.pixelSize: Theme.fontSizeXLarge * 6
                                font.weight: Font.DemiBold
                                color: Theme.withAlpha(Theme.surfaceText, workspaceExists ? 0.2 : 0.1)
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            MouseArea {
                                id: workspaceArea
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                onClicked: {
                                    if (root.draggingTargetWorkspace === -1) {
                                        root.overviewOpen = false;
                                        Hyprland.dispatch(`workspace ${workspaceValue}`);
                                    }
                                }
                            }

                            DropArea {
                                anchors.fill: parent
                                onEntered: {
                                    root.draggingTargetWorkspace = workspaceValue;
                                    if (root.draggingFromWorkspace == root.draggingTargetWorkspace)
                                        return;
                                    hoveredWhileDragging = true;
                                }
                                onExited: {
                                    hoveredWhileDragging = false;
                                    if (root.draggingTargetWorkspace == workspaceValue)
                                        root.draggingTargetWorkspace = -1;
                                }
                            }

                            // Window
                            Repeater {
                                anchors.fill: parent
                                model: ScriptModel {
                                    values: workspace.toplevels
                                }
                                delegate: OverviewWindow {
                                    id: window
                                    required property var modelData

                                    overviewOpen: root.overviewOpen
                                    readonly property int windowWorkspaceId: workspace.workspaceObj?.id ?? -1

                                    readonly property int workspaceColIndex: workspace.workspaceIndex % root.overviewColumns
                                    readonly property int workspaceRowIndex: Math.floor(workspace.workspaceIndex / root.overviewColumns)

                                    toplevel: modelData
                                    scale: root.scale
                                    availableWorkspaceWidth: root.workspaceImplicitWidth
                                    availableWorkspaceHeight: root.workspaceImplicitHeight
                                    widgetMonitorId: root.monitor.id

                                    z: 3

                                    Drag.hotSpot.x: width / 2
                                    Drag.hotSpot.y: height / 2

                                    MouseArea {
                                        id: dragArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: window.hovered = true
                                        onExited: window.hovered = false
                                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                        drag.target: parent

                                        onPressed: mouse => {
                                            root.draggingFromWorkspace = windowData?.workspace.id;
                                            window.pressed = true;
                                            window.Drag.active = true;
                                            window.Drag.source = window;
                                            window.Drag.hotSpot.x = mouse.x;
                                            window.Drag.hotSpot.y = mouse.y;
                                        }

                                        onReleased: {
                                            const targetWorkspace = root.draggingTargetWorkspace;
                                            window.pressed = false;
                                            window.Drag.active = false;
                                            root.draggingFromWorkspace = -1;
                                            root.draggingTargetWorkspace = -1;

                                            if (targetWorkspace !== -1 && targetWorkspace !== windowData?.workspace.id) {
                                                Hyprland.dispatch(`movetoworkspacesilent ${targetWorkspace},address:${windowData?.address}`);
                                                Qt.callLater(() => {
                                                    Hyprland.refreshToplevels();
                                                    Hyprland.refreshWorkspaces();
                                                    Qt.callLater(() => {
                                                        window.x = window.initX;
                                                        window.y = window.initY;
                                                    });
                                                });
                                            } else {
                                                window.x = window.initX;
                                                window.y = window.initY;
                                            }
                                        }

                                        onClicked: event => {
                                            if (!windowData)
                                                return;
                                            if (event.button === Qt.LeftButton) {
                                                root.overviewOpen = false;
                                                Hyprland.dispatch(`focuswindow address:${windowData.address}`);
                                                event.accepted = true;
                                            } else if (event.button === Qt.MiddleButton) {
                                                Hyprland.dispatch(`closewindow address:${windowData.address}`);
                                                event.accepted = true;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
