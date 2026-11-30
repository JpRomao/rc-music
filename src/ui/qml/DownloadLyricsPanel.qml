pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// A letra de uma faixa baixada: busca, resultados em lista, colar e o lote do Letras. O × só fecha a prévia, sem
// concluir a revisão; quem abriu recebe o foco de volta pelo restoreFocusItem.
// Um botão principal por vez: salvar quando há o que salvar (ou no modo colar), senão buscar.
AuroraDialog {
    id: root
    LyricsText {
        id: lyricsText
    }
    property var backend: null
    property Item restoreFocusItem: null
    property var requestOwner: null
    property string previewToken: ""
    property string queryTitle: ""
    property string queryArtist: ""
    property bool recordingMode: false
    property string recordingQueryTitle: ""
    property string recordingQueryArtist: ""
    property string selectedRecordingId: ""
    property int selectedRecordingFormat: -1
    property int selectedCandidateIndex: -1
    property bool initializing: false
    property bool pasteMode: false
    property bool pasteFromLetras: false
    property var stagedVersions: []
    property var draftOwner: null
    property string draftToken: ""
    property var discardTarget: null
    property bool discardRevoked: false
    readonly property bool requestCurrent: requestOwner !== null && requestOwner === backend && previewToken.length > 0 && requestOwner.hasRequest && requestOwner.requestToken === previewToken
    readonly property bool actionsCurrent: opened && enabled && requestCurrent
    readonly property string pendingDiscardToken: requestCurrent && !requestOwner.busy && typeof requestOwner.pendingDiscardToken === "string" ? requestOwner.pendingDiscardToken : ""
    readonly property bool discardTargetCurrent: actionsCurrent && discardTarget !== null && discardTarget.owner === requestOwner && discardTarget.requestToken === previewToken && discardTarget.token === pendingDiscardToken
    readonly property bool pasteAvailable: requestCurrent && requestOwner.canSavePasted === true
    readonly property bool hasLyricsPage: requestCurrent && requestOwner.hasLyricsPage === true
    readonly property bool versionFieldsEditable: actionsCurrent && (pasteMode ? pasteAvailable : (!protectedLyrics || recordingMode) && !requestOwner.busy)
    readonly property var versionKinds: ["original", "romanized", "translation"]
    readonly property string versionKind: versionKinds[kindField.currentIndex] ?? ""
    readonly property bool draftReady: nameField.text.trim().length > 0 && versionKind.length > 0 && pastedField.text.trim().length > 0
    readonly property bool draftEmpty: !pastedField.text.trim() && !nameField.text.trim() && !languageField.text.trim() && !scriptField.text.trim() && !versionKind
    readonly property bool metadataCurrent: requestCurrent && titleField.text.trim() === queryTitle && artistField.text.trim() === queryArtist && requestOwner.title.trim() === queryTitle && requestOwner.artist.trim() === queryArtist
    readonly property bool recordingSearchSupported: requestCurrent && typeof requestOwner.searchRecordings === "function"
    readonly property bool recordingMetadataCurrent: recordingMode && requestCurrent && titleField.text.trim() === recordingQueryTitle && artistField.text.trim() === recordingQueryArtist
    readonly property bool recordingBusy: recordingSearchSupported && requestOwner.recordingSearchBusy
    readonly property string recordingResultToken: recordingMetadataCurrent ? requestOwner.recordingResultToken : ""
    readonly property var recordingRows: recordingResultToken.length > 0 ? requestOwner.recordings : []
    readonly property var selectedRecording: recordingRows.find(candidate => candidate.id === selectedRecordingId) ?? null
    readonly property var selectedFormats: selectedRecording !== null ? (selectedRecording.formats ?? []) : []
    readonly property bool recordingSelectionReady: recordingMetadataCurrent && selectedRecording !== null && selectedRecordingFormat >= 0 && selectedRecordingFormat < selectedFormats.length
    readonly property bool recordingSaveReady: pasteAvailable && recordingSelectionReady
    readonly property string recordingChoiceHint: nextRecordingChoiceText()
    readonly property var candidateRows: requestCurrent ? requestOwner.candidates : []
    readonly property var selectedCandidate: selectedCandidateIndex >= 0 && selectedCandidateIndex < candidateRows.length ? candidateRows[selectedCandidateIndex] : null
    readonly property bool protectedLyrics: requestCurrent && requestOwner.lyricsCopyProtected === true
    readonly property bool metadataVisible: pasteMode || recordingMode || !protectedLyrics
    readonly property bool retrySaveShown: requestCurrent && requestOwner.canRetrySave === true
    readonly property bool discardShown: pendingDiscardToken.length > 0
    // Já há o que salvar: salvar vira a ação principal, e a busca fica tonal.
    readonly property bool saveReady: versionFieldsEditable && (pasteMode ? draftReady || (stagedVersions.length > 0 && draftEmpty) : versionKind.length > 0 && nameField.text.trim().length > 0 && (recordingMode ? recordingSaveReady : metadataCurrent && requestOwner?.canSave === true && selectedCandidate !== null))
    // A faixa do pedido, abaixo do título.
    readonly property string requestSubtitle: requestCurrent ? [requestOwner.title, requestOwner.artist].map(value => value.trim()).filter(value => value.length > 0).join(" · ") : ""

    controlId: "download-lyrics-panel"
    preferredWidth: 640
    maximumHeight: 640
    eyebrow: lyricsText.lyricsEyebrow
    title: lyricsText.downloadedTitle
    subtitle: requestSubtitle
    closeObjectName: "download-lyrics-close"
    scrollObjectName: "download-lyrics-scroll"
    // O foco volta a restoreFocusItem quando o diálogo fecha.
    restoresFocus: false
    initialFocusItem: pasteMode ? pastedField : titleField.input
    focus: true
    popupType: Popup.Item

    function revokePreview() {
        requestOwner = null;
        previewToken = "";
        if (visible)
            close();
    }
    function capturePreview() {
        initializing = true;
        requestOwner = backend;
        previewToken = backend !== null && backend.hasRequest ? backend.requestToken : "";
        const restoreDraft = draftOwner === requestOwner && draftToken === previewToken && stagedVersions.length > 0;
        queryTitle = backend !== null ? backend.title.trim() : "";
        queryArtist = backend !== null ? backend.artist.trim() : "";
        titleField.text = backend !== null ? backend.title : "";
        artistField.text = backend !== null ? backend.artist : "";
        if (!restoreDraft) {
            resetPastedForm();
            pasteMode = false;
            pasteFromLetras = false;
            stagedVersions = [];
        }
        draftOwner = requestOwner;
        draftToken = previewToken;
        selectedCandidateIndex = candidateRows.length > 0 ? 0 : -1;
        recordingMode = false;
        initializing = false;
    }
    function search() {
        if (!searchButton.enabled || !actionsCurrent)
            return;
        const owner = requestOwner;
        const token = previewToken;
        const title = titleField.text.trim();
        const artist = artistField.text.trim();
        closeRecordingSearch();
        if (owner.retry(title, artist) !== true || !actionsCurrent || requestOwner !== owner || previewToken !== token)
            return;
        queryTitle = title;
        queryArtist = artist;
    }
    function searchRecordings() {
        if (!recordingButton.enabled)
            return;
        const owner = requestOwner;
        const token = previewToken;
        recordingQueryTitle = titleField.text.trim();
        recordingQueryArtist = artistField.text.trim();
        selectedRecordingId = "";
        selectedRecordingFormat = -1;
        recordingMode = true;
        owner.searchRecordings(token, recordingQueryTitle, recordingQueryArtist);
    }
    function closeRecordingSearch() {
        if (!recordingMode)
            return;
        recordingMode = false;
        selectedRecordingId = "";
        selectedRecordingFormat = -1;
        if (recordingSearchSupported)
            requestOwner.cancelRecordingSearch(previewToken);
    }
    // Uma linha das versões encontradas: o rótulo do binding, sem selos.
    function candidateRow(candidate, index) {
        return {
            key: String(index),
            title: candidate.label,
            detail: "",
            chips: [],
            trailingText: "",
            hasMore: false
        };
    }
    // Uma linha dos outros resultados: título, artista e álbum; o tempo à direita; selos para os formatos
    // sincronizados e a gravação instrumental. O download não tem duração com que comparar.
    function recordingRow(candidate) {
        const chips = [];
        if ((candidate.formats ?? []).some(format => format.synchronized === true))
            chips.push({
                text: lyricsText.syncedChip,
                tone: AuroraChip.Neutral
            });
        if (candidate.instrumental)
            chips.push({
                text: lyricsText.instrumental,
                tone: AuroraChip.Neutral
            });
        let time = "";
        const seconds = Math.round((candidate.durationMs ?? 0) / 1000);
        if (seconds > 0)
            time = lyricsText.recordingTime.arg(Math.floor(seconds / 60)).arg(String(seconds % 60).padStart(2, "0"));
        return {
            key: String(candidate.id),
            title: [candidate.title, candidate.artist, candidate.album].filter(value => !!value).join(" · "),
            detail: "",
            chips: chips,
            trailingText: time,
            hasMore: false
        };
    }
    // O que ainda falta escolher antes da prévia e de salvar o outro resultado.
    function nextRecordingChoiceText() {
        if (!recordingMode || recordingRows.length === 0)
            return "";
        if (selectedRecording === null)
            return lyricsText.selectRecording;
        if (selectedFormats.length > 0 && selectedRecordingFormat < 0)
            return lyricsText.selectFormat;
        return "";
    }
    function togglePaste() {
        if (!actionsCurrent || !pasteButton.enabled)
            return;
        const owner = requestOwner;
        const token = previewToken;
        pasteMode = !pasteMode;
        Qt.callLater(function () {
            if (!root.actionsCurrent || root.requestOwner !== owner || root.previewToken !== token)
                return;
            const target = root.pasteMode ? pastedField : titleField.input;
            if (target.visible && target.enabled)
                target.forceActiveFocus(Qt.TabFocusReason);
        });
    }
    function pastedVersion() {
        return {
            content: pastedField.text,
            name: nameField.text.trim(),
            language: languageField.text.trim(),
            script: scriptField.text.trim(),
            kind: versionKind
        };
    }
    function stageVersion() {
        if (!stageButton.enabled || !actionsCurrent)
            return;
        stagedVersions = stagedVersions.concat([pastedVersion()]);
        resetPastedForm();
        pastedField.forceActiveFocus(Qt.TabFocusReason);
    }
    function resetPastedForm() {
        pastedField.clear();
        nameField.text = "";
        languageField.text = "";
        scriptField.text = "";
        kindField.currentIndex = -1;
    }
    function saveVersion() {
        if (!saveButton.enabled || !actionsCurrent)
            return;
        const version = pastedVersion();
        if (pasteMode) {
            const owner = requestOwner;
            const token = previewToken;
            const accepted = stagedVersions.length > 0 ? owner.saveLetrasVersions(token, draftReady ? stagedVersions.concat([version]) : stagedVersions) : owner.savePasted(token, version.content, version.name, version.language, version.script, version.kind, hasLyricsPage && pasteFromLetras);
            if (accepted && requestOwner === owner && previewToken === token) {
                if (stagedVersions.length > 0) {
                    stagedVersions = [];
                    resetPastedForm();
                }
                pasteFromLetras = false;
            }
        } else if (recordingSaveReady) {
            requestOwner.saveRecordingCandidate(previewToken, recordingResultToken, selectedRecordingId, selectedRecordingFormat, version.name, version.language, version.script, version.kind);
        } else if (!recordingMode && metadataCurrent && selectedCandidate !== null) {
            requestOwner.saveCandidate(selectedCandidate.index, version.name, version.language, version.script, version.kind);
        }
    }
    function openDiscardConfirmation() {
        if (!discardButton.enabled || discardConfirmation.visible)
            return;
        discardRevoked = false;
        discardTarget = {
            owner: requestOwner,
            requestToken: previewToken,
            token: pendingDiscardToken
        };
        discardConfirmation.open();
    }
    function confirmDiscard() {
        if (!discardConfirmation.opened || !discardTargetCurrent || discardRevoked)
            return;
        const target = discardTarget;
        if (target.owner.discardPendingSave(target.requestToken, target.token) === true)
            discardConfirmation.close();
    }
    onBackendChanged: {
        if (visible && !initializing)
            revokePreview();
    }
    onRequestCurrentChanged: {
        if (visible && !initializing && !requestCurrent) {
            // Actions already fail the identity guard. Defer changing its
            // inputs until the binding has finished notifying this change.
            Qt.callLater(function () {
                if (root.visible && !root.initializing && !root.requestCurrent)
                    root.revokePreview();
            });
        }
    }
    onEnabledChanged: {
        if (!enabled)
            revokePreview();
    }
    onDiscardTargetCurrentChanged: {
        if (!discardTargetCurrent && discardConfirmation.visible) {
            discardRevoked = true;
            const target = discardTarget;
            Qt.callLater(function () {
                if (root.discardTarget === target && discardConfirmation.visible)
                    discardConfirmation.close();
            });
        }
    }
    // Uma nova lista de versões encontradas mantém a escolha enquanto ela existe; senão, escolhe a primeira, como ao abrir.
    onCandidateRowsChanged: {
        if (selectedCandidateIndex < 0 || selectedCandidateIndex >= candidateRows.length)
            selectedCandidateIndex = candidateRows.length > 0 ? 0 : -1;
    }
    onAboutToShow: capturePreview()
    onAboutToHide: {
        closeRecordingSearch();
        discardConfirmation.close();
    }
    onRecordingResultTokenChanged: {
        selectedRecordingId = "";
        selectedRecordingFormat = -1;
    }
    onOpened: {
        if (!requestCurrent)
            revokePreview();
    }
    onClosed: {
        requestOwner = null;
        previewToken = "";
        if (stagedVersions.length === 0 || draftOwner !== backend || backend === null || !backend.hasRequest || draftToken !== backend.requestToken) {
            draftOwner = null;
            draftToken = "";
            stagedVersions = [];
            pasteMode = false;
            pasteFromLetras = false;
            resetPastedForm();
        }
        const target = restoreFocusItem;
        Qt.callLater(function () {
            if (target && target.visible && target.enabled)
                target.forceActiveFocus(Qt.TabFocusReason);
        });
    }

    // O estado do pedido.
    Text {
        objectName: "download-lyrics-status"
        width: parent ? parent.width : implicitWidth
        visible: text.length > 0
        text: root.requestCurrent ? root.requestOwner.statusText : ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    // Tentar de novo ou descartar um salvamento que falhou.
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.retrySaveShown || root.discardShown
        spacing: 16
        AccessibleTransportButton {
            id: retrySaveButton
            objectName: "download-lyrics-retry-save"
            contract: root.contract
            text: lyricsText.retryKeep
            visible: root.retrySaveShown
            enabled: root.actionsCurrent && !root.requestOwner.busy && root.requestOwner.canRetrySave
            onClicked: {
                if (enabled && root.actionsCurrent)
                    root.requestOwner.retrySave();
            }
        }
        AccessibleTransportButton {
            id: discardButton
            objectName: "download-lyrics-discard"
            contract: root.contract
            text: lyricsText.discardAttempt
            visible: root.discardShown
            enabled: visible && root.actionsCurrent
            onClicked: root.openDiscardConfirmation()
        }
        Item {
            Layout.fillWidth: true
        }
    }
    // Título e artista da busca: duas colunas com o diálogo na largura toda, uma quando a janela o estreita.
    GridLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode
        columns: root.width < root.preferredWidth ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            FieldLabel {
                text: lyricsText.trackTitle
            }
            AuroraTextField {
                id: titleField
                Layout.fillWidth: true
                contract: root.contract
                controlId: "download-lyrics-title"
                label: lyricsText.trackTitle
                maximumLength: 512
                enabled: root.versionFieldsEditable
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            FieldLabel {
                text: lyricsText.artist
            }
            AuroraTextField {
                id: artistField
                Layout.fillWidth: true
                contract: root.contract
                controlId: "download-lyrics-artist"
                label: lyricsText.artist
                maximumLength: 512
                enabled: root.versionFieldsEditable
            }
        }
    }
    RowLayout {
        width: parent ? parent.width : implicitWidth
        spacing: 8
        AuroraButton {
            id: searchButton
            contract: root.contract
            controlId: "download-lyrics-search"
            kind: root.saveReady ? AuroraButton.Tonal : AuroraButton.Primary
            iconName: "search"
            text: lyricsText.search
            visible: !root.pasteMode
            enabled: visible && root.actionsCurrent && !root.requestOwner.busy && root.requestOwner.canRetry && titleField.text.trim().length > 0 && artistField.text.trim().length > 0
            onClicked: root.search()
        }
        AuroraButton {
            id: pasteButton
            contract: root.contract
            controlId: "download-lyrics-paste"
            kind: AuroraButton.Tonal
            text: root.pasteMode ? lyricsText.backToSearch : lyricsText.paste
            visible: root.pasteMode || root.pasteAvailable
            enabled: visible && root.actionsCurrent && root.stagedVersions.length === 0
            onClicked: root.togglePaste()
        }
        AuroraButton {
            id: pageButton
            contract: root.contract
            controlId: "download-lyrics-open-letras-page"
            kind: AuroraButton.Tonal
            iconName: "external"
            text: lyricsText.openLetras
            visible: root.hasLyricsPage
            enabled: visible && root.actionsCurrent
            onClicked: {
                if (enabled && root.actionsCurrent)
                    root.requestOwner.openLyricsPage(root.previewToken);
            }
        }
        Item {
            Layout.fillWidth: true
        }
    }
    // O que a busca envia, ao lado de um cadeado.
    RowLayout {
        id: notice
        objectName: "download-lyrics-notice"
        readonly property string text: root.recordingSearchSupported && root.requestOwner.album ? lyricsText.lookupWithAlbumPrivacy.arg(root.requestOwner.album) : lyricsText.lookupPrivacy
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && root.recordingSearchSupported
        spacing: 8
        Accessible.role: Accessible.StaticText
        Accessible.name: text

        ShellIcon {
            objectName: "download-lyrics-notice-icon"
            iconName: "lock"
            size: 14
            color: root.contract.textSecondaryColor
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: Math.max(0, (noticeText.fontInfo.pixelSize * 1.3 - size) / 2)
        }
        Text {
            id: noticeText
            Layout.fillWidth: true
            text: notice.text
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            Accessible.ignored: true
        }
    }
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && root.recordingSearchSupported
        spacing: 8
        AuroraButton {
            id: recordingButton
            contract: root.contract
            controlId: "download-lyrics-search-recordings"
            kind: AuroraButton.Quiet
            text: lyricsText.otherMatches
            enabled: visible && root.actionsCurrent && root.requestOwner.canRetry && titleField.text.trim().length > 0
            onClicked: root.searchRecordings()
        }
        AuroraButton {
            id: closeRecordingButton
            contract: root.contract
            controlId: "download-lyrics-close-recording-search"
            kind: AuroraButton.Quiet
            text: root.recordingBusy ? lyricsText.cancelSearch : lyricsText.backToDirect
            visible: root.recordingMode
            enabled: visible && root.actionsCurrent
            onClicked: root.closeRecordingSearch()
        }
        Item {
            Layout.fillWidth: true
        }
    }
    // Os outros resultados: o próximo passo, as gravações e o formato da escolhida.
    Text {
        objectName: "download-lyrics-recording-hint"
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && text.length > 0
        text: root.recordingChoiceHint
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    AuroraChoiceList {
        id: recordingList
        contract: root.contract
        controlId: "download-lyrics-recordings"
        label: lyricsText.recordings
        compact: true
        width: parent ? parent.width : implicitWidth
        height: implicitHeight
        visible: !root.pasteMode && root.recordingMode && root.recordingRows.length > 0
        enabled: visible && root.actionsCurrent && !root.recordingBusy
        rows: root.recordingRows.map(candidate => root.recordingRow(candidate))
        selectedKey: root.selectedRecordingId
        onChosen: index => {
            if (root.actionsCurrent && index >= 0 && index < root.recordingRows.length) {
                root.selectedRecordingId = root.recordingRows[index].id;
                root.selectedRecordingFormat = -1;
            }
        }
    }
    // Nenhum formato fica escolhido até a pessoa escolher um.
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && root.recordingMode && root.selectedFormats.length > 0
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: lyricsText.format
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.contract.textPrimaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            font.weight: Font.DemiBold
            Accessible.ignored: true
        }
        AuroraSegmented {
            id: formatChoice
            contract: root.contract
            controlId: "download-lyrics-recording-formats"
            label: lyricsText.format
            options: root.selectedFormats.map(format => format.label)
            maximumWidth: root.width / 2
            enabled: root.actionsCurrent
            onActivated: index => {
                if (root.actionsCurrent && index >= 0 && index < root.selectedFormats.length)
                    root.selectedRecordingFormat = index;
            }
        }
        Binding {
            target: formatChoice
            property: "currentIndex"
            value: root.selectedRecordingFormat
        }
    }
    // As versões encontradas, com a primeira escolhida.
    FieldLabel {
        width: parent ? parent.width : implicitWidth
        text: lyricsText.foundVersion
        visible: candidateList.visible && root.candidateRows.length > 0
    }
    AuroraChoiceList {
        id: candidateList
        contract: root.contract
        controlId: "download-lyrics-candidates"
        label: lyricsText.foundVersion
        compact: true
        width: parent ? parent.width : implicitWidth
        height: implicitHeight
        visible: !root.pasteMode && !root.recordingMode
        enabled: visible && root.actionsCurrent && root.candidateRows.length > 0
        rows: root.candidateRows.map((candidate, index) => root.candidateRow(candidate, index))
        selectedKey: String(root.selectedCandidateIndex)
        onChosen: index => {
            if (root.actionsCurrent && index >= 0 && index < root.candidateRows.length)
                root.selectedCandidateIndex = index;
        }
    }
    AuroraTextArea {
        id: previewField
        contract: root.contract
        controlId: "download-lyrics-preview"
        label: lyricsText.preview
        width: parent ? parent.width : implicitWidth
        visibleLines: 6
        readOnly: true
        wraps: true
        visible: !root.pasteMode && (root.recordingMode ? root.selectedRecordingFormat >= 0 : !root.protectedLyrics)
        text: root.recordingMode ? (root.recordingSelectionReady ? root.requestOwner.previewRecordingCandidate(root.previewToken, root.recordingResultToken, root.selectedRecordingId, root.selectedRecordingFormat) : "") : (!root.protectedLyrics && root.selectedCandidate !== null ? root.selectedCandidate.text : "")

        Binding {
            target: previewField.input
            property: "textFormat"
            value: TextEdit.PlainText
        }
    }
    // Letra licenciada: o crédito e o link do provedor, e o texto só para leitura, sem seleção.
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && !root.recordingMode && root.protectedLyrics
        spacing: 12
        Text {
            objectName: "download-lyrics-provider-credit"
            Layout.fillWidth: true
            text: root.protectedLyrics ? root.requestOwner.lyricsAttribution : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeCaption
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
        AuroraButton {
            id: providerLink
            contract: root.contract
            controlId: "download-lyrics-provider-link"
            kind: AuroraButton.Tonal
            compact: true
            iconName: "external"
            text: lyricsText.lyricFind
            onClicked: {
                if (root.actionsCurrent && root.protectedLyrics)
                    Qt.openUrlExternally("https://www.lyricfind.com/");
            }
        }
    }
    Text {
        objectName: "download-lyrics-protected-preview"
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode && !root.recordingMode && root.protectedLyrics
        text: visible && root.selectedCandidate !== null ? root.selectedCandidate.text : ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: root.contract.textPrimaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    // Colar a letra, com a página do Letras como origem.
    FieldLabel {
        width: parent ? parent.width : implicitWidth
        text: lyricsText.pastedLyricsOrLrc
        visible: root.pasteMode
    }
    LyricsInput {
        id: pastedField
        objectName: "download-lyrics-pasted-content"
        width: parent ? parent.width : implicitWidth
        visible: root.pasteMode
        enabled: root.actionsCurrent
        readOnly: !root.pasteAvailable
        placeholderText: lyricsText.pasteHint
        Accessible.name: lyricsText.pastedLyricsOrLrc
        KeyNavigation.priority: KeyNavigation.BeforeItem
        KeyNavigation.tab: pageSource.enabled ? pageSource : nameField.input
    }
    PreferenceToggle {
        id: pageSource
        width: parent ? parent.width : implicitWidth
        contract: root.contract
        controlId: "download-lyrics-pasted-letras-source"
        text: lyricsText.useLetrasOrigin
        value: root.pasteFromLetras
        visible: root.pasteMode && root.hasLyricsPage
        enabled: visible && root.versionFieldsEditable && root.stagedVersions.length === 0
        onValueEdited: checked => root.pasteFromLetras = checked
    }
    // A nova versão: nome, idioma, escrita e o tipo, que nunca é deduzido.
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.metadataVisible
        spacing: 4
        FieldLabel {
            text: lyricsText.versionName
        }
        AuroraTextField {
            id: nameField
            Layout.fillWidth: true
            contract: root.contract
            controlId: "download-lyrics-version-name"
            label: lyricsText.versionName
            placeholderText: lyricsText.versionNameHint
            maximumLength: 128
            enabled: root.versionFieldsEditable
        }
    }
    GridLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.metadataVisible
        columns: root.width < root.preferredWidth ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            FieldLabel {
                text: lyricsText.optionalLanguage
            }
            AuroraTextField {
                id: languageField
                Layout.fillWidth: true
                contract: root.contract
                controlId: "download-lyrics-language"
                label: lyricsText.optionalLanguage
                placeholderText: lyricsText.languageHint
                maximumLength: 64
                enabled: root.versionFieldsEditable
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            FieldLabel {
                text: lyricsText.optionalScript
            }
            AuroraTextField {
                id: scriptField
                Layout.fillWidth: true
                contract: root.contract
                controlId: "download-lyrics-script"
                label: lyricsText.optionalScript
                placeholderText: lyricsText.scriptHint
                maximumLength: 64
                enabled: root.versionFieldsEditable
            }
        }
    }
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.metadataVisible
        spacing: 4
        FieldLabel {
            text: lyricsText.versionKind
        }
        AuroraSelect {
            id: kindField
            Layout.fillWidth: true
            contract: root.contract
            controlId: "download-lyrics-kind"
            label: lyricsText.versionKind
            model: [lyricsText.original, lyricsText.romanized, lyricsText.translation]
            currentIndex: -1
            displayText: currentIndex < 0 ? lyricsText.selectKind : currentText
            enabled: root.versionFieldsEditable
        }
    }
    // O lote do Letras: versões coladas uma após a outra e salvas juntas.
    FieldLabel {
        width: parent ? parent.width : implicitWidth
        visible: root.pasteMode && root.stagedVersions.length > 0
        text: lyricsText.stagedVersions.arg(root.stagedVersions.map(version => version.name).join(", "))
    }
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.pasteMode && root.hasLyricsPage && root.pasteFromLetras
        spacing: 16
        AccessibleTransportButton {
            id: stageButton
            objectName: "download-lyrics-stage-version"
            contract: root.contract
            text: lyricsText.pasteAnother
            enabled: visible && root.versionFieldsEditable && root.draftReady && root.stagedVersions.length < 15
            onClicked: root.stageVersion()
        }
        AccessibleTransportButton {
            id: undoStageButton
            objectName: "download-lyrics-undo-staged-version"
            contract: root.contract
            text: lyricsText.editLastAdded
            visible: root.stagedVersions.length > 0
            enabled: visible && root.versionFieldsEditable && root.draftEmpty
            onClicked: {
                const last = root.stagedVersions[root.stagedVersions.length - 1];
                root.stagedVersions = root.stagedVersions.slice(0, -1);
                pastedField.text = last.content;
                nameField.text = last.name;
                languageField.text = last.language;
                scriptField.text = last.script;
                kindField.currentIndex = root.versionKinds.indexOf(last.kind);
                pastedField.forceActiveFocus(Qt.TabFocusReason);
            }
        }
        Item {
            Layout.fillWidth: true
        }
    }

    actions: [
        AuroraButton {
            id: dismissButton
            contract: root.contract
            controlId: "download-lyrics-dismiss"
            kind: AuroraButton.Tonal
            text: lyricsText.finishReview
            enabled: root.actionsCurrent && root.requestOwner.canDismiss && root.stagedVersions.length === 0
            onClicked: {
                if (enabled && root.actionsCurrent)
                    root.requestOwner.dismiss();
            }
        },
        AuroraButton {
            id: saveButton
            contract: root.contract
            controlId: "download-lyrics-save"
            kind: root.saveReady || root.pasteMode ? AuroraButton.Primary : AuroraButton.Tonal
            text: root.pasteMode && root.stagedVersions.length > 0 ? lyricsText.keepVersions : lyricsText.keepAsNew
            enabled: root.saveReady
            onClicked: root.saveVersion()
        }
    ]

    component FieldLabel: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.ignored: true
    }
    component LyricsInput: TextArea {
        id: input
        height: 180
        textFormat: TextEdit.PlainText
        selectByMouse: true
        activeFocusOnTab: visible && enabled
        wrapMode: TextEdit.Wrap
        color: root.contract.textPrimaryColor
        placeholderTextColor: root.contract.textSecondaryColor
        selectionColor: root.contract.accentColor
        selectedTextColor: root.contract.accentTextColor
        Accessible.id: objectName
        background: Rectangle {
            color: root.contract.surfaceColor
            radius: root.contract.radiusSmall
            border.width: input.activeFocus ? 3 : 1
            border.color: input.activeFocus ? root.contract.focusColor : root.contract.borderColor
        }
    }
    Popup {
        id: discardConfirmation
        objectName: "download-lyrics-discard-confirmation"
        parent: root.parent
        anchors.centerIn: parent
        width: Math.min(root.width, 480)
        height: discardContent.implicitHeight + padding * 2
        padding: root.contract.spacingUnit * 3
        closePolicy: Popup.CloseOnEscape
        modal: true
        dim: false
        focus: true
        popupType: Popup.Item
        onOpened: cancelDiscardButton.forceActiveFocus(Qt.TabFocusReason)
        onClosed: {
            const target = root.discardTarget;
            root.discardTarget = null;
            Qt.callLater(function () {
                if (!root.actionsCurrent || target === null || root.requestOwner !== target.owner || root.previewToken !== target.requestToken || discardConfirmation.visible)
                    return;
                const focusItem = discardButton.enabled ? discardButton : root.pasteMode ? pastedField : titleField.input;
                if (focusItem.visible && focusItem.enabled)
                    focusItem.forceActiveFocus(Qt.TabFocusReason);
            });
        }
        background: Rectangle {
            color: root.contract.surfaceRaisedColor
            radius: root.contract.radiusMedium
            border.width: root.contract.highContrast ? 2 : 1
            border.color: root.contract.borderColor
        }
        contentItem: ColumnLayout {
            id: discardContent
            spacing: root.contract.spacingUnit * 2
            Accessible.role: Accessible.Dialog
            Accessible.name: lyricsText.discardAttemptTitle
            FieldLabel {
                text: lyricsText.confirmDiscardAttempt
                color: root.contract.textPrimaryColor
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: lyricsText.discardAttemptAdvice
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: root.contract.textPrimaryColor
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            RowLayout {
                Layout.fillWidth: true
                Item {
                    Layout.fillWidth: true
                }
                AccessibleTransportButton {
                    id: cancelDiscardButton
                    objectName: "download-lyrics-discard-cancel"
                    contract: root.contract
                    text: lyricsText.cancel
                    KeyNavigation.tab: confirmDiscardButton
                    KeyNavigation.backtab: confirmDiscardButton
                    onClicked: discardConfirmation.close()
                }
                AccessibleTransportButton {
                    id: confirmDiscardButton
                    objectName: "download-lyrics-discard-confirm"
                    contract: root.contract
                    text: lyricsText.discardAttempt
                    enabled: root.discardTargetCurrent && !root.discardRevoked
                    KeyNavigation.tab: cancelDiscardButton
                    KeyNavigation.backtab: cancelDiscardButton
                    onClicked: root.confirmDiscard()
                }
            }
        }
    }
}
