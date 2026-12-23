//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property bool shown: true

    // "when": "claude" ties Coral to an open Claude window: the desktop app, or Claude Code in a terminal
    readonly property bool claudeOpen: ToplevelManager.toplevels.values.some(t =>
        /^(com\.anthropic\.claude|claude-desktop|claude)$/i.test(t.appId || "")
        || (/foot|kitty|alacritty|ghostty|wezterm|konsole|terminal/i.test(t.appId || "") && /^(✳|[\u2800-\u28ff]|claude\b)/i.test(t.title || "")))
    property bool awake: claudeOpen
    onClaudeOpenChanged: if (claudeOpen) awake = true; else bye.restart()
    Timer { id: bye; interval: 1500; onTriggered: root.awake = root.claudeOpen }      // a window reload must not make Coral blink

    readonly property var target: Quickshell.screens.find(s => s.name === Conf.screen) || Quickshell.screens[0]
    Variants {
        id: pets
        model: root.shown && root.target && (Conf.when !== "claude" || root.awake) ? [root.target] : []
        Coral {}
    }
    readonly property var pet: pets.instances[0] || null
    IpcHandler {
        target: "coral"
        function play(action: string): void { if (root.pet && root.pet.acts[action]) root.pet.play(action) }
        function to(stop: int): void { if (root.pet) root.pet.travel(Math.max(0, Math.min(7, stop)), false) }
        function visit(): void { if (root.pet) root.pet.goIsland(false) }
        function home(): void { if (root.pet) root.pet.goHome(false) }
        function info(): string { return root.pet ? root.pet.info() : "away" }
    }
    IpcHandler {
        target: "app"
        function toggle(): void { root.shown = !root.shown }
    }
}
