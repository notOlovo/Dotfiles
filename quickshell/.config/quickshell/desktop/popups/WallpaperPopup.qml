import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

// Wallpaper picker: pages of thumbnails, flipped with arrows, the wheel or the keyboard
Card {
    id: root
    title: I18n.t("wallpaper", "обои")
    iconCode: 0xF0E09
    color: Theme.alpha(Theme.base, 0.94)
    focus: true

    // Grid size
    readonly property int columns: 4
    readonly property int rows: 3
    readonly property int cellWidth: 230
    readonly property int thumbHeight: Math.round((cellWidth - 12) * 10 / 16)
    readonly property int cellHeight: thumbHeight + 34
    readonly property int gap: 8

    readonly property string script: Quickshell.shellDir + "/scripts/wallpaper.sh"

    property var walls: []            // [{ current, path, thumb, name }]
    property bool loaded: false
    property int index: 0             // the selected wallpaper; its page is the one shown

    readonly property int perPage: columns * rows
    readonly property int pages: Math.max(1, Math.ceil(walls.length / perPage))
    readonly property int page: Math.floor(index / perPage)
    readonly property var shown: walls.slice(page * perPage, (page + 1) * perPage)

    Process {
        running: true
        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.walls = text.split("\n").filter(l => l).map(l => {
                    const [current, path, thumb] = l.split("\t");
                    return { current: current === "1", path, thumb, name: path.split("/").pop().replace(/\.[^.]+$/, "") };
                });
                root.index = Math.max(0, root.walls.findIndex(w => w.current));
                root.loaded = true;
            }
        }
    }

    function select(i) {
        if (walls.length) index = Math.max(0, Math.min(walls.length - 1, i));
    }

    // Flip the page, keeping the selection in the same cell
    function flip(step) {
        const p = page + step;
        if (p >= 0 && p < pages) select(p * perPage + index % perPage);
    }

    function apply(w) {
        Popups.launch([script, "set", w.path]);
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left:     select(index - 1); break;
        case Qt.Key_Right:    select(index + 1); break;
        case Qt.Key_Up:       if (index >= columns) select(index - columns); break;
        case Qt.Key_Down:     select(index + columns); break;
        case Qt.Key_PageUp:   flip(-1); break;
        case Qt.Key_PageDown: flip(1); break;
        case Qt.Key_Home:     select(0); break;
        case Qt.Key_End:      select(walls.length - 1); break;
        case Qt.Key_Return:
        case Qt.Key_Enter:    if (walls[index]) apply(walls[index]); break;
        default: return;
        }
        event.accepted = true;
    }

    component PageArrow: Rectangle {
        id: arrow
        property int step: 1
        readonly property bool usable: root.page + step >= 0 && root.page + step < root.pages

        implicitWidth: 36
        Layout.fillHeight: true
        radius: 8
        opacity: usable ? 1 : 0.3
        color: usable && arrowMa.containsMouse ? Theme.alpha(Theme.overlay, 0.8) : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }

        Txt {
            anchors.centerIn: parent
            text: Theme.icon(arrow.step < 0 ? 0xF0141 : 0xF0142)
            font.pixelSize: 26
            color: arrow.usable && arrowMa.containsMouse ? Theme.bright : Theme.subtle
        }
        MouseArea {
            id: arrowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: arrow.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.flip(arrow.step)
        }
    }

    // ---------- Arrow · page · arrow ----------
    RowLayout {
        spacing: 10

        PageArrow { step: -1 }

        // Fixed size: the menu doesn't jump on a half-empty last page
        Item {
            implicitWidth: root.columns * root.cellWidth + (root.columns - 1) * root.gap
            implicitHeight: root.rows * root.cellHeight + (root.rows - 1) * root.gap

            // One page per wheel notch; touchpad deltas add up
            WheelHandler {
                property real acc: 0
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    acc += event.angleDelta.y || event.angleDelta.x;
                    if (Math.abs(acc) < 120) return;
                    root.flip(acc > 0 ? -1 : 1);
                    acc = 0;
                }
            }

            Grid {
                id: grid
                columns: root.columns
                spacing: root.gap

                Repeater {
                    model: root.shown

                    Rectangle {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool selected: root.index % root.perPage === index

                        width: root.cellWidth
                        height: root.cellHeight
                        radius: 8
                        color: modelData.current ? Theme.alpha(Theme.blue, 0.12)
                             : selected || cellMa.containsMouse ? Theme.alpha(Theme.overlay, 0.8) : "transparent"
                        border.width: selected || modelData.current ? 1 : 0
                        border.color: selected ? Theme.blue : Theme.alpha(Theme.blue, 0.4)

                        Image {
                            id: thumb
                            x: 6; y: 6
                            width: parent.width - 12
                            height: root.thumbHeight
                            source: "file://" + cell.modelData.thumb.split("/").map(encodeURIComponent).join("/")
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }

                        Txt {
                            anchors { left: parent.left; right: parent.right; top: thumb.bottom; bottom: parent.bottom; margins: 6; topMargin: 0; bottomMargin: 0 }
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: (cell.modelData.current ? Theme.icon(0xF012C) + " " : "") + cell.modelData.name
                            textFormat: Text.PlainText
                            color: cell.modelData.current ? Theme.blue
                                 : cell.selected || cellMa.containsMouse ? Theme.bright : Theme.subtle
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: cellMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.apply(cell.modelData)
                        }
                    }
                }
            }

            Txt {
                anchors.centerIn: parent
                visible: root.walls.length === 0
                text: root.loaded ? I18n.t("no images in ~/dotfiles/wallpaper", "в ~/dotfiles/wallpaper нет картинок")
                                  : I18n.t("loading…", "загрузка…")
                color: Theme.muted
            }
        }

        PageArrow { step: 1 }
    }

    // ---------- Page number + hint ----------
    Txt {
        Layout.alignment: Qt.AlignHCenter
        text: (root.page + 1) + " / " + root.pages
        color: Theme.subtle
        font.pixelSize: 12
    }
    Txt {
        Layout.alignment: Qt.AlignHCenter
        text: I18n.t("click / ↵ — set   ·   ←↑↓→ — select   ·   wheel / PgUp PgDn — page   ·   Esc — close",
                     "клик / ↵ — поставить   ·   ←↑↓→ — выбрать   ·   колесо / PgUp PgDn — страница   ·   Esc — закрыть")
        color: Theme.muted
        font.pixelSize: 10
    }
}
