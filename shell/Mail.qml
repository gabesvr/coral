pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Opt-in ("messages": true). Watches desktop notifications on the session bus next to your own daemon.
// The text only picks a reaction (laugh, love, listen...). Nothing is stored, logged or sent.
Singleton {
    id: mail
    signal arrived(string color, string text)
    property var args: null

    Process {
        running: Conf.messages
        command: ["dbus-monitor", "--session", "interface='org.freedesktop.Notifications',member='Notify'"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("method call")) { mail.args = []; return }
                if (!mail.args || !line.startsWith("   string \"")) return
                mail.args.push(line.slice(11).replace(/"$/, ""))
                if (mail.args.length < 4) return
                const a = mail.args                         // app, icon, summary, first line of the body
                mail.args = null
                const who = (a[0] + " " + a[1] + " " + a[3]).toLowerCase()
                if (/whats/.test(who)) mail.arrived("#25d366", a[2] + " " + a[3])
                else if (/telegram/.test(who)) mail.arrived("#2aabee", a[2] + " " + a[3])
            }
        }
    }
}
