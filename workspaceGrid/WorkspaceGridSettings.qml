import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "workspaceMatrix"

    StringSetting {
        settingKey: "rows"
        label: "Number of rows"
        defaultValue: "3"
    }

    StringSetting {
        settingKey: "columns"
        label: "Number of columns"
        defaultValue: "3"
    }
}
