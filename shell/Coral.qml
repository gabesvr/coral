import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

// Coral: a pixel crab that lives on the desktop.
// One small window that walks along the screen, one clock (10 to 60 ticks per second depending on the action).
// Sizes are multiples of 4 logical pixels: one pixel of the drawing.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData

    readonly property int u: 4
    readonly property int minX: Math.ceil(((modelData.width + Conf.dockWidth) / 2 - 16) / 4) * 4
    readonly property int maxX: Math.floor((modelData.width - width + 16) / 4) * 4

    visible: !ToplevelManager.toplevels.values.some(t => t.fullscreen && t.activated && t.screens.includes(modelData))
    anchors { left: true; bottom: true }
    margins.left: px
    margins.bottom: modelData.height - py - height
    implicitWidth: 104; implicitHeight: 152
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "coral"
    WlrLayershell.layer: WlrLayer.Top
    mask: Region { item: w.onFloor ? body : null }

    // state: ms per frame and how many frames an action lasts (0 = until something else happens)
    readonly property var acts: ({
        idle:    { ms: 400, n: 0 },  walk:    { ms: 110, n: 0 },  sleep: { ms: 800, n: 0 },
        dance:   { ms: 220, n: 0 },  type:    { ms: 150, n: 56 }, think: { ms: 300, n: 14 },
        sip:     { ms: 300, n: 14 }, happy:   { ms: 90,  n: 18 }, love:  { ms: 160, n: 14 },
        wave:    { ms: 170, n: 12 }, snip:    { ms: 130, n: 12 }, bubble: { ms: 250, n: 14 },
        stretch: { ms: 220, n: 8 },  dizzy:   { ms: 140, n: 20 },
        trot:    { ms: 70, n: 0 },   climb:   { ms: 70, n: 0 },   float: { ms: 70, n: 0 },
        hang:    { ms: 280, n: 0 },  groove:  { ms: 200, n: 0 },  startle: { ms: 120, n: 8 },  read:  { ms: 180, n: 20 },
        curious: { ms: 200, n: 12 }, laugh:   { ms: 120, n: 16 }, wow:   { ms: 120, n: 18 }, listen: { ms: 200, n: 18 }
    })
    property string mood: "idle"
    property int f: 0
    property int px: maxX - 40
    property int goal: px
    // places: a path of 8 stops around the screen
    // 0 floor right, 1 top right, 2 beside the island, 3 and 4 hanging, 5 beside the island, 6 top left, 7 floor left
    readonly property int floorY: Math.floor((modelData.height - 112) / 4) * 4
    readonly property bool island: Conf.islandWidth > 0
    readonly property int edgeY: island ? Conf.islandTop + Conf.islandHeight : Conf.barHeight
    readonly property int stripY: island ? edgeY - 108 : hangY
    readonly property int wallX: Math.floor((modelData.width - 80) / 4) * 4
    property int py: floorY
    onFloorYChanged: if (route.length === 0 && place === "floor") { py = floorY; fy = floorY }
    property string place: "floor"
    property int node: 0
    property var route: []
    property bool rush: false
    readonly property bool onFloor: place === "floor" && route.length === 0
    readonly property bool hanging: place === "hang" && route.length === 0
    readonly property var isle: ({ w: island ? Conf.islandWidth : modelData.width - 128 })
    readonly property int isleR: Math.round((modelData.width + isle.w) / 8) * 4
    readonly property int isleL: Math.round((modelData.width - isle.w) / 8) * 4
    readonly property int gripR: island ? isleR - 116 : Math.floor(modelData.width * 0.155) * 4
    readonly property int gripL: island ? isleL + 12 : Math.floor(modelData.width * 0.075) * 4
    readonly property int hangY: edgeY - 72
    readonly property int holdX: place === "hang" ? (node === 3 ? gripR : gripL)
                               : place === "strip" ? (node < 4 ? Math.max(px, isleR - 16) : Math.min(px, isleL - 88)) : px
    readonly property int holdY: place === "hang" ? hangY : place === "strip" ? stripY : floorY
    property double nextMove: Date.now() + 15000

    function range() {
        return node === 0 ? [minX, maxX] : node === 7 ? [-16, Math.floor((modelData.width - Conf.dockWidth) / 8) * 4 - 92]
             : node < 4 ? [isleR - 16, wallX] : [-24, isleL - 88]
    }
    function pick() {
        const r = range(), a = Math.ceil(r[0] / 4), b = Math.floor(r[1] / 4)
        return 4 * (a + Math.floor(Math.random() * Math.max(1, b - a + 1)))
    }
    function spot(r) {
        switch (r) {
        case "wallR": case "dropR": return [wallX, floorY]
        case "topR": return [wallX, stripY]
        case "sideR": return [isleR - 16, stripY]
        case "hangR": return [gripR, hangY]
        case "hangL": return [gripL, hangY]
        case "sideL": return [isleL - 88, stripY]
        case "topL": return [-24, stripY]
        case "wallL": case "dropL": return [-24, floorY]
        }
        return [goal, node === 0 || node === 7 ? floorY : stripY]
    }
    readonly property var nodeOf: ({ wallR: 0, dropR: 0, topR: 1, sideR: 2, hangR: 3, hangL: 4, sideL: 5, topL: 6, wallL: 7, dropL: 7 })
    function travel(dest, fast) {
        endHop()
        const cur = route.length > 0 && route[0] !== "end" && route[0].indexOf("hang") < 0 ? route[0] : ""
        const r = cur ? [cur] : []
        let n = cur ? nodeOf[cur] : node
        const up = [["wallR", "topR"], ["sideR"], ["hangR"], ["hangL"], ["sideL"], ["topL"], ["dropL"]]
        const down = [["dropR"], ["topR"], ["sideR"], ["hangR"], ["hangL"], ["sideL"], ["wallL", "topL"]]
        while (n < dest) r.push(...up[n++])
        while (n > dest) r.push(...down[--n])
        if (dest !== 3 && dest !== 4) r.push("end")
        else if (r.length === 0) r.push(dest === 3 ? "hangR" : "hangL")
        route = r; rush = fast
        leg()
    }
    function leg() {
        const r = route[0]
        if (r === "end") goal = pick()
        play((r.startsWith("top") && py !== stripY) || r.startsWith("hang") ? "climb" : r.startsWith("drop") ? "float" : "trot")
    }
    function goIsland(fast) {
        if (hanging) return
        travel(node < 4 ? 3 : 4, fast)
    }
    function goHome(fast) { inbox = null; travel(node < 4 ? 0 : 7, fast) }
    function settle() { nextMove = Date.now() + (music ? 14000 : working ? 25000 : 20000) + Math.random() * 20000 }
    function roam() {
        const all = island ? (music ? [3, 4, 3, 4, 2, 5, 0, 7] : [0, 7, 0, 7, 1, 6, 3, 4]) : music ? [3, 4, 3, 4, 0, 7] : [0, 7, 0, 7, 3, 4]
        const opts = all.filter(n => n !== node)
        travel(opts[Math.floor(Math.random() * opts.length)], false)
    }
    // messages: only the kind of message and how many become a reaction
    property var inbox: null
    property var msgTimes: []
    Connections {
        target: Mail
        function onArrived(color, text) { w.message(color, text) }
    }
    function message(c, text) {
        if (napping || !visible) return
        const now = Date.now()
        msgTimes = msgTimes.filter(t => now - t < 60000).concat([now])
        const kind = msgTimes.length >= 4 ? "wow"
                   : /🎤|🎵|🎧|\b(áudio|audio|voz|voice|música)\b/i.test(text) ? "listen"
                   : /📷|📸|🎥|📹|🎞|\b(foto|photo|vídeo|video|figurinha|sticker|gif)\b/i.test(text) ? "love"
                   : /k{3,}|(ha){2,}|(rs){2,}|😂|🤣/i.test(text) ? "laugh" : Math.random() < 0.7 ? "curious" : "laugh"
        inbox = { c: c, kind: kind }
        if (hanging) { settle(); if (mood !== "read") play("read") }
        else goIsland(true)
    }
    property int dir: -1
    property int idleFor: 0
    property bool napping: false
    property bool working: false
    readonly property bool music: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool busy: mood === "type" || mood === "think" || mood === "sip"
    readonly property bool glad: mood === "happy" || mood === "love" || mood === "laugh" || mood === "listen" || (mood === "groove" && f % 24 < 14) || (mood === "stretch" && f > 1)
    function play(m) {
        if (m !== "happy" && hop.running) endHop()
        if (m === "love" || m === "sleep") parts = []
        mood = m; f = 0; acc = 0
        if (m === "happy") { hop.restart(); burst() }
    }
    function rest() {
        if (route.length > 0) { leg(); return }
        const tired = idleFor > 600 && !music && !working
        if (place === "hang") { if (tired) goHome(false); else play(music ? "groove" : "hang"); return }
        if (napping) play("sleep")
        else if (music && !(working && Math.random() < 0.3)) play("dance")
        else if (working) play("type")
        else play(tired ? "sleep" : "idle")
    }
    onWorkingChanged: {
        if (napping || place === "hang" || route.length > 0 || music) return
        if (working) play(mood === "sleep" ? "stretch" : "type")
        else play("happy")
    }
    onMusicChanged: {
        if (napping) return
        if (music) { if (hanging) rest(); else goIsland(false) }
        else if (route.length === 0) rest()
    }

    // particles: { k: glyph, c: color, x, y, vx, vy, g, n: frames left }
    property var parts: []
    function emit1(p) {
        if (place !== "floor") { p.y = 164 - p.y; p.vy = -p.vy }
        p.ms = acts[mood].ms
        if (parts.length < 10) parts = parts.concat([p])
    }
    function burst() {
        const cs = ["#ffb020", "#ff5c7a", "#5b9dff", "#3ecf8e", "#b98cff"], a = []
        for (let i = 0; i < 10; i++)
            a.push({ k: "dot", c: cs[i % 5], x: 50, y: place === "floor" ? 52 : 112, vx: (i - 4.5) * 2.2, vy: place === "floor" ? -9 - Math.random() * 5 : 0, g: place === "floor" ? 2 : 0.8, n: 13, ms: 90 })
        parts = a
    }
    function moveParts(dt) {
        if (parts.length === 0) return
        parts = parts.filter(p => p.n > 0).map(p => { const t = dt / p.ms; return { k: p.k, c: p.c, ms: p.ms, x: p.x + p.vx * t, y: p.y + p.vy * t, vx: p.vx, vy: p.vy + (p.g || 0) * t, g: p.g, n: p.n - t } })
    }

    // motion: one continuous clock; every body part chases a target, so no pose ever snaps
    property real fx: px
    property real fy: py
    property real vel: 0
    property real acc: 0
    property real stride: 0
    readonly property real q: f + Math.min(1, acc / acts[mood].ms)
    readonly property bool moving: route.length > 0 || mood === "walk" || fx !== holdX || fy !== holdY
    property double lastTick: 0
    Timer {
        running: w.visible
        repeat: true
        interval: w.moving || w.mood === "happy" ? 16 : w.mood === "sleep" ? 100 : w.mood === "idle" || w.mood === "hang" || w.mood === "think" ? 50 : 33
        onTriggered: {
            const now = Date.now(), dt = Math.min(100, Math.max(1, now - w.lastTick))
            w.lastTick = now
            w.acc += dt
            if (w.acc >= w.acts[w.mood].ms) { w.acc = Math.min(w.acc - w.acts[w.mood].ms, 20); w.step() }
            w.move(dt)
            w.pose(dt)
            w.moveParts(dt)
        }
    }
    function go(x, y, max, dt) {
        const dx = x - fx, dy = y - fy, d = Math.hypot(dx, dy)
        if (Math.abs(dx) > 1) dir = dx < 0 ? -1 : 1
        vel += (max - vel) * Math.min(1, dt / 140)
        const s = Math.min(vel, 50 + d * 7) * dt / 1000
        stride += Math.min(s, d) / (onBar ? 44 : rush ? 40 : 22)
        if (s >= d) { fx = x; fy = y } else { fx += dx / d * s; fy += dy / d * s }
        px = Math.round(fx); py = Math.round(fy)
        return s >= d
    }
    function move(dt) {
        if (route.length > 0) {
            const t = spot(route[0]), hang = route[0].startsWith("hang")
            const edge = node >= 4 ? isleL - 88 : isleR - 16
            if (hang && island && fy === stripY && Math.abs(fx - edge) > 1) go(edge, fy, rush ? 460 : 135, dt)
            else if (hang && Math.abs(fy - hangY) > 1) go(fx, hangY, rush ? 300 : 120, dt)
            else if (route[0].startsWith("side") && fy !== stripY && Math.abs(fx - t[0]) > 1) go(t[0], fy, rush ? 300 : 120, dt)
            else if (go(t[0], t[1], mood === "float" ? 160 : rush ? 460 : mood === "climb" ? 120 : 135, dt)) arrive()
        } else if (mood === "walk") {
            if (go(goal, fy, 48, dt)) rest()
        } else if (fx !== holdX || fy !== holdY) {
            if (mood === "hang" && Math.abs(fx - holdX) + Math.abs(fy - holdY) > 24) play("startle")
            const k = 1 - Math.exp(-dt / 60)
            fx += (holdX - fx) * k; fy += (holdY - fy) * k
            if (Math.abs(fx - holdX) < 0.6 && Math.abs(fy - holdY) < 0.6) { fx = holdX; fy = holdY }
            px = Math.round(fx); py = Math.round(fy)
        } else vel = 0
    }
    function arrive() {
        const was = route[0]
        if (was !== "end") node = nodeOf[was]
        if (was.startsWith("drop")) land.restart()
        const next = route.slice(1)
        if (next.length > 0) { route = next; leg(); return }
        place = node === 3 || node === 4 ? "hang" : node === 0 || node === 7 ? "floor" : "strip"
        route = []
        settle()
        if (inbox && place === "hang") play("read"); else rest()
    }

    property real cL: 0
    property real cR: 0
    property real vL: 0
    property real vR: 0
    property real oL: 0
    property real oR: 0
    property real sq: 0
    property real ln: 0
    property real lag: 0
    property real ex: 0
    property real ey: 0
    property real lid: 1
    readonly property bool shut: mood === "sleep" || blinking || (mood === "sip" && f > 4 && f < 10)
    property bool blinking: false
    property double nextBlink: 0
    readonly property bool onBar: route.length > 0 && Math.abs(fy - hangY) < 2 && (!island || fx > isleL - 30 && fx < isleR - 74)
    property real hL: 0
    property real hR: 0
    property real _hL: 0
    property real _hR: 0
    function reach(p) {
        p -= Math.floor(p)
        return p < 0.5 ? [dir * (1 - 4 * p) * 2.4, 4, 1] : [dir * (4 * p - 3) * 2.4, 4 - 1.3 * Math.sin((p - 0.5) * 2 * Math.PI), 0.4]
    }
    function r8(v) { return Math.round(v * 8) / 8 }
    function pose(dt) {
        const now = Date.now(), T = 2 * Math.PI, sn = Math.sin, m = mood
        if (now > nextBlink) { blinking = !blinking; nextBlink = now + (blinking ? 120 : Math.random() < 0.2 ? 160 : 2200 + Math.random() * 3000) }
        const going = m === "trot" || m === "walk", c = T * stride
        const beat = sn(T * q / 4)
        let L = 0, R = 0, oa = 0.25, ob = 0.25, s = 0, l = 0
        switch (m) {
        case "idle":    s = 0.2 + 0.2 * sn(T * q / 7); L = R = 0.25 * sn(T * q / 7 - 0.8); break
        case "sleep":   s = 2 + 0.15 * sn(T * q / 4); L = R = -2; oa = ob = 0; break
        case "trot": case "walk":
                        s = 0.35 - 0.35 * Math.cos(2 * c); L = 0.6 * sn(c); R = -L; l = 0.25 * sn(c); break
        case "climb":   L = 1.75 + 1.75 * sn(c); R = 1.75 - 1.75 * sn(c); l = 0.4 * sn(c); oa = ob = 0.7; break
        case "float":   L = R = 3; l = 0.8 * sn(T * q / 26); oa = ob = 0; break
        case "dance":   s = 0.45 - 0.45 * Math.cos(T * q / 2); l = sn(T * q / 8) * 1.1; L = 1.2 + 1.4 * beat; R = 1.2 - 1.4 * beat; oa = beat > 0 ? 1 : 0.2; ob = beat < 0 ? 1 : 0.2; break
        case "type":    L = f % 2 ? -0.9 : 0.2; R = f % 2 ? 0.2 : -0.9; s = 0.12 * sn(T * q / 4); break
        case "think":   R = 1; s = 0.15 * sn(T * q / 6); break
        case "sip":     L = R = shut ? 0.8 : 0; break
        case "happy": case "love": L = R = 2.8 + 0.3 * sn(T * q / 3); oa = ob = 0.5 + 0.5 * sn(T * q / 3); s = m === "love" ? 0.25 - 0.25 * Math.cos(T * q / 4) : 0; break
        case "wave":    R = 2.6 + 0.7 * sn(T * q / 2); ob = 0.6 + 0.4 * sn(T * q / 2); L = -0.2; l = 0.25; break
        case "snip":    L = R = 1.2; oa = f % 2 ? 0 : 1; ob = f % 2 ? 1 : 0; s = 0.2 * (f % 2); break
        case "stretch": L = R = f > 2 ? 3.2 : -1; s = f > 2 ? -0.4 : 1.2; oa = ob = f > 2 ? 1 : 0; break
        case "bubble":  s = 0.2 * sn(T * q / 4); L = R = 0.3; break
        case "dizzy":   l = 1.1 * sn(T * q / 5); s = 0.4 + 0.2 * Math.cos(T * q / 5); L = -0.6; R = -0.6; break
        case "laugh":   s = 0.3 * (f % 2); L = R = 0.4 + 0.5 * (f % 2); break
        case "wow":     L = R = 2.2 + 0.4 * sn(T * q); oa = ob = 1; break
        case "curious": l = 0.5; R = 0.8; break
        case "listen":  s = 0.4 - 0.4 * Math.cos(T * q / 2); l = beat; L = 0.8 + 0.8 * beat; R = 0.8 - 0.8 * beat; break
        }
        if (hanging) {
            L = 4; R = m === "read" ? 0.4 : 4; oa = 1; ob = m === "read" ? 0 : 1
            s = m === "groove" || m === "listen" ? 0.35 - 0.35 * Math.cos(T * q / 2) : m === "startle" ? -0.5 : m === "laugh" ? 0.3 * (f % 2) : 0.15 + 0.15 * sn(T * q / 5)
            l = m === "groove" || m === "listen" ? 1.2 * beat : m === "startle" ? 0.3 * (f % 2 ? 1 : -1) : m === "laugh" ? 0.3 * (f % 2 ? 1 : -1) : 0.7 * sn(T * q / 9)
        }
        let a = l, b = l
        if (hanging) { a = 0; b = m === "read" ? l : 0; s += 0.9 }
        else if (onBar) {
            const u1 = reach(stride), u2 = reach(stride + 0.5)
            a = u1[0]; L = u1[1]; oa = u1[2]; b = u2[0]; R = u2[1]; ob = u2[2]
            s = 0.9 - 0.3 * Math.cos(2 * c); l = 0.5 * sn(c)
        }
        const st = Math.min(dt, 34) / 1000 / 2
        for (let i = 0; i < 2; i++) {
            vL += ((L - _cL) * 620 - vL * 34) * st; _cL += vL * st
            vR += ((R - _cR) * 620 - vR * 34) * st; _cR += vR * st
        }
        const fast = 1 - Math.exp(-dt / 45), slow = 1 - Math.exp(-dt / 150), wink = 1 - Math.exp(-dt / 28)
        const hk = onBar ? 1 - Math.exp(-dt / 18) : fast
        _hL += (a - _hL) * hk; _hR += (b - _hR) * hk; hL = r8(_hL); hR = r8(_hR)
        _sq += (s - _sq) * fast; _ln += (l - _ln) * fast; _lag += (_ln * 1.6 - _lag) * slow
        _oL += (oa - _oL) * fast; _oR += (ob - _oR) * fast; _lid += ((shut ? 0 : 1) - _lid) * wink
        let gxT = gx, gyT = gy
        if (going) { gxT = dir; gyT = 0 }
        else if (m === "read") { gxT = f % 4 < 2 ? -0.25 : 0.4; gyT = 0.75 }
        else if (m === "climb") { gxT = 0; gyT = -1 } else if (m === "float") { gxT = 0; gyT = 1 }
        else if (m === "type") { gxT = [0, 0, -0.75, 0.75][Math.floor(f / 3) % 4]; gyT = 0.4 }
        else if (m === "think") { gxT = 0.9; gyT = -0.9 } else if (m === "sip") { gxT = 0; gyT = 0.4 }
        _ex += (gxT - _ex) * fast; _ey += (gyT - _ey) * fast
        cL = r8(_cL); cR = r8(_cR); oL = r8(_oL); oR = r8(_oR); sq = r8(_sq); ln = r8(_ln); lag = r8(_lag)
        lid = r8(_lid); ex = r8(_ex); ey = r8(_ey)
    }
    property real _cL: 0
    property real _cR: 0
    property real _oL: 0
    property real _oR: 0
    property real _sq: 0
    property real _ln: 0
    property real _lag: 0
    property real _lid: 1
    property real _ex: 0
    property real _ey: 0

    function step() {
        f++
        if (route.length === 0 && !napping && Date.now() > nextMove && ["idle", "hang", "groove", "dance", "type", "think", "sip"].indexOf(mood) >= 0) { roam(); return }
        const n = acts[mood].n
        if (n > 0 && f >= n) {
            if (mood === "type" && working && !napping) { play(Math.random() < 0.55 ? "think" : "sip"); return }
            if (mood === "read" && inbox) { const k = inbox.kind; inbox = null; play(k); return }
            rest(); return
        }
        switch (mood) {
        case "curious":
            if (f === 2) emit1({ k: "ask", c: "#5b9dff", x: 84, y: hanging ? 88 : 60, vx: 0, vy: 0, n: 9 })
            break
        case "laugh":
            if (f % 4 === 1) emit1({ k: "dot", c: "#7cc7ff", x: f % 8 === 1 ? 20 : 80, y: 84, vx: f % 8 === 1 ? -4 : 4, vy: -4, n: 5 })
            break
        case "wow":
            if (f % 6 === 1) emit1({ k: "bang", c: "#ffb020", x: f % 12 === 1 ? 8 : 88, y: hanging ? 84 : 64, vx: 0, vy: 0, n: 5 })
            break
        case "listen": case "groove":
            if (f % 5 === 1) emit1({ k: "note", c: f % 2 ? "#5b9dff" : "#ff5c7a", x: f % 10 === 1 ? 8 : 80, y: 52, vx: 0, vy: -6, n: 7 })
            break
        case "idle":
            if (f > 6 && Math.random() < 0.16) whim()
            break
        case "sleep":
            if (f % 3 === 1) emit1({ k: "z", c: "#b9a7ff", x: 68, y: 68, vx: 4, vy: -8, n: 5 })
            break
        case "dance":
            if (f % 5 === 1) emit1({ k: "note", c: f % 2 ? "#5b9dff" : "#ff5c7a", x: f % 10 === 1 ? 12 : 72, y: 44, vx: 0, vy: -6, n: 7 })
            break
        case "love":
            if (f % 3 === 1 && f < 11) emit1({ k: "heart", c: "#ff5c7a", x: 28 + (f % 4) * 12, y: 40, vx: 0, vy: -6, n: 7 })
            break
        case "bubble":
            if (f % 3 === 1 && f < 11) emit1({ k: "ring", c: "#7cc7ff", x: 48, y: 68, vx: f % 2 ? 4 : -4, vy: -8, n: 8 })
            break
        case "sip":
            if (f % 3 === 0) emit1({ k: "dot", c: "#c9ccd2", x: f % 2 ? 48 : 52, y: 60, vx: 0, vy: -6, n: 4 })
            break
        }
    }
    function whim() {
        const r = Math.random()
        if (r < 0.45) {
            goal = pick()
            dir = goal < px ? -1 : 1
            play("walk")
        } else play(r < 0.62 ? "snip" : r < 0.78 ? "bubble" : r < 0.9 ? "stretch" : "wave")
    }

    // pointer: Hyprland socket, no process spawned (other compositors: Coral just looks ahead)
    property real gx: 0
    property real gy: 0
    property double greeted: 0
    function look(cx, cy) {
        const dx = cx - modelData.x - (px + 52), dy = cy - modelData.y - (py + 92)
        const near = Math.abs(dx) < 120 && Math.abs(dy) < 120
        gx = Math.max(-1, Math.min(1, dx / 160))
        gy = Math.max(-1, Math.min(1, dy / 220))
        if (near && mood === "idle" && Date.now() - greeted > 20000) play("wave")
        if (near) greeted = Date.now()
    }
    readonly property string hypr: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""
    Socket {
        id: sock
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + hypr + "/.socket.sock"
        parser: SplitParser {
            splitMarker: ""
            onRead: data => { const m = /^(-?\d+), (-?\d+)/.exec(data); if (m) w.look(+m[1], +m[2]) }
        }
        onConnectedChanged: if (connected) { write("cursorpos"); flush() }
    }
    Timer {
        running: w.visible && w.hypr !== "" && (w.mood === "idle" || w.mood === "wave" || w.mood === "bubble" || w.mood === "snip" || w.mood === "dance" || w.mood === "hang")
        interval: 200; repeat: true
        onTriggered: { sock.connected = false; sock.connected = true }
    }

    // Claude Code is working when a session file changed in the last 25 s (only the date is checked)
    Process {
        id: probe
        command: ["sh", "-c", "find \"$HOME/.claude/projects\" -name '*.jsonl' -newermt '-25 seconds' -print -quit 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const on = text.trim() !== ""
                w.idleFor = on ? 0 : w.idleFor + 5
                if (on !== w.working) w.working = on
                else if (!on && w.mood === "idle" && w.idleFor > 600) w.rest()
            }
        }
    }
    Timer { running: w.visible; interval: 5000; repeat: true; triggeredOnStart: true; onTriggered: probe.running = true }

    // hop: crouch, stretch in the air, squash on landing
    property real jump: 0
    property real sy: 1
    component Tw: NumberAnimation { target: w }
    SequentialAnimation {
        id: hop
        loops: 2
        Tw { property: "sy"; to: 0.82; duration: 80; easing.type: Easing.OutQuad }
        ParallelAnimation {
            Tw { property: "jump"; to: 30; duration: 210; easing.type: Easing.OutQuad }
            Tw { property: "sy"; to: 1.12; duration: 110; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            Tw { property: "jump"; to: 0; duration: 190; easing.type: Easing.InQuad }
            Tw { property: "sy"; to: 1; duration: 190 }
        }
        Tw { property: "sy"; to: 0.84; duration: 60; easing.type: Easing.OutQuad }
        Tw { property: "sy"; to: 1; duration: 130; easing.type: Easing.OutBack }
    }
    SequentialAnimation {
        id: land
        Tw { property: "sy"; to: 0.8; duration: 70; easing.type: Easing.OutQuad }
        Tw { property: "sy"; to: 1; duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
    }
    function endHop() { hop.stop(); jump = 0; sy = 1 }

    // drawing: a 14x8 pixel grid
    readonly property color cBase: "#d97757"
    readonly property color cLight: "#ec9b7c"
    readonly property color cShade: "#c5633f"
    readonly property color cDeep: "#a94f30"
    readonly property color cInk: "#1f1512"
    component Px: Rectangle {
        property real gx: 0
        property real gy: 0
        property real gw: 1
        property real gh: 1
        x: gx * w.u; y: gy * w.u; width: gw * w.u; height: gh * w.u
        color: w.cBase
    }
    component Claw: Item {
        id: cl
        property bool rhs: false
        property real up: 0
        property real open: 0
        readonly property real x0: sx(1.25, 1)
        readonly property real x1: (rhs ? 11 : 2) + w.ln - x / w.u
        readonly property real y1: 3.25 + w.sq - y / w.u
        Repeater {
            model: 4
            Px {
                required property int index
                readonly property real k: (index + 0.5) / 4
                gx: cl.x0 + (cl.x1 - cl.x0) * k
                gy: Math.min(1.25 + (cl.y1 - 1.25) * index / 4, 1.25 + (cl.y1 - 1.25) * (index + 1) / 4)
                gh: Math.abs(cl.y1 - 1.25) / 4 + 0.5
                color: "#cb6a47"
            }
        }
        function sx(x, width) { return rhs ? 2.5 - x - width : x }
        x: (rhs ? 12 : -0.5) * w.u; y: (3 - up) * w.u
        Px { gx: cl.sx(-0.25 * cl.open, 1); gy: -cl.open; gh: 1.25 + cl.open }
        Px { gx: cl.sx(-0.25 * cl.open, 1); gy: -cl.open; gh: 0.5; color: w.cLight }
        Px { gx: cl.sx(1.5, 0.75); gw: 0.75; gy: 0.25 - cl.open * 0.25; gh: 1 }
        Px { gx: cl.sx(0, 2.25); gw: 2.25; gy: 1; gh: 1 }
        Px { gx: cl.sx(0, 2.25); gw: 2.25; gy: 1.75; gh: 0.25; color: w.cShade }
    }
    Px {
        readonly property real k: 1 - w.jump / 60
        visible: w.place !== "hang" && w.mood !== "climb" && w.mood !== "float"
        gx: 6 + 7 - 5.5 * k; gw: 11 * k; gy: (76 + 32) / w.u - 0.25; gh: 0.5
        color: "#000000"; opacity: 0.28 * k
    }
    Item {
        id: body
        readonly property bool low: w.mood === "sleep"
        width: 14 * w.u; height: 8 * w.u
        x: 24
        y: 76 - Math.round(w.jump)
        transform: Scale { origin.x: 7 * w.u; origin.y: 8 * w.u; yScale: w.sy; xScale: 2 - w.sy }

        Repeater {
            model: [3, 5, 8, 10]
            Item {
                id: lg
                required property int index
                required property int modelData
                readonly property bool step: w.mood === "walk" || w.mood === "trot" || w.mood === "climb"
                readonly property real c: 2 * Math.PI * (w.stride + (index % 2) * 0.5)
                readonly property real lift: step ? w.r8(Math.max(0, Math.sin(c)) * 1.1) : w.jump > 2 ? 0.5 : 0
                readonly property bool dangle: w.hanging || w.onBar || w.mood === "float"
                y: dangle ? w.sq * w.u : 0
                x: (modelData + (step && w.mood !== "climb" ? w.r8(-Math.cos(c) * 0.5 * w.dir) : dangle ? w.ln : 0)) * w.u
                Px { gy: 5; gh: 2 - lg.lift; color: w.cShade }
                Px { gx: lg.dangle ? w.r8((w.lag - w.ln) * 0.8) : 0; gy: 7 - lg.lift; gh: 1; color: w.cDeep }
            }
        }
        Claw { x: (-0.5 + w.hL) * w.u; up: w.cL - (w.hanging || w.onBar ? 0 : w.sq); open: w.oL }
        Claw { rhs: true; x: (12 + w.hR) * w.u; up: w.cR - (w.onBar || (w.hanging && w.mood !== "read") ? 0 : w.sq); open: w.oR }

        Item {
            id: torso
            x: w.ln * w.u
            y: w.sq * w.u
            Px { gx: 2.5; gw: 9; gh: 6 }
            Px { gx: 2; gw: 10; gy: 0.5; gh: 5 }
            Px { gx: 2.5; gw: 9; gh: 0.5; color: w.cLight }
            Px { gx: 2; gw: 10; gy: 0.5; gh: 0.5; color: "#e38a69" }
            Px { gx: 3; gw: 2.5; gy: 0.5; gh: 0.5; color: "#f7b79e" }
            Px { gx: 2; gw: 10; gy: 4.75; gh: 0.75; color: w.cShade }
            Px { gx: 2.5; gw: 9; gy: 5.5; gh: 0.5; color: w.cDeep }
            Px { gx: 11.5; gw: 0.5; gy: 1; gh: 3.75; color: w.cShade }
            Px { gx: 2.5; gw: 1.5; gy: 3.75; gh: 0.75; color: "#f29c8c"; opacity: w.glad ? 1 : 0.35 }
            Px { gx: 10; gw: 1.5; gy: 3.75; gh: 0.75; color: "#f29c8c"; opacity: w.glad ? 1 : 0.35 }

            Repeater {
                model: [4, 9]
                Item {
                    id: eye
                    required property int modelData
                    readonly property string look: body.low || w.mood === "sip" ? "open" : w.mood === "startle" || w.mood === "wow" ? "wide" : w.glad ? "glad" : w.mood === "dizzy" ? "dizzy" : "open"
                    x: (modelData + (look === "open" ? w.ex * 0.9 : 0)) * w.u
                    y: (1.75 + (look === "open" ? w.ey * 0.75 : 0)) * w.u
                    Px { visible: eye.look === "open"; gx: -0.375 * (1 - w.lid); gw: 1 + 0.75 * (1 - w.lid); gy: 1.5 * (1 - w.lid); gh: 0.5 + 1.75 * w.lid; color: w.cInk }
                    Px { visible: eye.look === "open" && w.lid > 0.7; gx: 0.5; gw: 0.5; gy: 0.25; gh: 0.5; color: "#ffffff" }
                    Item {
                        visible: eye.look === "wide"
                        Px { gx: -0.75; gy: -0.5; gw: 2.5; gh: 3; color: "#ffffff" }
                        Px { gx: -0.25 + w.ex * 0.5; gy: 0.25 + w.ey * 0.5; gw: 1.25; gh: 1.5; color: w.cInk }
                        Px { gx: 0.5 + w.ex * 0.5; gy: 0.5 + w.ey * 0.5; gw: 0.5; gh: 0.5; color: "#ffffff" }
                    }
                    Repeater {
                        model: eye.look === "glad" ? [[-1, 1], [0, 0.25], [1, 1]] : eye.look === "dizzy" ? [[-1, -0.5], [1, -0.5], [0, 0.5], [-1, 1.5], [1, 1.5]] : []
                        Px { required property var modelData; gx: modelData[0]; gy: modelData[1]; color: w.cInk }
                    }
                }
            }
            Item {
                visible: w.glad
                Px { gx: 6; gw: 2; gy: 3.75; gh: 0.5; color: "#7d3420" }
                Px { gx: 6.5; gw: 1; gy: 4.25; gh: 0.5; color: "#ff8f86" }
            }
            Px { visible: w.mood === "bubble" || w.mood === "wow" || w.mood === "startle"; gx: 6.5; gy: 3.5; gh: 1; color: "#7d3420" }
            Item {
                visible: (w.music || w.mood === "listen") && !body.low
                Px { gx: 3; gy: -1; gw: 8; gh: 0.75; color: "#3b3f48" }
                Px { gx: 3; gy: -1; gw: 8; gh: 0.25; color: "#7b818d" }
                Px { gx: 2; gy: -0.75; gh: 1.25; color: "#3b3f48" }
                Px { gx: 11; gy: -0.75; gh: 1.25; color: "#3b3f48" }
                Px { gx: 1; gy: 0.25; gw: 1.25; gh: 2.75; color: "#5b616d" }
                Px { gx: 1; gy: 0.25; gw: 0.5; gh: 2.75; color: "#8d93a0" }
                Px { gx: 11.75; gy: 0.25; gw: 1.25; gh: 2.75; color: "#5b616d" }
                Px { gx: 12.5; gy: 0.25; gw: 0.5; gh: 2.75; color: "#454a54" }
            }
            Item {
                visible: w.mood === "read"
                x: 0.75 * w.u
                y: -Math.max(0, w.cR - 0.4) * w.u
                Px { gx: 9.75; gy: 1.75; gw: 4; gh: 5.25; color: "#23262d" }
                Px { gx: 10.25; gy: 2.25; gw: 3; gh: 4.25; color: "#f4f6f8" }
                Px { gx: 10.25; gy: 2.25; gw: 3; gh: 0.75; color: w.inbox ? w.inbox.c : "#25d366" }
                Px { gx: 10.5; gy: 3.5; gw: 1.75; gh: 0.5; color: "#c3c8d0" }
                Px { gx: 11.25; gy: 4.5; gw: 1.75; gh: 0.5; color: w.inbox ? w.inbox.c : "#25d366" }
                Px { visible: w.f % 6 > 2; gx: 10.5; gy: 5.5; gw: 1.25; gh: 0.5; color: "#c3c8d0" }
            }
            Item {
                visible: w.mood === "float"
                x: w.r8(-w.ln * 0.6) * w.u
                Px { gx: 6.75; gy: -5; gw: 0.5; gh: 5; color: "#6b707b" }
                Px { gx: 6.5; gy: -9; gh: 1; color: "#6b707b" }
                Px { gx: 4; gy: -8.25; gw: 6; gh: 0.75; color: "#ff8098" }
                Px { gx: 1.5; gy: -7.5; gw: 11; gh: 1; color: "#ff5c7a" }
                Px { gx: 0; gy: -6.5; gw: 14; gh: 1; color: "#ff5c7a" }
                Px { gx: 4.5; gy: -7.5; gw: 1.5; gh: 1; color: "#ffffff" }
                Px { gx: 8; gy: -7.5; gw: 1.5; gh: 1; color: "#ffffff" }
                Px { gx: 3.5; gy: -6.5; gw: 2; gh: 1; color: "#f1e4e8" }
                Px { gx: 8.5; gy: -6.5; gw: 2; gh: 1; color: "#f1e4e8" }
                Px { gx: 0; gy: -5.5; gw: 2; gh: 0.5; color: "#d9405e" }
                Px { gx: 6; gy: -5.5; gw: 2; gh: 0.5; color: "#d9405e" }
                Px { gx: 12; gy: -5.5; gw: 2; gh: 0.5; color: "#d9405e" }
            }
            Item {
                visible: w.mood === "sip"
                y: -w.r8(Math.max(0, Math.min(1, w.cR))) * w.u
                Px { gx: 5.5; gy: 4; gw: 3; gh: 2.25; color: "#f1f3f6" }
                Px { gx: 5.5; gy: 5.75; gw: 3; gh: 0.5; color: "#c9ccd2" }
                Px { gx: 8.5; gy: 4.5; gw: 0.75; gh: 1.25; color: "#c9ccd2" }
                Px { gx: 5.5; gy: 4; gw: 3; gh: 0.5; color: "#6b3e26" }
            }
        }
        Item {
            visible: w.mood === "type"
            Px { gx: 3.25; gy: 3.75; gw: 7.5; gh: 0.5; color: "#f3f4f6" }
            Px { gx: 3; gy: 4.25; gw: 8; gh: 2.75; color: "#d5d8dd" }
            Px { gx: 6.5; gy: 5; color: w.cBase; opacity: 0.65 + 0.35 * Math.sin(w.f / 2) }
            Px { gx: 2; gy: 7; gw: 10; gh: 0.5; color: "#b4b8bf" }
            Px { gx: 2; gy: 7.5; gw: 10; gh: 0.5; color: "#868a92" }
        }
    }

    Row {
        visible: w.mood === "think" && w.f < 11
        x: body.x + 5 * w.u; y: body.y - 3 * w.u
        spacing: w.u
        Repeater {
            model: 3
            Rectangle { required property int index; width: w.u; height: w.u; color: "#f0b39c"; opacity: w.f % 4 > index ? 1 : 0.3 }
        }
    }
    Item {
        visible: w.mood === "think" && w.f >= 11
        x: body.x + 6 * w.u; y: body.y - 6 * w.u
        Px { gw: 2; gh: 3; color: "#ffb020" }
        Px { gy: 4; gw: 2; color: "#ffb020" }
    }
    Repeater {
        model: w.mood === "dizzy" ? 3 : 0
        Rectangle {
            required property int index
            readonly property real a: (w.q + index * 4) * Math.PI / 6
            width: w.u; height: w.u; color: "#ffb020"
            x: Math.round(50 + 26 * Math.cos(a))
            y: body.y - 12 + Math.round(6 * Math.sin(a))
        }
    }
    readonly property var glyphs: ({
        dot:   [[0, 0, 1, 1]],
        ask:   [[0, 0, 4, 1], [3, 1, 1, 1], [1, 2, 3, 1], [1, 3, 1, 1], [1, 5, 1, 1]],
        bang:  [[0, 0, 2, 3], [0, 4, 2, 1]],
        heart: [[1, 0, 1, 1], [3, 0, 1, 1], [0, 1, 5, 1], [1, 2, 3, 1], [2, 3, 1, 1]],
        note:  [[1, 0, 4, 1], [1, 1, 1, 3], [4, 1, 1, 2], [0, 3, 2, 1], [3, 2, 2, 1]],
        z:     [[0, 0, 4, 1], [2, 1, 1, 1], [1, 2, 1, 1], [0, 3, 4, 1]],
        ring:  [[1, 0, 2, 1], [0, 1, 1, 2], [3, 1, 1, 2], [1, 3, 2, 1]]
    })
    Repeater {
        model: 10
        Item {
            id: spark
            required property int index
            readonly property var p: w.parts[index] || null
            readonly property string k: p ? p.k : ""
            visible: p !== null
            x: p ? Math.round(p.x) : 0
            y: p ? Math.round(p.y) : 0
            opacity: p ? Math.max(0, Math.min(1, p.n / 3)) : 0
            Repeater {
                model: spark.k ? w.glyphs[spark.k] : []
                Px { required property var modelData; gx: modelData[0]; gy: modelData[1]; gw: modelData[2]; gh: modelData[3]; color: spark.p ? spark.p.c : "transparent" }
            }
        }
    }

    // clicks
    property var clicks: []
    MouseArea {
        anchors.fill: body
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (m.button === Qt.RightButton) {
                w.napping = !w.napping
                if (!w.napping) w.idleFor = 0
                w.settle(); w.play(w.napping ? "sleep" : "stretch")
                return
            }
            const now = Date.now()
            w.clicks = w.clicks.filter(t => now - t < 2500).concat([now])
            w.napping = false; w.idleFor = 0
            if (w.clicks.length >= 5) { w.clicks = []; w.play("dizzy") }
            else if (w.mood !== "dizzy") w.play(["happy", "love", "snip"][Math.floor(Math.random() * 3)])
        }
    }
    function info() { return w.mood + " at " + w.place + " " + w.px + "," + w.py + " route " + w.route.join(">") + " look " + w.gx.toFixed(1) + "," + w.gy.toFixed(1) + " working " + w.working + " music " + w.music }
}
