import QtQuick
import qs.services

// The launcher's "liquid molecular space": every app is a floating circle
// drifting around the search capsule. Springs pull icons to a phyllotaxis
// cloud, soft collisions keep them apart, a slow sloshing field keeps the
// motion fluid, and thin accent bonds draw between neighbours like molecules.
// When a query is typed, matching apps condense into rings around the centre
// while the rest dim and drift back.
Item {
    id: root

    property var apps: []
    // Result of LauncherService.search(query)
    property var matches: []
    property bool hasQuery: false
    property bool active: false
    property int selectedAppIndex: -1
    property int hoveredAppIndex: -1

    // Launcher placement (screen-local logical pixels).
    property real centerX: width / 2
    property real centerY: height / 2
    property real uiScale: Theme.scale
    property real cloudRadius: 300 * root.uiScale
    property real inputHalfWidth: 178 * root.uiScale
    property real inputHalfHeight: 30 * root.uiScale

    signal appClicked(int appIndex)
    signal appHovered(int appIndex)

    // Physics state lives in plain JS arrays: QML property access inside the
    // per-frame O(n^2) loop is far too slow at 200+ apps.
    property var bodies: []
    property var homes: []
    property var forcesX: null
    property var forcesY: null
    property var bondBuckets: [[], [], [], []]
    property var rankMap: ({})
    property int matchCount: 0
    property real time: 0
    property int _bondLineCount: 0
    property int _bondTick: 0

    readonly property var accentColor: Theme.accent
    readonly property var mutedColor: Theme.muted

    // Per-bucket alpha multipliers; actual alpha is multiplier * maxA.
    readonly property var bondAlphaSteps: [0.08, 0.22, 0.45, 0.8]
    readonly property real bondMaxAlpha: root.hasQuery ? 0.55 : 0.4

    onMatchesChanged: root.computeHomes()
    onActiveChanged: {
        if (root.active)
            Qt.callLater(root.scheduleReset);
    }
    onAppsChanged: {
        root.computeHomes();
        if (root.active)
            Qt.callLater(root.scheduleReset);
    }
    onUiScaleChanged: root.computeHomes()

    function rankOf(appIndex) {
        if (!root.hasQuery)
            return -1;
        const r = root.rankMap[appIndex];
        return r === undefined ? -1 : r;
    }

    function bubbleSize(i) {
        // slightly varied sizes keep the cloud from looking gridded
        return (40 + (i % 4) * 4) * root.uiScale;
    }

    function restingHome(i) {
        const s = root.uiScale;
        const n = Math.max(1, root.apps.length);
        const gap = 26 * s;
        const angle = i * 2.399963229728653 + 0.6;
        const maxR = gap * Math.sqrt(n + 0.5);
        const fit = Math.min(1, root.cloudRadius / Math.max(1, maxR));
        const r = gap * Math.sqrt(i + 0.5) * fit;
        return { x: Math.cos(angle) * r, y: Math.sin(angle) * r };
    }

    // Rebuild rank lookup and the target position of every bubble. Homes only
    // change when the query, apps or scale change, not on every frame.
    function computeHomes() {
        const s = root.uiScale;
        const n = root.apps.length;
        const list = root.matches || [];
        const map = {};
        for (let i = 0; i < list.length; i++) {
            const m = list[i];
            if (m)
                map[m.appIndex] = i;
        }
        root.rankMap = map;
        root.matchCount = list.length;

        const query = root.hasQuery;
        const matchCount = list.length;
        const out = [];
        for (let i = 0; i < n; i++) {
            if (query) {
                const rank = map[i];
                if (rank !== undefined) {
                    let idx = rank, count = 0, rx = 0, ry = 0, k = 30;
                    if (rank < 8) {
                        idx = rank;
                        count = Math.min(8, matchCount);
                        rx = 252 * s;
                        ry = 160 * s;
                        k = 34;
                    } else if (rank < 20) {
                        idx = rank - 8;
                        count = Math.min(12, matchCount - 8);
                        rx = 326 * s;
                        ry = 224 * s;
                        k = 26;
                    } else {
                        idx = rank - 20;
                        count = Math.max(1, matchCount - 20);
                        rx = 392 * s;
                        ry = 288 * s;
                        k = 22;
                    }
                    const ang = -Math.PI / 2 + (idx + 0.5) * 2 * Math.PI / Math.max(1, count);
                    out.push({
                        x: Math.cos(ang) * rx,
                        y: Math.sin(ang) * ry,
                        k: k,
                        engaged: true,
                        wobble: 0
                    });
                } else {
                    const base = root.restingHome(i);
                    out.push({ x: base.x, y: base.y, k: 3.0, engaged: false, wobble: 0 });
                }
            } else {
                const base = root.restingHome(i);
                out.push({ x: base.x, y: base.y, k: 7.5, engaged: true, wobble: 7 * s });
            }
        }
        root.homes = out;
    }

    function scheduleReset() {
        if (!root.active)
            return;
        root.computeHomes();
        root.resetNodes();
    }

    function resetNodes() {
        const s = root.uiScale;
        const n = root.apps.length;
        const list = [];
        for (let i = 0; i < n; i++) {
            const ang = i * 2.399963229728653 + Math.random() * 0.5;
            const rad = (18 + Math.random() * 22) * s;
            const speed = (70 + Math.random() * 60) * s;
            list.push({
                x: Math.cos(ang) * rad,
                y: Math.sin(ang) * rad,
                vx: -Math.sin(ang) * speed,
                vy: Math.cos(ang) * speed,
                phase: i * 1.618 + 0.3,
                r: root.bubbleSize(i) * 0.5 + 4.5 * s,
                age: 0,
                sprout: 0,
                engaged: true,
                rank: -1
            });
        }
        root.bodies = list;
        root.forcesX = new Float64Array(n);
        root.forcesY = new Float64Array(n);
        root.time = 0;
        if (root.homes.length !== n)
            root.computeHomes();
        // Clear stale bonds and settle the first frame immediately.
        for (let b = 0; b < root.bondBuckets.length; b++)
            root.bondBuckets[b].length = 0;
        root.step();
    }

    function syncDelegates() {
        const bodies = root.bodies;
        const count = bodies.length;
        const query = root.hasQuery;
        const ox = root.centerX;
        const oy = root.centerY;
        for (let i = 0; i < count; i++) {
            const item = bubbles.itemAt(i);
            if (item === null)
                continue;
            const p = bodies[i];
            item.x = ox + p.x - item.width / 2;
            item.y = oy + p.y - item.height / 2;
            const sc = p.sprout * (item.highlighted ? 1.34 : (item.matched ? 1.07 : 1));
            if (item._sc !== sc) {
                item._sc = sc;
                item.scale = sc;
            }
            const op = Math.min(1, p.sprout)
                * (query ? (item.matched ? 1 : 0.13) : 1);
            if (item._op !== op) {
                item._op = op;
                item.opacity = op;
            }
            const z = item.highlighted ? 5 : (item.matched ? 3 : 1);
            if (item._z !== z) {
                item._z = z;
                item.z = z;
            }
        }
    }

    function step() {
        const dt = 1 / 30;
        root.time += dt;
        const s = root.uiScale;
        const n = root.bodies.length;
        if (n === 0 || root.homes.length !== n || root.forcesX.length !== n) {
            for (let b = 0; b < root.bondBuckets.length; b++)
                root.bondBuckets[b].length = 0;
            root.syncBonds();
            return;
        }

        const bodies = root.bodies;
        const homes = root.homes;
        const ax = root.forcesX;
        const ay = root.forcesY;
        ax.fill(0);
        ay.fill(0);

        const cx = root.centerX;
        const cy = root.centerY;
        const pad = 20 * s;
        const left = -Math.max(70 * s, cx - pad);
        const right = Math.max(70 * s, root.width - cx - pad);
        const top = -Math.max(70 * s, cy - pad);
        const bottom = Math.max(70 * s, root.height - cy - pad);
        const exBase = root.inputHalfWidth + 13 * s;
        const eyBase = root.inputHalfHeight + 13 * s;
        const t = root.time;
        const query = root.hasQuery;
        const rankMap = root.rankMap;

        // 1) Springs, liquid drift and capsule/boundary exclusion.
        for (let i = 0; i < n; i++) {
            const p = bodies[i];
            const h = homes[i];
            p.age = Math.min(3, p.age + dt);
            p.engaged = h.engaged;
            p.rank = query ? (rankMap[i] === undefined ? -1 : rankMap[i]) : -1;

            let hx = h.x;
            let hy = h.y;
            if (h.wobble > 0) {
                hx += Math.sin(t * 0.35 + p.phase) * h.wobble;
                hy += Math.cos(t * 0.31 + p.phase * 1.3) * h.wobble;
            }
            let fx = (hx - p.x) * h.k;
            let fy = (hy - p.y) * h.k;

            // liquid drift: pseudo-curl noise + slow passing slosh
            const drift = h.engaged ? 44 : 30;
            fx += Math.sin(p.y * 0.019 + t * 0.74 + p.phase) * drift * s;
            fy += Math.cos(p.x * 0.019 + t * 0.63 + p.phase * 1.37) * drift * s;
            const slosh = Math.sin(t * 0.41 + 0.6) * 0.9 * s;
            fx -= p.y * slosh;
            fy += p.x * slosh;

            // elliptical exclusion around the search capsule (expanded by
            // this bubble's radius so none peek out from behind it)
            const ex = exBase + p.r;
            const ey = eyBase + p.r;
            if (p.x > -ex && p.x < ex && p.y > -ey && p.y < ey) {
                const nx = p.x / ex;
                const ny = p.y / ey;
                const ed2 = nx * nx + ny * ny;
                if (ed2 < 1) {
                    const ed = Math.sqrt(ed2);
                    const gx = p.x / (ex * ex);
                    const gy = p.y / (ey * ey);
                    const gl = Math.max(0.0001, Math.sqrt(gx * gx + gy * gy));
                    const push = (1 - ed) * 1500;
                    fx += (gx / gl) * push;
                    fy += (gy / gl) * push;
                }
            }

            // keep bubbles inside the window's usable pool
            const r = p.r;
            if (p.x < left + r)
                fx += (left + r - p.x) * 110;
            if (p.x > right - r)
                fx += (right - r - p.x) * 110;
            if (p.y < top + r)
                fy += (top + r - p.y) * 110;
            if (p.y > bottom - r)
                fy += (bottom - r - p.y) * 110;

            ax[i] = fx;
            ay[i] = fy;
        }

        // 2) Spatial hash: only near neighbours can collide or bond.
        const cell = 72 * s;
        const grid = {};
        const nxGrid = [];
        const nyGrid = [];
        for (let i = 0; i < n; i++) {
            const p = bodies[i];
            const gx = Math.floor((p.x + 4096) / cell);
            const gy = Math.floor((p.y + 4096) / cell);
            nxGrid[i] = gx;
            nyGrid[i] = gy;
            const key = gx * 4096 + gy;
            let arr = grid[key];
            if (arr === undefined) {
                arr = [i];
                grid[key] = arr;
            } else {
                arr.push(i);
            }
        }

        const buckets = root.bondBuckets;
        for (let b = 0; b < buckets.length; b++)
            buckets[b].length = 0;

        for (let i = 0; i < n; i++) {
            const bi = bodies[i];
            const gxi = nxGrid[i];
            const gyi = nyGrid[i];
            for (let ox = -2; ox <= 2; ox++) {
                const gx = gxi + ox;
                for (let oy = -2; oy <= 2; oy++) {
                    const arr = grid[gx * 4096 + gyi + oy];
                    if (arr === undefined)
                        continue;
                    for (let k = 0; k < arr.length; k++) {
                        const j = arr[k];
                        if (j <= i)
                            continue;
                        const bj = bodies[j];
                        const dx = bj.x - bi.x;
                        const dy = bj.y - bi.y;
                        const d2 = dx * dx + dy * dy;

                        let minD = bi.r + bj.r;
                        if (!bi.engaged && !bj.engaged)
                            minD *= 0.55;
                        if (d2 < minD * minD && d2 > 0.0001) {
                            const d = Math.sqrt(d2);
                            const ux = dx / d;
                            const uy = dy / d;
                            const f = (minD - d) * 190;
                            ax[i] -= ux * f;
                            ay[i] -= uy * f;
                            ax[j] += ux * f;
                            ay[j] += uy * f;
                        }

                        if (query && (bi.rank < 0 || bj.rank < 0))
                            continue;
                        const maxD = (bi.r + bj.r) * 1.65;
                        if (d2 >= maxD * maxD)
                            continue;
                        const d = Math.sqrt(d2);
                        const fade = 1 - d / maxD;
                        const q = fade * fade
                            * Math.min(1, bi.sprout) * Math.min(1, bj.sprout);
                        if (q < 0.008 / root.bondMaxAlpha)
                            continue;
                        const bucket = q < 0.15 ? 0 : (q < 0.35 ? 1 : (q < 0.62 ? 2 : 3));
                        const arrB = buckets[bucket];
                        arrB.push(bi.x, bi.y, bj.x, bj.y);
                    }
                }
            }
        }

        // 3) Integrate velocities and grow the splash-in animation.
        const damp = Math.exp(-2.7 * dt);
        const c1 = 1.70158;
        const c3 = c1 + 1;
        const maxSp = 950 * s;
        for (let i = 0; i < n; i++) {
            const p = bodies[i];
            p.vx = (p.vx + ax[i] * dt) * damp;
            p.vy = (p.vy + ay[i] * dt) * damp;
            const sp2 = p.vx * p.vx + p.vy * p.vy;
            if (sp2 > maxSp * maxSp) {
                const sc = maxSp / Math.sqrt(sp2);
                p.vx *= sc;
                p.vy *= sc;
            }
            p.x += p.vx * dt;
            p.y += p.vy * dt;

            const raw = Math.max(0, Math.min(1, (p.age - i * 0.011) / 0.32));
            if (raw <= 0) {
                p.sprout = 0;
            } else {
                const tt = raw - 1;
                p.sprout = 1 + c3 * tt * tt * tt + c1 * tt * tt;
            }
        }

        root.syncDelegates();
        root._bondTick++;
        if (root.time < 1.0 || (root._bondTick % 2) === 0)
            root.syncBonds();
    }

    function syncBonds() {
        const buckets = root.bondBuckets;
        const maxA = root.bondMaxAlpha;
        const steps = root.bondAlphaSteps;
        const accent = root.accentColor;
        const ox = root.centerX;
        const oy = root.centerY;
        const pool = bondLines.count;
        let lineIndex = 0;
        for (let b = 0; b < buckets.length && lineIndex < pool; b++) {
            const arr = buckets[b];
            if (arr.length === 0)
                continue;
            const color = root.colorString(accent, maxA * steps[b]);
            for (let k = 0; k < arr.length && lineIndex < pool; k += 4) {
                const x1 = ox + arr[k];
                const y1 = oy + arr[k + 1];
                const dx = arr[k + 2] - arr[k];
                const dy = arr[k + 3] - arr[k + 1];
                const item = bondLines.itemAt(lineIndex);
                if (item === null)
                    break;
                item.x = x1;
                item.y = y1 - 0.6;
                item.width = Math.sqrt(dx * dx + dy * dy);
                item.rotation = Math.atan2(dy, dx) * 180 / Math.PI;
                item.color = color;
                item.visible = true;
                lineIndex++;
            }
        }
        for (let i = lineIndex; i < root._bondLineCount; i++) {
            const item = bondLines.itemAt(i);
            if (item)
                item.visible = false;
        }
        root._bondLineCount = lineIndex;
    }

    function colorString(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255)
            + "," + Math.round(c.b * 255) + "," + a + ")";
    }

    Timer {
        interval: 33
        repeat: true
        running: root.active && root.apps.length > 0
        onTriggered: root.step()
    }

    // Molecular bonds: a pool of thin rotated rectangles, cheaper than a
    // full-window Canvas repaint under software GL.
    Repeater {
        id: bondLines
        model: 120

        delegate: Rectangle {
            width: 0.001
            height: 1.2
            radius: 0.6
            antialiasing: true
            color: root.accentColor
            visible: false
            transformOrigin: Item.Left
        }
    }

    Repeater {
        id: bubbles
        model: root.apps

        delegate: Item {
            id: bubble

            required property var modelData
            required property int index

            readonly property int appIndex: bubble.index
            readonly property int rank: root.rankOf(bubble.appIndex)
            readonly property bool highlighted: bubble.appIndex === root.hoveredAppIndex
                || bubble.appIndex === root.selectedAppIndex
            readonly property bool matched: bubble.rank >= 0

            property real _sc: -1
            property real _op: -1
            property int _z: -1

            width: root.bubbleSize(bubble.index)
            height: width
            opacity: 0
            scale: 0

            // soft halo behind the highlighted molecule
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 1.55
                height: width
                radius: width / 2
                color: Theme.alpha(Theme.accent, 0.16)
                visible: bubble.highlighted
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theme.alpha(Theme.surface, 0.9)
                border.width: bubble.highlighted ? 2 : 1
                border.color: bubble.highlighted
                    ? Theme.accent
                    : (bubble.matched && root.hasQuery
                        ? Theme.alpha(Theme.accent, 0.6)
                        : Theme.alpha(Theme.border, 0.85))
            }

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: parent.width * 0.62
                height: width
                source: Util.iconSource(bubble.modelData.icon)
                sourceSize.width: Math.round(parent.width * 2)
                sourceSize.height: Math.round(parent.width * 2)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: appIcon.status !== Image.Ready
                text: bubble.modelData.name.length > 0
                    ? bubble.modelData.name.charAt(0).toUpperCase() : "?"
                color: bubble.matched ? Theme.text : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(parent.width * 0.34)
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.appClicked(bubble.appIndex)
                onEntered: root.appHovered(bubble.appIndex)
                onExited: {
                    if (root.hoveredAppIndex === bubble.appIndex)
                        root.appHovered(-1);
                }
            }
        }
    }

    Connections {
        target: bubbles
        function onCountChanged() {
            if (root.active)
                Qt.callLater(root.scheduleReset);
        }
    }
}
