// Kto teraz nagrywa: strumienie PipeWire typu Stream/Input (mikrofon, kamera).
// Przechwytywanie wyjścia (stream.capture.sink, np. wizualizery) się nie liczy.
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Item {
    id: root
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream)
    // lista nazw apek, które używają mikrofonu albo kamery
    readonly property var apps: {
        const out = []
        for (const n of streams) {
            const p = n.properties || {}
            const cls = p["media.class"] || ""
            if (!cls.startsWith("Stream/Input")) continue
            if (p["stream.capture.sink"] === "true" || p["stream.monitor"] === "true") continue
            const name = p["application.name"] || n.description || n.name
            if (name && out.indexOf(name) < 0) out.push(name)
        }
        return out
    }
    readonly property bool active: apps.length > 0

    PwObjectTracker { objects: root.streams }
}
