pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

Item {
    id: root
    LyricsText {
        id: lyricsText
    }
    NavigationText {
        id: navigationText
    }
    objectName: "lyrics-panel"
    required property ShellUiContract contract
    property var lyrics: null
    property string trackIdentity: ""
    property bool readerCanSeek: false
    property real readerBottomInset: 100
    property int readerTextSize: 18
    property int drawerWidth: 400
    // The player's lyrics button: where the focus goes when the opener is gone.
    property Item readerFallback: null
    // Where Tab goes when it leaves the last control of the drawer: the player, after the verse line.
    property Item readerExitItem: null
    readonly property bool variantsAvailable: lyrics !== null && typeof lyrics.variants !== "undefined"
    property bool queuedSaveFeedback: false
    readonly property bool variantsPending: variantsAvailable && lyrics.variantsHasPendingChange === true
    readonly property bool reviewSaveAvailable: variantsPending && !lyrics.variantsBusy
    readonly property string queuedFeedbackText: queuedSaveFeedback && variantsAvailable && typeof lyrics.queuedVariantStatusText === "string" ? lyrics.queuedVariantStatusText : ""
    readonly property bool queueVariantActionSupported: variantsAvailable && typeof lyrics.queueVariantAvailable === "boolean"
    readonly property bool queueVariantActionAvailable: queueVariantActionSupported && enabled && lyrics.queueVariantAvailable
    readonly property bool dialogOpen: queryDialog.visible || variantsPanel.visible || variantsPanel.childDialogOpen
    // The focused reader blocks the window shortcuts; the Aurora drawer lets the queue shortcut through.
    readonly property bool readerFocused: reader.visible && reader.activeFocus
    readonly property bool queryOpen: dialogOpen || readerFocused
    readonly property bool synchronizedLyrics: lyrics !== null && lyrics.hasSyncedLyrics
    readonly property bool plainLyrics: lyrics !== null && !lyrics.hasSyncedLyrics && lyrics.plainText.length > 0
    readonly property bool searchAvailable: enabled && lyrics !== null && !lyrics.busy && lyrics.canSearch
    readonly property bool protectedLyrics: lyrics !== null && lyrics.lyricsCopyProtected === true
    readonly property string lyricsAttribution: protectedLyrics ? lyrics.lyricsAttribution : ""
    readonly property bool romajiAvailable: variantsAvailable && !protectedLyrics && (lyrics.romajiSourceRevision ?? "").length > 0
    // Aurora swaps the strip for the verse line; the panel stays as the host of the reader and the dialogs.
    property bool editorial: false
    property bool compact: false
    readonly property bool lineNotice: editorial && (variantsPending || queuedFeedbackText.length > 0)
    readonly property bool lineVisible: editorial && (lineNotice || synchronizedLyrics)
    readonly property Item lineEntryItem: lineVisible ? verseLine.entryItem : null
    readonly property string drawerStatus: {
        if (queuedFeedbackText.length > 0)
            return queuedFeedbackText;
        if (variantsPending && lyrics.variantsStatusText.length > 0)
            return lyrics.variantsStatusText;
        return lyrics && lyrics.statusText.length > 0 ? lyrics.statusText : "";
    }
    readonly property string statusLabel: drawerStatus.length > 0 ? drawerStatus : lyricsText.title
    readonly property string selectedVersionName: {
        if (!variantsAvailable || !lyrics.selectedVariantId)
            return "";
        const found = lyrics.variants.find(variant => variant.id === lyrics.selectedVariantId);
        return found ? (found.name ?? "") : "";
    }
    // The version and the artist; an empty part goes away with its separator.
    readonly property string drawerSubtitle: {
        const artist = lyrics ? (lyrics.artist ?? "") : "";
        if (selectedVersionName.length === 0)
            return artist;
        if (artist.length === 0)
            return lyricsText.versionOnly.arg(selectedVersionName);
        return navigationText.fillTwo(lyricsText.versionAndArtist, selectedVersionName, artist);
    }
    implicitHeight: editorial ? (lineVisible ? verseLine.height + 18 : 0) : (protectedLyrics ? 96 + contract.controlTargetMinimum + contract.spacingUnit : 96)
    Layout.minimumHeight: implicitHeight
    Layout.maximumHeight: implicitHeight
    signal queuedVariantFormClosed
    // The Aurora drawers are exclusive: opening the reader asks the window to close the queue.
    signal queueCloseRequested
    signal readerSeekRequested(int timeMs)
    signal readerTextSizeRequested(int size)
    property bool versionsOpenedForRomaji: false
    property Item readerOpener: null
    property bool readerClosingWithFocus: false
    readonly property Item windowFocusItem: Window.activeFocusItem
    readonly property Item windowRootItem: Window.contentItem
    // Who launched the open dialog from inside the Aurora drawer; the focus goes back to it.
    property Item dialogOpener: null
    readonly property bool readerOpen: reader.visible
    // The persistent player opens the same reader as the panel's own action. The Aurora drawer opens even
    // without lyrics, on its empty state, but only for a current track: a notice alone shows no track.
    property bool hasCurrentTrack: false
    readonly property bool readerAvailable: enabled && (editorial ? (lyrics !== null && hasCurrentTrack) : (synchronizedLyrics || plainLyrics))
    function showReader(opener) {
        if (!readerAvailable)
            return;
        if (reader.visible) {
            // Already open and the focus is elsewhere: take the focus back into the drawer, keep its opener.
            if (editorial)
                reader.focusInside();
            return;
        }
        readerOpener = opener ?? null;
        if (editorial)
            queueCloseRequested();
        reader.open();
    }
    function closeReader() {
        reader.close();
    }
    // Aurora: where the focus goes when the drawer closes while holding it. A new track takes the drawer's opener
    // with it: the player's button is the stable way back.
    function readerReturnItem() {
        return [reader.trackChanged ? null : readerOpener, readerFallback].find(isFocusable) ?? null;
    }

    // The strip buttons and the Aurora verse line share these entry points.
    function openVersions() {
        if (!variantsAvailable || !enabled || !visible)
            return;
        if (!reviewSaveAvailable)
            queuedSaveFeedback = false;
        queryDialog.close();
        variantsPanel.open();
    }

    function openSearch() {
        if (!searchAvailable)
            return;
        queuedSaveFeedback = false;
        variantsPanel.close();
        queryDialog.openForTarget(false, "", lyrics.title, lyrics.artist, lyrics.album ?? "", lyrics.durationMs ?? 0);
    }

    function openRomaji() {
        if (!romajiAvailable || !enabled || (editorial ? dialogOpen : queryOpen))
            return;
        versionsOpenedForRomaji = true;
        queuedSaveFeedback = false;
        variantsPanel.openForRomaji();
    }

    function openAddVersion() {
        if (!variantsAvailable || !enabled || !visible || lyrics.variantsCanEdit !== true)
            return;
        queuedSaveFeedback = false;
        queryDialog.close();
        variantsPanel.openForAdd();
    }

    function isFocusable(item) {
        return item !== null && item !== undefined && item.visible && item.enabled;
    }

    // Aurora: a dialog opened from the drawer hands the focus back to the control that launched it.
    function restoreDrawerFocus() {
        const target = [dialogOpener, reader.versionsControl, reader.searchControl, reader.closeControl].find(isFocusable);
        dialogOpener = null;
        if (target)
            target.forceActiveFocus(Qt.TabFocusReason);
    }

    // Aurora: the dialogs hand the focus back to the verse line.
    function restoreLineFocus() {
        const target = lineEntryItem;
        if (editorial && visible && enabled && target && target.visible && target.enabled)
            target.forceActiveFocus(Qt.TabFocusReason);
    }

    function openLyricFind() {
        if (root.enabled && root.protectedLyrics)
            Qt.openUrlExternally("https://www.lyricfind.com/");
    }

    function openQueuedVariant(occurrenceId, displayTitle) {
        if (!queueVariantActionAvailable || queryOpen)
            return;
        if (typeof lyrics.openQueuedManager === "function")
            variantsPanel.openQueuedManager(occurrenceId, displayTitle);
        else
            variantsPanel.openQueuedForm(occurrenceId, displayTitle);
    }

    onTrackIdentityChanged: {
        if (!variantsPending)
            queuedSaveFeedback = false;
        if (reader && reader.visible)
            reader.trackChanged = true;
        if (queryDialog && !queryDialog.queuedTarget)
            queryDialog.close();
        if (variantsPanel && !variantsPanel.managingQueue)
            variantsPanel.close();
        if (reader)
            reader.close();
    }
    onLyricsChanged: {
        queuedSaveFeedback = false;
        if (queryDialog)
            queryDialog.close();
        if (variantsPanel)
            variantsPanel.close();
        if (reader)
            reader.close();
    }
    onVisibleChanged: {
        if (!visible && queryDialog && !queryDialog.queuedTarget)
            queryDialog.close();
        if (!visible && variantsPanel && !variantsPanel.managingQueue)
            variantsPanel.close();
        if (!visible && reader)
            reader.close();
    }
    onEnabledChanged: {
        if (!enabled && queryDialog)
            queryDialog.close();
        if (!enabled && variantsPanel)
            variantsPanel.close();
        if (!enabled && reader)
            reader.close();
    }

    LyricsLine {
        id: verseLine
        y: 6
        width: root.width
        contract: root.contract
        compact: root.compact
        notice: root.lineNotice
        verseAvailable: root.synchronizedLyrics
        currentLine: root.lyrics ? root.lyrics.currentLine : ""
        nextLine: root.lyrics ? (root.lyrics.nextLine ?? "") : ""
        statusText: root.statusLabel
        reviewAvailable: root.reviewSaveAvailable
        visible: root.lineVisible
        onOpenRequested: opener => root.showReader(opener)
        onReviewRequested: root.openVersions()
    }

    ColumnLayout {
        anchors.fill: parent
        visible: !root.editorial
        spacing: root.contract.spacingUnit
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.contract.controlTargetMinimum
            spacing: root.contract.spacingUnit * 2

            Text {
                objectName: "lyrics-status"
                Layout.fillWidth: true
                text: root.statusLabel
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.contract.textSecondaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            AccessibleTransportButton {
                id: romajiButton
                objectName: "lyrics-generate-romaji"
                contract: root.contract
                text: lyricsText.generateRomaji
                Accessible.description: root.romajiAvailable ? (root.lyrics.romajiStatusText ?? "") : ""
                visible: root.romajiAvailable
                enabled: visible && root.enabled
                onClicked: root.openRomaji()
            }
            AccessibleTransportButton {
                id: versionsButton
                objectName: "lyrics-versions"
                contract: root.contract
                text: root.reviewSaveAvailable ? lyricsText.reviewSave : lyricsText.versions
                accessibleName: root.reviewSaveAvailable ? lyricsText.reviewLyricsSave : lyricsText.versionsTitle
                Layout.preferredHeight: root.contract.controlTargetMinimum
                visible: root.variantsAvailable
                enabled: visible && root.enabled
                onClicked: root.openVersions()
            }
            AccessibleTransportButton {
                id: openReader
                objectName: "lyrics-open-reader"
                contract: root.contract
                text: lyricsText.open
                visible: root.synchronizedLyrics || root.plainLyrics
                enabled: visible && root.enabled
                onClicked: {
                    if (enabled)
                        reader.open();
                }
            }
            AccessibleTransportButton {
                id: searchButton
                objectName: "lyrics-search"
                contract: root.contract
                text: lyricsText.search
                accessibleName: lyricsText.searchOnline
                Layout.preferredHeight: root.contract.controlTargetMinimum
                enabled: root.searchAvailable
                onClicked: root.openSearch()
            }
        }
        Text {
            objectName: "lyrics-current-line"
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.synchronizedLyrics
            text: root.lyrics ? root.lyrics.currentLine : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.bold: true
            font.pixelSize: root.contract.typeSubtitle
            color: root.contract.textPrimaryColor
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
        Text {
            Layout.fillWidth: true
            visible: root.synchronizedLyrics && text.length > 0
            text: root.lyrics ? (root.lyrics.nextLine ?? "") : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: root.contract.textSecondaryColor
            Accessible.ignored: true
        }
        ScrollView {
            id: plainArea
            objectName: "lyrics-plain-scroll"
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.plainLyrics && !root.protectedLyrics
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical: AccessibleScrollBar {
                contract: root.contract
            }

            TextArea {
                objectName: "lyrics-plain-text"
                width: plainArea.availableWidth
                text: root.lyrics && !root.protectedLyrics ? root.lyrics.plainText : ""
                textFormat: Text.PlainText
                readOnly: true
                selectByMouse: true
                activeFocusOnTab: root.plainLyrics
                wrapMode: TextEdit.Wrap
                color: root.contract.textPrimaryColor
                selectionColor: root.contract.accentColor
                selectedTextColor: root.contract.accentTextColor
                Accessible.id: objectName
                Accessible.name: lyricsText.unsynchronized
                background: Rectangle {
                    color: "transparent"
                    radius: root.contract.radiusSmall
                    border.width: parent.activeFocus ? 3 : 0
                    border.color: root.contract.focusColor
                }
            }
        }
        ScrollView {
            id: protectedPlainArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.plainLyrics && root.protectedLyrics
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical: AccessibleScrollBar {
                contract: root.contract
            }
            Text {
                objectName: "lyrics-protected-plain-text"
                width: protectedPlainArea.availableWidth
                text: root.plainLyrics && root.protectedLyrics ? root.lyrics.plainText : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.contract.textPrimaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.synchronizedLyrics && !root.plainLyrics
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.protectedLyrics
            ScrollView {
                id: providerCreditArea
                objectName: "lyrics-provider-credit-scroll"
                Layout.fillWidth: true
                Layout.preferredHeight: root.contract.controlTargetMinimum
                Layout.maximumHeight: root.contract.controlTargetMinimum
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: root.contract
                }
                Text {
                    objectName: "lyrics-provider-credit"
                    width: providerCreditArea.availableWidth
                    text: root.lyricsAttribution
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.contract.textSecondaryColor
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
            }
            AccessibleTransportButton {
                objectName: "lyrics-provider-link"
                contract: root.contract
                text: lyricsText.lyricFind
                Layout.preferredHeight: root.contract.controlTargetMinimum
                onClicked: root.openLyricFind()
            }
        }
    }

    LyricsReader {
        id: reader
        contract: root.contract
        verses: root.lyrics ? (root.lyrics.readerVerses ?? []) : []
        activeVerse: root.lyrics ? (root.lyrics.activeReaderVerse ?? -1) : -1
        synchronizedLyrics: root.synchronizedLyrics
        plainText: root.lyrics ? root.lyrics.plainText : ""
        copyProtected: root.protectedLyrics
        attribution: root.lyricsAttribution
        canSeek: root.enabled && root.readerCanSeek
        trackIdentity: root.trackIdentity
        textSize: root.readerTextSize
        transportInset: Math.ceil(root.readerBottomInset)
        editorial: root.editorial
        drawerWidth: root.drawerWidth
        eyebrow: root.synchronizedLyrics ? lyricsText.synchronizedEyebrow : lyricsText.lyricsEyebrow
        drawerTitle: root.lyrics ? (root.lyrics.title ?? "") : ""
        subtitle: root.drawerSubtitle
        statusText: root.drawerStatus
        versionsAvailable: root.variantsAvailable
        reviewAvailable: root.reviewSaveAvailable
        searchAvailable: root.searchAvailable
        romajiAvailable: root.romajiAvailable
        romajiDescription: root.romajiAvailable ? (root.lyrics.romajiStatusText ?? "") : ""
        addVersionAvailable: root.variantsAvailable && root.lyrics.variantsCanEdit === true
        onVersionsRequested: opener => {
            root.dialogOpener = opener;
            root.openVersions();
        }
        onSearchRequested: opener => {
            root.dialogOpener = opener;
            root.openSearch();
        }
        onRomajiRequested: opener => {
            root.dialogOpener = opener;
            root.openRomaji();
        }
        onAddVersionRequested: opener => {
            root.dialogOpener = opener;
            root.openAddVersion();
        }
        onSeekRequested: timeMs => root.readerSeekRequested(timeMs)
        onAttributionRequested: root.openLyricFind()
        onFocusLeft: forward => {
            // Forward: the player. Backward: the verse line, or the player's lyrics button without one.
            const target = (forward ? [root.readerExitItem, root.readerFallback] : [root.lineEntryItem, root.readerFallback]).find(root.isFocusable);
            if (target)
                target.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
        }
        onTextSizeRequested: size => root.readerTextSizeRequested(size)
        onAboutToHide: {
            // Measured in Qt 6.11: by aboutToHide a popup that held the focus has already dropped it to the
            // window's root item. Any other item means the focus works outside the drawer, and stays there.
            const focusItem = root.windowFocusItem;
            root.readerClosingWithFocus = !focusItem || focusItem === root.windowRootItem;
        }
        onClosed: {
            const target = root.readerReturnItem();
            root.readerOpener = null;
            root.dialogOpener = null;
            if (root.editorial) {
                if (!root.readerClosingWithFocus)
                    return;
                if (target)
                    target.forceActiveFocus(Qt.TabFocusReason);
                else
                    root.restoreLineFocus();
            } else if (openReader.enabled)
                openReader.forceActiveFocus(Qt.TabFocusReason);
        }
    }

    LyricsVariantsPanel {
        id: variantsPanel
        contract: root.contract
        lyrics: root.variantsAvailable ? root.lyrics : null
        trackIdentity: root.trackIdentity
        enabled: root.enabled
        queuedFeedbackText: root.queuedFeedbackText
        onRecordingSearchRequested: (token, title, artist, album, durationMs, displayTitle) => queryDialog.openForTarget(true, token, title, artist, album, durationMs, displayTitle)
        onQueuedFormClosed: submitted => {
            if (submitted)
                root.queuedSaveFeedback = true;
            root.queuedVariantFormClosed();
        }
        onClosed: {
            const returnToRomaji = root.versionsOpenedForRomaji;
            root.versionsOpenedForRomaji = false;
            if (queryDialog.managedTarget)
                queryDialog.close();
            if (!root.variantsPending)
                root.queuedSaveFeedback = false;
            if (root.editorial && reader.visible) {
                root.restoreDrawerFocus();
            } else if (root.visible && root.enabled && versionsButton.visible) {
                const opener = returnToRomaji && romajiButton.visible ? romajiButton : versionsButton;
                opener.forceActiveFocus(Qt.TabFocusReason);
            } else if (root.variantsAvailable) {
                root.restoreLineFocus();
            }
        }
    }

    LyricsSearchDialog {
        id: queryDialog
        contract: root.contract
        lyrics: root.lyrics
        trackIdentity: root.trackIdentity
        hostEnabled: root.enabled
        hostVisible: root.visible
        searchAvailable: root.searchAvailable
        variantsOpen: variantsPanel.opened
        variantsManagerToken: variantsPanel.managerToken
        onClosed: {
            const returnToManager = queryDialog.managedTarget && variantsPanel.opened && queryDialog.backend === root.lyrics;
            queryDialog.releaseTarget();
            if (returnToManager)
                variantsPanel.focusRecordingSearch();
            else if (root.editorial && reader.visible)
                root.restoreDrawerFocus();
            else if (!root.editorial && root.visible && searchButton.enabled)
                searchButton.forceActiveFocus(Qt.TabFocusReason);
            else
                root.restoreLineFocus();
        }
    }
}
