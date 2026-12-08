pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicPlayer.M0

// A letra de uma faixa baixada: busca, resultados em lista, colar e o lote do Letras. O × só fecha a prévia, sem
// concluir a revisão; quem abriu recebe o foco de volta pelo restoreFocusItem.
// Um botão principal por vez: a ação do aviso de recuperação enquanto ele está à vista; senão salvar, quando há o
// que salvar, ou buscar.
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
    // O botão do aviso que abriu a confirmação de descarte; o foco volta a ele.
    property Item discardOpener: null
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
    readonly property bool recoveryShown: retrySaveShown || discardShown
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
    initialFocusItem: pasteMode ? pastedField.input : titleField.input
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
        // Uma busca aceita começa a lista na primeira linha, como ao abrir; uma recusada guarda a escolha.
        const previous = selectedCandidateIndex;
        selectedCandidateIndex = -1;
        const accepted = owner.retry(title, artist) === true;
        if (selectedCandidateIndex < 0)
            selectedCandidateIndex = accepted ? (candidateRows.length > 0 ? 0 : -1) : previous;
        if (!accepted || !actionsCurrent || requestOwner !== owner || previewToken !== token)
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
            const target = root.pasteMode ? pastedField.input : titleField.input;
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
        pastedField.input.forceActiveFocus(Qt.TabFocusReason);
    }
    function resetPastedForm() {
        pastedField.text = "";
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
    function retrySave() {
        if (actionsCurrent && !requestOwner.busy && requestOwner.canRetrySave === true)
            requestOwner.retrySave();
    }
    function openDiscardConfirmation(opener) {
        if (!actionsCurrent || !discardShown || discardConfirmation.visible)
            return;
        discardRevoked = false;
        discardOpener = opener;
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

    // A recuperação de um salvamento que falhou: o aviso leva o status e as ações; o status abaixo some.
    AuroraNotice {
        id: recoveryNotice
        contract: root.contract
        controlId: "download-lyrics-recovery"
        width: parent ? parent.width : implicitWidth
        visible: root.recoveryShown
        tone: AuroraNotice.Warning
        text: root.requestCurrent ? root.requestOwner.statusText : ""
        primaryActionText: root.retrySaveShown ? lyricsText.retryKeep : lyricsText.discardAttempt
        secondaryActionText: root.retrySaveShown && root.discardShown ? lyricsText.discardAttempt : ""
        primaryButton.enabled: root.actionsCurrent && (root.retrySaveShown ? !root.requestOwner.busy && root.requestOwner.canRetrySave === true : root.discardShown)
        secondaryButton.enabled: root.actionsCurrent
        onPrimaryTriggered: {
            if (root.retrySaveShown)
                root.retrySave();
            else
                root.openDiscardConfirmation(recoveryNotice.primaryButton);
        }
        // The secondary action has no single opener to give the focus back to: it takes the focus holder.
        onSecondaryTriggered: {
            if (root.retrySaveShown && root.discardShown)
                root.openDiscardConfirmation(null);
        }
    }
    // O estado do pedido.
    Text {
        objectName: "download-lyrics-status"
        width: parent ? parent.width : implicitWidth
        visible: !root.recoveryShown && text.length > 0
        text: root.requestCurrent ? root.requestOwner.statusText : ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    // Título e artista da busca: duas colunas, uma quando o corpo tem menos de 480 px.
    GridLayout {
        width: parent ? parent.width : implicitWidth
        visible: !root.pasteMode
        columns: width < 480 ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            AuroraFieldLabel {
                contract: root.contract
                secondary: true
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
            AuroraFieldLabel {
                contract: root.contract
                secondary: true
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
            kind: root.saveReady || root.recoveryShown ? AuroraButton.Tonal : AuroraButton.Primary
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
    AuroraFieldLabel {
        contract: root.contract
        secondary: true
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
    AuroraFieldLabel {
        contract: root.contract
        secondary: true
        width: parent ? parent.width : implicitWidth
        text: lyricsText.pastedLyricsOrLrc
        visible: root.pasteMode
    }
    AuroraTextArea {
        id: pastedField
        contract: root.contract
        controlId: "download-lyrics-pasted-content"
        label: lyricsText.pastedLyricsOrLrc
        width: parent ? parent.width : implicitWidth
        visibleLines: 8
        wraps: true
        visible: root.pasteMode
        enabled: root.actionsCurrent
        readOnly: !root.pasteAvailable
        placeholderText: lyricsText.pasteHint

        Binding {
            target: pastedField.input
            property: "textFormat"
            value: TextEdit.PlainText
        }
    }
    AuroraCheckBox {
        id: pageSource
        contract: root.contract
        controlId: "download-lyrics-pasted-letras-source"
        width: parent ? parent.width : implicitWidth
        text: lyricsText.useLetrasOrigin
        visible: root.pasteMode && root.hasLyricsPage
        enabled: visible && root.versionFieldsEditable && root.stagedVersions.length === 0
        onToggled: root.pasteFromLetras = checked

        // A caixinha segue a escolha, que salvar desfaz.
        Binding {
            target: pageSource
            property: "checked"
            value: root.pasteFromLetras
        }
    }
    // A nova versão: nome, idioma, escrita e o tipo, que nunca é deduzido.
    ColumnLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.metadataVisible
        spacing: 4
        AuroraFieldLabel {
            contract: root.contract
            secondary: true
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
        columns: width < 480 ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 4
            AuroraFieldLabel {
                contract: root.contract
                secondary: true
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
            AuroraFieldLabel {
                contract: root.contract
                secondary: true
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
        AuroraFieldLabel {
            contract: root.contract
            secondary: true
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
    Text {
        objectName: "download-lyrics-staged"
        width: parent ? parent.width : implicitWidth
        visible: root.pasteMode && root.stagedVersions.length > 0
        // Os nomes das versões do lote: é o que salvar vai gravar.
        text: lyricsText.stagedVersions.arg(root.stagedVersions.map(version => version.name).join(", "))
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Flow {
        width: parent ? parent.width : implicitWidth
        visible: root.pasteMode && root.hasLyricsPage && root.pasteFromLetras
        spacing: 8
        AuroraButton {
            id: stageButton
            contract: root.contract
            controlId: "download-lyrics-stage-version"
            kind: AuroraButton.Tonal
            text: lyricsText.pasteAnother
            enabled: visible && root.versionFieldsEditable && root.draftReady && root.stagedVersions.length < 15
            onClicked: root.stageVersion()
        }
        AuroraButton {
            id: undoStageButton
            contract: root.contract
            controlId: "download-lyrics-undo-staged-version"
            kind: AuroraButton.Quiet
            text: lyricsText.editLastAdded
            visible: root.stagedVersions.length > 0
            enabled: visible && root.versionFieldsEditable && root.draftEmpty
            onClicked: {
                if (!enabled || !root.actionsCurrent)
                    return;
                const last = root.stagedVersions[root.stagedVersions.length - 1];
                root.stagedVersions = root.stagedVersions.slice(0, -1);
                pastedField.text = last.content;
                nameField.text = last.name;
                languageField.text = last.language;
                scriptField.text = last.script;
                kindField.currentIndex = root.versionKinds.indexOf(last.kind);
                pastedField.input.forceActiveFocus(Qt.TabFocusReason);
            }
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
            kind: root.saveReady && !root.recoveryShown ? AuroraButton.Primary : AuroraButton.Tonal
            text: root.pasteMode && root.stagedVersions.length > 0 ? lyricsText.keepVersions : lyricsText.keepAsNew
            enabled: root.saveReady
            onClicked: root.saveVersion()
        }
    ]

    // Descartar o salvamento que falhou: a confirmação se revoga se o alvo muda e devolve o foco a quem a abriu.
    AuroraConfirmDialog {
        id: discardConfirmation
        contract: root.contract
        controlId: "download-lyrics-discard-confirmation"
        destructive: true
        question: lyricsText.confirmDiscardAttempt
        consequence: lyricsText.discardAttemptAdvice
        confirmText: lyricsText.abandon
        confirmEnabled: discardConfirmation.opened && root.discardTargetCurrent && !root.discardRevoked
        // A resposta do backend decide se fecha; o foco volta pelo onClosed.
        closesOnConfirm: false
        restoresFocus: false
        onAboutToShow: {
            if (!root.discardOpener)
                root.discardOpener = previousFocus;
        }
        onConfirmed: root.confirmDiscard()
        onClosed: {
            const target = root.discardTarget;
            const opener = root.discardOpener;
            root.discardTarget = null;
            root.discardOpener = null;
            Qt.callLater(function () {
                if (!root.actionsCurrent || target === null || root.requestOwner !== target.owner || root.previewToken !== target.requestToken || discardConfirmation.visible)
                    return;
                const firstField = root.pasteMode ? pastedField.input : titleField.input;
                const focusItem = opener && opener.visible && opener.enabled ? opener : firstField;
                if (focusItem.visible && focusItem.enabled)
                    focusItem.forceActiveFocus(Qt.TabFocusReason);
            });
        }
    }
}
