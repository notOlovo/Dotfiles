import QtQuick
import qs.cards

// Widget layout. Used both on the wallpaper and in the overlay (Win+D).
// Drawn in "design" coordinates and scaled down as a whole on small screens
// (e.g. the 1133×744 iPad virtual monitor), so cards don't overlap.
Item {
    id: root

    readonly property int marginTop: 64      // below Waybar
    readonly property int marginSide: 48
    readonly property int marginBottom: 40
    readonly property int cardWidth: 380     // all cards share one width
    readonly property int gap: 18

    // Two columns: the clock with its ArchWiki article on the left, cards on the right
    readonly property int minWidth: clock.width + gap * 4 + cardWidth + marginSide * 2
    readonly property real contentBottom: Math.max(rightColumn.y + rightColumn.height, clock.y + clock.height)

    readonly property real fit: Math.min(1, width / minWidth, height / (contentBottom + marginBottom))

    Item {
        id: canvas
        width: root.width / root.fit
        height: root.height / root.fit
        scale: root.fit
        transformOrigin: Item.TopLeft

        // ---- Top left: clock and ArchWiki ----
        ClockCard {
            id: clock
            revealDelay: 0
            x: root.marginSide
            y: root.marginTop
        }

        // ---- Right: weather, system, player (the player shows only while something plays) ----
        Column {
            id: rightColumn
            x: canvas.width - width - root.marginSide
            y: root.marginTop
            spacing: root.gap

            WeatherCard   { width: root.cardWidth; revealDelay: 70 }
            ResourcesCard { width: root.cardWidth; revealDelay: 170 }
            PlayerCard    { width: root.cardWidth; revealDelay: 260 }
        }
    }
}
