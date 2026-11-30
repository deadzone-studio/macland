// Widget „Zdjęcia” (small/medium/large): zdjęcie z folderu na całą kartę, co kilka minut następne, płynne przenikanie.
// Folder: Settings.photoFolder (gdy Ustawienia dostaną to pole), inaczej $MACLAND_PHOTOS, inaczej ~/Obrazy, inaczej ~/Pictures.
// Szuka do 2 poziomów w głąb, pomija ukryte foldery i zrzuty ekranu. Klik = następne zdjęcie.
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import ".."

WidgetCard {
    id: root
    size: "medium"
    padding: 0
    status: scan.running && photos.length === 0 ? "loading" : photos.length > 0 ? "ok" : "empty"
    message: status !== "empty" ? ""
        : folder === "" ? I18n.t("Brak folderu ze zdjęciami. Wybierzesz go później w Ustawieniach.",
                                 "No photo folder. You’ll pick one later in Settings.")
        : I18n.t("Brak zdjęć w ", "No photos in ") + root.shortPath(folder)
          + (compact ? "" : I18n.t(". Folder zmienisz w Ustawieniach.", ". Change the folder in Settings."))

    // co ile minut następne zdjęcie
    property int intervalMin: 5

    readonly property string home: Quickshell.env("HOME") || ""
    // folder wybrany przez usera; pusty = szukamy domyślnego
    property string chosen: (Settings.photoFolder || Quickshell.env("MACLAND_PHOTOS") || "")
    property string folder: ""
    property var photos: []
    property int index: -1
    // która z dwóch warstw jest na wierzchu (przenikanie)
    property bool frontA: true

    function shortPath(p) { return home !== "" && p.startsWith(home) ? "~" + p.substring(home.length) : p }

    function rescan() {
        scan.running = false;
        scan.running = true;
    }
    onChosenChanged: rescan()
    Component.onCompleted: rescan()

    // wybór folderu i lista zdjęć jednym poleceniem: pierwsza linia = folder, reszta = pliki
    Process {
        id: scan
        command: ["sh", "-c",
            "d=\"$1\"; " +
            "if [ -z \"$d\" ]; then for c in \"$(xdg-user-dir PICTURES 2>/dev/null)\" \"$HOME/Obrazy\" \"$HOME/Pictures\"; do " +
            "  [ -n \"$c\" ] && [ \"$c\" != \"$HOME\" ] && [ -d \"$c\" ] && { d=\"$c\"; break; }; done; fi; " +
            "[ -d \"$d\" ] || { echo; exit 0; }; echo \"$d\"; " +
            "find \"$d\" -maxdepth 3 \\( -name '.*' -o -iname 'screenshots' -o -iname 'zrzuty*' \\) -prune -o " +
            "-type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -size +20k -print 2>/dev/null | head -n 2000",
            "sh", root.chosen]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                root.folder = (lines.shift() || "").trim();
                const list = lines.filter(l => l !== "");
                // tasowanie, żeby kolejność nie szła po nazwach
                for (let i = list.length - 1; i > 0; i--) {
                    const j = Math.floor(Math.random() * (i + 1));
                    const t = list[i]; list[i] = list[j]; list[j] = t;
                }
                root.photos = list;
                root.index = -1;
                layerA.source = ""; layerB.source = "";
                if (list.length > 0) root.next();
            }
        }
    }

    function next() {
        if (photos.length === 0) return;
        index = (index + 1) % photos.length;
        const url = "file://" + photos[index];
        // nowe zdjęcie ładuje się do ukrytej warstwy; przenikanie startuje, gdy jest gotowe
        if (frontA) layerB.source = url; else layerA.source = url;
    }

    Timer {
        running: root.photos.length > 1 && root.visible
        interval: root.intervalMin * 60 * 1000
        repeat: true
        onTriggered: root.next()
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: "transparent"

        Image {
            id: layerA
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(root.width * 2, root.height * 2)
            opacity: root.frontA ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.anim * 5; easing.type: Theme.animEasing } }
            onStatusChanged: {
                if (status === Image.Ready && !root.frontA) root.frontA = true;
                else if (status === Image.Error) root.skip();
            }
        }
        Image {
            id: layerB
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(root.width * 2, root.height * 2)
            opacity: root.frontA ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.anim * 5; easing.type: Theme.animEasing } }
            onStatusChanged: {
                if (status === Image.Ready && root.frontA) root.frontA = false;
                else if (status === Image.Error) root.skip();
            }
        }

        // przyciemnienie dołu pod podpis (medium/large)
        Rectangle {
            visible: !root.compact
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 44
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
            }
        }
        Text {
            visible: !root.compact && root.index >= 0
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
            text: root.index >= 0 ? root.shortPath(root.photos[root.index].substring(0, root.photos[root.index].lastIndexOf("/"))) : ""
            elide: Text.ElideMiddle
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: root.photos.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.next()
        }
    }

    // plik zniknął albo jest uszkodzony: wyrzuć z listy i weź następny
    property int skips: 0
    function skip() {
        if (index < 0 || photos.length === 0) return;
        const list = photos.slice();
        list.splice(index, 1);
        index--;
        photos = list;
        if (++skips < 20) next();
    }

    // obwódka szkła nad zdjęciem
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.glassStroke
    }
}
