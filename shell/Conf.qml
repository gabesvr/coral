pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ~/.config/coral/config.json, reloaded as soon as you save it. Every key is optional.
Singleton {
    id: conf
    readonly property var defaults: ({
        when: "always",      // "always" | "claude"
        screen: "",          // output name, e.g. "DP-1"; empty = first one
        dockWidth: 0,        // width of a centered dock Coral must not walk behind
        islandWidth: 0,      // centered pill at the top to hang from; 0 = hang from the screen edge
        islandHeight: 36,
        islandTop: 8,
        barHeight: 0,        // full-width top bar: Coral hangs from its lower edge
        messages: false      // react to WhatsApp and Telegram notifications
    })
    property var user: ({})
    function pick(key) { return typeof user[key] === typeof defaults[key] ? user[key] : defaults[key] }

    readonly property string when: pick("when")
    readonly property string screen: pick("screen")
    readonly property int dockWidth: pick("dockWidth")
    readonly property int islandWidth: pick("islandWidth")
    readonly property int islandHeight: pick("islandHeight")
    readonly property int islandTop: pick("islandTop")
    readonly property int barHeight: pick("barHeight")
    readonly property bool messages: pick("messages")

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/coral/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { conf.user = JSON.parse(text()) || {} }
            catch (e) { if (text().trim()) console.warn("coral: config.json is not valid JSON, keeping the last good one") }
        }
    }
}
