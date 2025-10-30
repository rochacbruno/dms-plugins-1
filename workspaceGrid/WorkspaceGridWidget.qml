import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.Modals.Common

PluginComponent {
    id: root

    property var popoutService: null

    WorkspaceGridModal {
        id: modal
    }

    IpcHandler {
        function down(): string {
            const tl = ToplevelManager.activeToplevel;
            return "WORKSPACE_GRID_OPEN_SUCCESS";
        }
        function open(): string {
            modal.overviewOpen = true;
            return "WORKSPACE_GRID_OPEN_SUCCESS";
        }
        function close(): string {
            modal.overviewOpen = false;
            return "WORKSPACE_GRID_CLOSE_SUCCESS";
        }
        function toggle(): string {
            modal.overviewOpen = !modal.overviewOpen;
            return modal.overviewOpen ? "WORKSPACE_GRID_OPEN_SUCCESS" : "WORKSPACE_GRID_CLOSE_SUCCESS";
        }

        target: "workspaceGrid"
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DankIcon {
                name: "workspaces"
                color: Theme.primary
                size: Theme.iconSize
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            DankIcon {
                name: "workspaces"
                color: Theme.primary
                size: Theme.iconSize
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
