pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// Aurora modal dialog: scrim over the whole window, elevated surface, title
// (with optional overline, subtitle and leading item), scrollable content
// and right-aligned actions. Returns focus to whoever opened it.
// Header, body and footer sit in a single column, in visual order: that is the
// Tab and reading order.
Dialog {
    id: dialog

    required property ShellUiContract contract
    required property string controlId
    property bool closable: true
    property int preferredWidth: 480
    // Height the dialog does not exceed, besides the window; without a cap, only the window limits it.
    property real maximumHeight: Infinity
    // Short line above the title and sentence below it, both from the catalog of whoever uses it; empty, they disappear.
    property string eyebrow: ""
    property string subtitle: ""
    // Name of the subtitle, for whoever pins it with today's id.
    property string subtitleObjectName: "dialog-subtitle"
    property int titleSize: contract.typeSection
    // Item to the left of the title block, such as an avatar; empty, it takes no space.
    property alias headerLeading: leadingSlot.data
    property string closeText: controlsText.close
    property string closeObjectName: controlId + "-close"
    property string scrollObjectName: "dialog-scroll"
    readonly property alias closeItem: closeButton
    // False when whoever uses it returns focus on its own on close. Even when false, if focus is still in the
    // dialog on close, Qt returns it by itself: to the popup open below or to the item that had focus in the window.
    // The dialog returns focus only once: previousFocus is null after use.
    property bool restoresFocus: true
    // Body content, which scrolls when it exceeds the available height.
    default property alias content: bodyColumn.data
    // Footer buttons, right-aligned.
    property alias actions: footerRow.data

    property Item previousFocus: null
    // Control that receives focus on open. Empty, it is the first control of the
    // body, then the close button and finally the footer's first action.
    property Item initialFocusItem: null

    readonly property real margin: 24
    // Space of the focus ring around a control: 2 px of slack plus the ring.
    readonly property real ringRoom: contract.focusRingWidth + 2

    ControlsText {
        id: controlsText
    }

    // Popup carries no Accessible; the controlId stays in the objectName.
    objectName: controlId
    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    closePolicy: Popup.CloseOnEscape
    padding: 0
    width: Math.min(preferredWidth, parent ? parent.width - 2 * margin : preferredWidth)
    height: Math.min(implicitHeight, parent ? parent.height - 2 * margin : implicitHeight, maximumHeight)

    onAboutToShow: previousFocus = parent ? parent.Window.activeFocusItem : null
    onOpened: {
        const target = initialFocusItem ? initialFocusItem : firstFocusTarget();
        if (target)
            target.forceActiveFocus(Qt.OtherFocusReason);
    }
    onClosed: {
        // Not onto an item of a page that went away while the dialog was open: the open page keeps the focus.
        if (restoresFocus && previousFocus && previousFocus.visible)
            previousFocus.forceActiveFocus();
        previousFocus = null;
    }

    function contains(area, item) {
        for (let node = item; node; node = node.parent) {
            if (node === area)
                return true;
        }
        return false;
    }
    function firstInside(area) {
        const next = area.nextItemInFocusChain(true);
        return next && contains(area, next) ? next : null;
    }
    // Scrolls the body until the focused control, with its ring, is fully in view.
    // A control with its own scrolling (the text area) names the frame, which is what
    // shows; the text behind it grows with the content. The scroll stays within the limits.
    function reveal(item) {
        if (!item || !contains(bodyColumn, item))
            return;
        const view = scroll.contentItem as Flickable;
        if (!view)
            return;
        const shown = item.revealItem ? item.revealItem : item;
        const top = shown.mapToItem(view.contentItem, 0, 0).y - ringRoom;
        const bottom = top + shown.height + 2 * ringRoom;
        const last = Math.max(0, view.contentHeight - view.height);
        if (top < view.contentY)
            view.contentY = Math.max(0, top);
        else if (bottom > view.contentY + view.height)
            view.contentY = Math.min(last, bottom - view.height);
    }
    function firstFocusTarget() {
        const body = firstInside(bodyColumn);
        if (body)
            return body;
        if (closeButton.visible)
            return closeButton;
        return firstInside(footerRow);
    }

    Overlay.modal: Rectangle {
        objectName: "dialog-scrim"
        color: dialog.contract.scrimColor
    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: dialog.contract.panelTransitionMs
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: dialog.contract.panelTransitionMs
        }
    }

    background: Rectangle {
        radius: dialog.contract.radiusLarge
        color: dialog.contract.highContrast ? dialog.contract.canvasColor : dialog.contract.surfaceRaisedColor
        border.width: dialog.contract.highContrast ? 2 : 0
        border.color: dialog.contract.textPrimaryColor

        AuroraShadow {
            contract: dialog.contract
            radius: parent.radius
        }
        // A press on the dialog stays in it. A control made of a handler, like a key option, accepts the point without
        // holding it; without this guard, the press would continue to the handlers below: the dialog below or the window.
        // The guard holds the point nobody in the dialog held and yields it to no handler; the controls and the
        // dialog's scrolling, which take the point first or grab it as an item, stay the same.
        TapHandler {
            acceptedButtons: Qt.AllButtons
            gesturePolicy: TapHandler.WithinBounds
            grabPermissions: PointerHandler.ApprovesTakeOverByItems
        }
    }

    // Header and footer live inside the content, not in the Dialog's areas.
    header: null
    footer: null

    contentItem: ColumnLayout {
        spacing: 0

        RowLayout {
            objectName: "dialog-header"
            // The gaps live in the margins below: a visible slot with nothing in it would still take a spacing.
            spacing: 0
            Layout.fillWidth: true

            Item {
                id: leadingSlot
                // Only a shown child gives the slot its size, so an invisible one reserves nothing.
                readonly property bool shown: visibleChildren.length > 0
                implicitWidth: childrenRect.width
                implicitHeight: childrenRect.height
                Layout.preferredWidth: shown ? implicitWidth : 0
                Layout.preferredHeight: shown ? implicitHeight : 0
                Layout.alignment: Qt.AlignTop
                Layout.leftMargin: shown ? dialog.margin : 0
                Layout.topMargin: shown ? 20 : 0
                Layout.bottomMargin: shown ? 8 : 0
                Layout.rightMargin: shown ? 16 : 0
            }

            ColumnLayout {
                spacing: 4
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.leftMargin: leadingSlot.shown ? 0 : dialog.margin
                Layout.topMargin: 20
                Layout.bottomMargin: 8
                Layout.rightMargin: dialog.closable ? 8 : dialog.margin

                Text {
                    objectName: "dialog-eyebrow"
                    visible: text.length > 0
                    text: dialog.eyebrow
                    textFormat: Text.PlainText
                    color: dialog.contract.accentColor
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeEyebrow
                    font.letterSpacing: 1.2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                // The title wraps: the confirmation question names what goes away.
                // Three lines with an ellipsis are only a guard.
                Text {
                    objectName: "dialog-title"
                    text: dialog.title
                    // Titles name what they act on (a playlist, a track): those names stay literal.
                    textFormat: Text.PlainText
                    color: dialog.contract.textPrimaryColor
                    font.family: dialog.contract.headingFontFamily
                    font.pixelSize: dialog.titleSize
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                    Layout.fillWidth: true
                }
                Text {
                    objectName: dialog.subtitleObjectName
                    visible: text.length > 0
                    text: dialog.subtitle
                    textFormat: Text.PlainText
                    color: dialog.contract.textSecondaryColor
                    font.family: dialog.contract.bodyFontFamily
                    font.pixelSize: dialog.contract.typeBody
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
            AuroraIconButton {
                id: closeButton
                visible: dialog.closable
                contract: dialog.contract
                controlId: dialog.closeObjectName
                iconName: "close"
                text: dialog.closeText
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 12
                Layout.rightMargin: 12
                onClicked: dialog.close()
            }
        }

        ScrollView {
            id: scroll
            objectName: dialog.scrollObjectName
            // Tab in a tall dialog brings the focused control into view.
            readonly property Item focusedItem: Window.activeFocusItem
            onFocusedItemChanged: dialog.reveal(focusedItem)
            clip: true
            contentWidth: availableWidth
            contentHeight: bodyColumn.implicitHeight + 2 * dialog.ringRoom
            implicitHeight: contentHeight + topPadding + bottomPadding
            leftPadding: dialog.margin - dialog.ringRoom
            rightPadding: dialog.margin - dialog.ringRoom
            topPadding: 0
            bottomPadding: 16 - dialog.ringRoom
            Layout.fillWidth: true
            Layout.fillHeight: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            // The bar runs on the right margin, outside the body, like the style's.
            ScrollBar.vertical: AccessibleScrollBar {
                objectName: "dialog-scrollbar"
                contract: dialog.contract
                parent: scroll
                x: scroll.mirrored ? 0 : scroll.width - width
                y: scroll.topPadding
                height: scroll.availableHeight
            }

            // The scroll clips in its interior: the body is inset enough
            // for the controls' focus ring to fit inside the clip.
            Column {
                id: bodyColumn
                x: dialog.ringRoom
                y: dialog.ringRoom
                width: scroll.availableWidth - 2 * dialog.ringRoom
                spacing: 12
            }
        }

        Item {
            objectName: "dialog-footer"
            implicitHeight: footerRow.children.length > 0 ? footerRow.implicitHeight + 24 : 0
            visible: footerRow.children.length > 0
            Layout.fillWidth: true

            Rectangle {
                width: parent.width
                height: 1
                color: dialog.contract.dividerColor
            }
            RowLayout {
                id: footerRow
                anchors.right: parent.right
                anchors.rightMargin: dialog.margin
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
            }
        }
    }
}
