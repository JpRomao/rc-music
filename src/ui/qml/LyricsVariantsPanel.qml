pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs as NativeDialogs
import QtQuick.Layouts
import MusicPlayer.M0

// Versões da letra: uma lista de escolha única em que a marcada é a versão em uso. Buscar no LRCLIB e Adicionar
// versão ficam no topo, com um ⋯ para Salvar letra atual e Gerar romaji; Editar versão e Excluir versão… ficam no ⋯
// de cada versão e no botão direito, e agem só sobre a versão da linha que abriu o menu. A recuperação de uma
// gravação pendente é um aviso em faixa no topo do corpo.
AuroraDialog {
    id: root
    LyricsText {
        id: lyricsText
    }
    ControlsText {
        id: controlsText
    }
    NavigationText {
        id: navigationText
    }
    property var lyrics: null
    property string trackIdentity: ""
    property string queuedFeedbackText: ""
    property string formMode: ""
    property var formOwner: null
    property string formTrack: ""
    property string formLyricsRevision: ""
    property string editToken: ""
    property string editId: ""
    property bool lrcPickerArmed: false
    property int lrcImportSerial: 0
    property string lrcImportToken: ""
    property string lrcImportPreviousContent: ""
    property bool lrcImportRejected: false
    property string romajiToken: ""
    property string romajiRequestRevision: ""
    property var romajiRequestOwner: null
    property bool startRomajiOnOpen: false
    property bool startAddOnOpen: false
    property var queuedRomaji: ({})
    property string queuedToken: ""
    property string queuedTitle: ""
    property string managerToken: ""
    property string managerTitle: ""
    property string managerSelection: ""
    readonly property bool managingQueue: managerToken.length > 0
    readonly property var storedVariants: supported ? (managingQueue ? lyrics.queuedManagerVariants : lyrics.variants) : []
    property bool formRejected: false
    property string confirmMode: ""
    property var confirmOwner: null
    property string confirmTrack: ""
    property var confirmTarget: null
    // Quem abriu a confirmação (o botão do aviso ou a lista): o foco volta a ele.
    property Item confirmOpener: null
    // A versão da linha que abriu o menu da linha, com o dono e a faixa daquele momento.
    property var menuTarget: null
    property var menuOwner: null
    property string menuTrack: ""
    // O item de menu escolhido; o que abre uma janela só a abre depois que o menu fechou.
    enum MenuAction {
        NoAction,
        SaveCurrent,
        Romaji,
        Edit,
        Remove
    }
    property int rowAction: LyricsVariantsPanel.NoAction
    property int moreAction: LyricsVariantsPanel.NoAction
    readonly property bool supported: lyrics !== null && typeof lyrics.variants !== "undefined"
    readonly property bool busy: supported && (managingQueue ? lyrics.queuedManagerBusy : lyrics.variantsBusy)
    readonly property bool canEdit: visible && enabled && supported && (managingQueue ? lyrics.queuedManagerCanEdit : lyrics.variantsCanEdit) && !busy
    readonly property bool recordingSearchSupported: supported && (managingQueue ? typeof lyrics.searchQueuedRecordings === "function" : typeof lyrics.searchRecordings === "function")
    readonly property bool recordingSearchAvailable: visible && enabled && recordingSearchSupported && lyrics.recordingSearchBusy !== true && (managingQueue ? lyrics.queuedManagerSearchAvailable === true : !lyrics.busy && lyrics.canSearch)
    readonly property bool canSelect: visible && enabled && supported && (managingQueue || lyrics.variantsReady) && !busy && !lyrics.variantsHasPendingChange
    readonly property bool canReload: visible && enabled && supported && !busy
    readonly property bool noTrackToReload: !managingQueue && trackIdentity.length === 0
    readonly property string selectedId: supported ? (managingQueue ? managerSelection : lyrics.selectedVariantId) : ""
    readonly property string noLyricsId: "off"
    readonly property var onlineCandidates: supported && typeof lyrics.onlineLyricsCandidates !== "undefined" ? lyrics.onlineLyricsCandidates : []
    readonly property int selectedOnlineCandidate: supported && typeof lyrics.selectedOnlineLyricsCandidate !== "undefined" ? lyrics.selectedOnlineLyricsCandidate : -1
    readonly property bool showOnlineCandidates: !managingQueue && selectedId.length === 0 && onlineCandidates.length > 1
    readonly property string currentLyricsRevision: supported && typeof lyrics.currentLyricsRevision !== "undefined" ? lyrics.currentLyricsRevision : ""
    readonly property bool canSaveCurrent: !managingQueue && selectedId.length === 0 && canEdit && currentLyricsRevision.length > 0 && lyrics.canSaveCurrentLyrics
    readonly property string romajiSourceRevision: managingQueue ? queuedRomaji.revision ?? "" : supported && typeof lyrics.romajiSourceRevision === "string" ? lyrics.romajiSourceRevision : ""
    readonly property string romajiStatusText: managingQueue ? queuedRomaji.status ?? "" : supported && typeof lyrics.romajiStatusText === "string" ? lyrics.romajiStatusText : ""
    readonly property bool canGenerateRomaji: canEdit && romajiSourceRevision.length > 0 && (managingQueue ? queuedRomaji.available === true : selectedId !== noLyricsId && lyrics.canGenerateRomaji === true)
    readonly property var selectedVariant: variantForId(selectedId)
    readonly property var rows: variantRows()
    readonly property var choiceRows: rows.map(row => ({
                key: row.id,
                title: row.name,
                detail: rowDetails(row),
                chips: savedRow(row) ? [
                    {
                        text: row.synchronized === true ? lyricsText.syncedChip : lyricsText.plainTextChip,
                        tone: AuroraChip.Neutral
                    }
                ] : [],
                trailingText: "",
                hasMore: savedRow(row) && canEdit
            }))
    readonly property var versionKinds: [
        {
            label: lyricsText.original,
            value: "original"
        },
        {
            label: lyricsText.romanized,
            value: "romanized"
        },
        {
            label: lyricsText.translation,
            value: "translation"
        }
    ]
    readonly property bool childDialogOpen: formDialog.visible || confirmation.visible || moreMenu.visible || rowMenu.visible
    readonly property bool textEntryMode: formMode === "add" || formMode === "queued" || formMode === "romaji" || formMode === "edit"
    readonly property bool editing: formMode === "edit"
    readonly property bool editAvailable: supported && typeof lyrics.prepareVariantEdit === "function"
    readonly property bool lrcImportAvailable: !managingQueue && formMode === "add" && formOwner !== null && typeof formOwner.importVariantLrc === "function"
    readonly property bool queuedFormAvailable: enabled && supported && typeof lyrics.queueVariantAvailable === "boolean" && lyrics.queueVariantAvailable
    readonly property string actionTrack: managingQueue ? managerToken : trackIdentity
    readonly property bool formCurrent: formDialog.visible && formOwner === lyrics && (formMode === "queued" ? enabled && queuedToken.length > 0 : formTrack === actionTrack && canEdit && (formMode === "add" || (formMode === "current" && canSaveCurrent && formLyricsRevision === currentLyricsRevision) || (formMode === "romaji" && romajiToken.length > 0 && romajiRequestRevision === romajiSourceRevision) || (editing && editToken.length > 0 && variantForId(editId) !== null)))
    readonly property bool confirmCurrent: confirmation.visible && confirmOwner === lyrics && confirmTrack === actionTrack && (confirmMode === "reload" ? (canReload && lyrics.variantsHasPendingChange) : (canEdit && targetCurrent()))
    readonly property bool rowMenuCurrent: rowMenu.visible && menuTargetCurrent()
    readonly property string statusText: !supported ? "" : managingQueue ? lyrics.queuedManagerStatus : queuedFeedbackText.length > 0 ? queuedFeedbackText : lyrics.variantsStatusText
    readonly property bool recoveryShown: supported && (managingQueue ? !canEdit : !lyrics.variantsReady || lyrics.variantsHasPendingChange)
    readonly property bool retryShown: recoveryShown && lyrics.variantsCanRetrySave
    readonly property string reloadText: noTrackToReload ? lyricsText.abandonChange : lyricsText.reloadFromDisk
    readonly property bool saveCurrentShown: !managingQueue
    readonly property bool romajiShown: romajiSourceRevision.length > 0

    controlId: "lyrics-variants-panel"
    preferredWidth: 660
    maximumHeight: 640
    eyebrow: lyricsText.lyricsEyebrow
    title: managingQueue ? lyricsText.trackVersions.arg(managerTitle) : lyricsText.versionsTitle
    subtitle: managingQueue || !supported ? "" : [lyrics.title ?? "", lyrics.artist ?? ""].map(part => String(part)).filter(part => part.length > 0).join(" · ")
    closeObjectName: "lyrics-variant-close"
    scrollObjectName: "lyrics-variants-scroll"
    // O foco volta pelas regras de quem abriu (LyricsPanel).
    restoresFocus: false
    initialFocusItem: canSelect && variantList.rowCount > 0 ? variantList : (recoveryNotice.visible && recoveryNotice.primaryButton.enabled ? recoveryNotice.primaryButton : closeItem)

    signal queuedFormClosed(bool submitted)
    signal recordingSearchRequested(string token, string title, string artist, string album, double durationMs, string displayTitle)
    onOpened: {
        const startRomaji = startRomajiOnOpen;
        const startAdd = startAddOnOpen;
        startRomajiOnOpen = false;
        startAddOnOpen = false;
        variantList.restoreCursor(selectedId);
        if (startRomaji)
            requestRomaji();
        if (startAdd)
            openForm("add");
    }
    onClosed: {
        startRomajiOnOpen = false;
        startAddOnOpen = false;
        closeMenus();
        if (formDialog && formMode !== "queued")
            formDialog.close();
        if (confirmation)
            confirmation.close();
        clearRomajiRequest();
        if (managingQueue) {
            const token = managerToken;
            managerToken = "";
            managerSelection = "";
            if (lyrics && typeof lyrics.closeQueuedManager === "function")
                lyrics.closeQueuedManager(token);
            queuedFormClosed(false);
        }
    }
    onLyricsChanged: revokeDialogs()
    onTrackIdentityChanged: {
        if (formMode !== "queued" && !managingQueue)
            revokeDialogs();
    }
    onCurrentLyricsRevisionChanged: {
        if (formMode === "current" && formLyricsRevision !== currentLyricsRevision && formDialog && formDialog.visible)
            formDialog.close();
    }
    onSelectedIdChanged: {
        refreshQueuedRomaji();
        if (editing && formDialog.visible)
            formDialog.close();
    }
    // A versão em edição saiu: o formulário se revoga. Depois, não dentro da troca.
    onStoredVariantsChanged: {
        if (editing && formDialog.visible && variantForId(editId) === null)
            Qt.callLater(root.closeStaleEdit);
    }
    // A versão do menu da linha saiu ou mudou: o menu fecha sem agir. Depois, não dentro da troca.
    onRowMenuCurrentChanged: {
        if (!rowMenuCurrent && rowMenu.visible)
            Qt.callLater(root.closeStaleRowMenu);
    }
    onManagerTokenChanged: refreshQueuedRomaji()
    onFormCurrentChanged: {
        if (!formCurrent)
            cancelLrcImport();
    }
    onRomajiSourceRevisionChanged: {
        if (romajiToken.length > 0 && romajiRequestRevision !== romajiSourceRevision) {
            if (formMode === "romaji" && formDialog.visible)
                formDialog.close();
            clearRomajiRequest();
        }
    }
    Connections {
        target: root.lyrics
        ignoreUnknownSignals: true
        function onChanged() {
            root.refreshQueuedRomaji();
        }
        function onRomajiDraftReady(token, content) {
            if (token !== root.romajiToken || root.romajiRequestOwner !== root.lyrics)
                return;
            if (!root.visible || !root.enabled || root.childDialogOpen || root.romajiRequestRevision !== root.romajiSourceRevision) {
                root.clearRomajiRequest();
                return;
            }
            root.startForm("romaji", content);
        }
        function onImportedVariantLrc(token, name, content) {
            root.completeLrcImport(token, name, content);
        }
    }
    onEnabledChanged: {
        if (!enabled)
            revokeDialogs();
    }
    function revokeDialogs() {
        startRomajiOnOpen = false;
        clearRomajiRequest();
        closeMenus();
        if (formDialog)
            formDialog.close();
        if (confirmation)
            confirmation.close();
        if (visible)
            close();
    }
    function closeMenus() {
        moreAction = LyricsVariantsPanel.NoAction;
        rowAction = LyricsVariantsPanel.NoAction;
        if (moreMenu)
            moreMenu.close();
        if (rowMenu)
            rowMenu.close();
    }
    function closeStaleRowMenu() {
        if (rowMenu.visible && !rowMenuCurrent) {
            rowAction = LyricsVariantsPanel.NoAction;
            rowMenu.close();
        }
    }
    function closeStaleEdit() {
        if (editing && formDialog.visible && variantForId(editId) === null)
            formDialog.close();
    }
    function clearRomajiRequest() {
        const token = romajiToken;
        const owner = romajiRequestOwner;
        romajiToken = "";
        romajiRequestRevision = "";
        romajiRequestOwner = null;
        if (token.length > 0 && owner && typeof owner.discardRomaji === "function")
            owner.discardRomaji(token);
    }
    function refreshQueuedRomaji() {
        queuedRomaji = managerToken.length > 0 && lyrics && typeof lyrics.queuedRomajiSource === "function" ? lyrics.queuedRomajiSource(managerToken, selectedId) : {};
    }
    function openForRomaji() {
        if (!enabled || !supported || managingQueue)
            return;
        if (opened) {
            requestRomaji();
            return;
        }
        startRomajiOnOpen = true;
        open();
    }
    function openForAdd() {
        if (!enabled || !supported || managingQueue)
            return;
        if (opened) {
            openForm("add");
            return;
        }
        startAddOnOpen = true;
        open();
    }
    function variantRows() {
        if (managingQueue)
            return storedVariants;
        const result = [
            {
                id: "",
                name: lyricsText.currentFile,
                language: "",
                script: "",
                source: "",
                kind: "",
                generated: false
            }
        ];
        for (const variant of storedVariants)
            result.push(variant);
        result.push({
            id: noLyricsId,
            name: lyricsText.noLyrics,
            language: "",
            script: "",
            source: "",
            kind: "",
            generated: false
        });
        return result;
    }
    // Uma versão salva, e não as linhas fixas da letra do arquivo e de Sem letra.
    function savedRow(row) {
        return managingQueue || (row.id.length > 0 && row.id !== noLyricsId);
    }
    function variantForId(id) {
        if (!supported || id.length === 0)
            return null;
        const stored = storedVariants;
        for (let index = 0; index < stored.length; ++index) {
            if (stored[index].id === id)
                return stored[index];
        }
        return null;
    }
    // A confirmação de excluir vale para a versão que a abriu, enquanto ela existe com o mesmo nome e a escolha não
    // muda por fora.
    function targetCurrent() {
        if (confirmTarget === null || confirmTarget.selection !== selectedId)
            return false;
        const row = variantForId(confirmTarget.id);
        return row !== null && row.name === confirmTarget.name;
    }
    function menuTargetCurrent() {
        if (menuTarget === null || menuOwner !== lyrics || menuTrack !== actionTrack || !canEdit)
            return false;
        const row = variantForId(menuTarget.id);
        return row !== null && row.name === menuTarget.name;
    }
    function rowDetails(row) {
        const pieces = [];
        const kind = versionKinds.find(choice => choice.value === row.kind);
        if (kind)
            pieces.push(kind.label);
        if (row.language.length > 0)
            pieces.push(row.language);
        if (row.script.length > 0)
            pieces.push(row.script);
        if (row.generated)
            pieces.push(lyricsText.generatedByTool);
        if (row.source.length > 0)
            pieces.push(row.source);
        return pieces.join(" · ");
    }
    function chooseVariant(variantId) {
        if (!canSelect || rows.findIndex(row => row.id === variantId) < 0)
            return;
        if (managingQueue)
            managerSelection = variantId;
        else
            lyrics.selectVariant(variantId);
    }
    // O foco vai à lista, com o cursor na versão; sem lista utilizável, ao ×.
    function focusList(variantId) {
        if (variantList.enabled && variantList.rowCount > 0) {
            variantList.restoreCursor(variantId);
            variantList.forceActiveFocus(Qt.TabFocusReason);
        } else {
            closeItem.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    function focusMore() {
        const target = moreButton.visible && moreButton.enabled ? moreButton : closeItem;
        target.forceActiveFocus(Qt.TabFocusReason);
    }
    function openMoreMenu(keyboard) {
        if (!moreButton.visible || !moreButton.enabled || childDialogOpen)
            return;
        moreAction = LyricsVariantsPanel.NoAction;
        moreMenu.openFrom(moreButton, moreButton, 0, moreButton.height, keyboard);
    }
    // O menu da linha guarda a versão da linha que o abriu; o foco volta à lista, com o cursor nessa linha.
    function openRowMenu(variantId, opener, keyboard) {
        if (!canEdit || childDialogOpen || !opener)
            return;
        const row = variantForId(variantId);
        if (row === null)
            return;
        menuTarget = {
            id: row.id,
            name: row.name
        };
        menuOwner = lyrics;
        menuTrack = actionTrack;
        rowAction = LyricsVariantsPanel.NoAction;
        rowMenu.openFrom(opener, variantList, opener.width - rowMenu.implicitWidth, opener.height, keyboard);
    }
    function openForm(mode) {
        if (!canEdit || (mode === "current" && !canSaveCurrent))
            return;
        startForm(mode);
    }
    function openQueuedForm(occurrenceId, title) {
        if (!queuedFormAvailable || visible || childDialogOpen)
            return;
        const owner = lyrics;
        const token = owner.prepareQueuedVariant(occurrenceId);
        if (token.length === 0)
            return;
        if (owner !== lyrics || !queuedFormAvailable) {
            owner.cancelQueuedVariant(token);
            return;
        }
        queuedToken = token;
        queuedTitle = title;
        startForm("queued");
    }
    function openQueuedManager(occurrenceId, displayTitle) {
        if (!queuedFormAvailable || visible || childDialogOpen || typeof lyrics.openQueuedManager !== "function")
            return;
        const token = lyrics.openQueuedManager(occurrenceId);
        if (!token.length)
            return;
        managerToken = token;
        managerTitle = displayTitle;
        managerSelection = "";
        open();
    }
    function focusRecordingSearch() {
        if (opened && recordingSearchButton.enabled)
            recordingSearchButton.forceActiveFocus(Qt.TabFocusReason);
        else if (opened)
            closeItem.forceActiveFocus(Qt.TabFocusReason);
    }
    function startForm(mode, draftText = "", draft = null) {
        formMode = mode;
        formOwner = lyrics;
        formTrack = actionTrack;
        formLyricsRevision = mode === "current" ? currentLyricsRevision : "";
        formRejected = false;
        lrcImportRejected = false;
        const romaji = mode === "romaji";
        nameField.text = draft ? draft.name : (romaji ? lyricsText.romaji : "");
        languageField.text = draft ? draft.language : (romaji ? "ja" : "");
        scriptField.text = draft ? draft.script : (romaji ? "Latn" : "");
        sourceField.text = draft ? draft.source : (romaji ? "pykakasi" : "");
        contentField.text = draft ? draft.content : draftText;
        kindField.currentIndex = draft ? Math.max(0, versionKinds.findIndex(choice => choice.value === draft.kind)) : (romaji ? 1 : 0);
        generatedField.checked = draft ? draft.generated : romaji;
        timingField.checked = false;
        formDialog.open();
    }
    function chooseLrcFile() {
        if (!lrcImportAvailable || !formCurrent || lrcPickerArmed || lrcImportToken.length > 0)
            return;
        formRejected = false;
        lrcImportRejected = false;
        lrcPickerArmed = true;
        lrcPicker.open();
    }
    function cancelLrcImport() {
        lrcPickerArmed = false;
        lrcImportToken = "";
        lrcImportPreviousContent = "";
        if (lrcPicker && lrcPicker.visible)
            lrcPicker.close();
    }
    function restoreLrcPickerFocus() {
        Qt.callLater(function () {
            if (root.formCurrent && !root.lrcPickerArmed && importLrcButton.enabled)
                importLrcButton.forceActiveFocus(Qt.TabFocusReason);
        });
    }
    function startLrcImport(file) {
        if (!lrcPickerArmed || !lrcImportAvailable || !formCurrent)
            return;
        lrcPickerArmed = false;
        const token = String(++lrcImportSerial);
        lrcImportPreviousContent = contentField.text;
        lrcImportToken = token;
        if (!formOwner.importVariantLrc(file, formTrack, token))
            completeLrcImport(token, "", "");
    }
    function completeLrcImport(token, name, content) {
        if (!formCurrent || !lrcImportAvailable || lrcImportToken !== token || token.length === 0)
            return;
        const unchanged = contentField.text === lrcImportPreviousContent;
        lrcImportToken = "";
        lrcImportPreviousContent = "";
        if (content.length === 0 || !unchanged) {
            formRejected = true;
            lrcImportRejected = true;
        } else {
            contentField.text = content;
            if (nameField.text.trim().length === 0)
                nameField.text = name;
        }
        restoreLrcPickerFocus();
    }
    function canEditRow(id) {
        return canEdit && editAvailable && variantForId(id) !== null;
    }
    // Edita a versão da linha, que pode não ser a em uso.
    function requestEdit(id) {
        if (!canEditRow(id) || childDialogOpen)
            return;
        const owner = lyrics;
        const track = actionTrack;
        const selection = selectedId;
        const draft = managingQueue ? owner.prepareQueuedVariantEdit(managerToken, id) : owner.prepareVariantEdit(id);
        if (!draft || typeof draft.token !== "string" || draft.token.length === 0)
            return;
        if (owner !== lyrics || track !== actionTrack || selection !== selectedId || !canEditRow(id) || childDialogOpen) {
            owner.cancelVariantEdit(draft.token);
            return;
        }
        editId = id;
        editToken = draft.token;
        startForm("edit", "", draft);
    }
    function submitForm(asNew) {
        if (!formSubmit.enabled || !formCurrent)
            return;
        const owner = formOwner;
        const mode = formMode;
        const name = nameField.text.trim();
        const language = languageField.text.trim();
        const script = scriptField.text.trim();
        const kind = kindField.currentValue;
        let accepted;
        if (mode === "edit")
            accepted = owner.saveVariantEdit(editToken, name, language, script, kind, contentField.text, asNew, timingField.checked);
        else if (mode === "current")
            accepted = owner.saveCurrentLyrics(name, language, script, kind, formLyricsRevision);
        else if (mode === "romaji")
            accepted = owner.saveRomaji(romajiToken, name, contentField.text);
        else if (mode === "queued")
            accepted = owner.addQueuedVariant(queuedToken, name, language, script, sourceField.text.trim(), kind, contentField.text, generatedField.checked);
        else if (managingQueue)
            accepted = owner.addQueuedManagerVariant(managerToken, name, language, script, sourceField.text.trim(), kind, contentField.text, generatedField.checked);
        else
            accepted = owner.addVariant(name, language, script, sourceField.text.trim(), kind, contentField.text, generatedField.checked);
        if (!formDialog.visible || owner !== formOwner || mode !== formMode)
            return;
        if (accepted) {
            queuedToken = "";
            editToken = "";
            if (mode === "romaji")
                romajiToken = "";
            formDialog.accept();
        } else {
            formRejected = true;
            lrcImportRejected = false;
        }
    }
    function requestRomaji() {
        if (!canGenerateRomaji || childDialogOpen)
            return;
        const owner = lyrics;
        const revision = romajiSourceRevision;
        const token = managingQueue ? owner.generateQueuedRomaji(managerToken, selectedId) : owner.generateRomaji();
        if (owner === lyrics && revision === romajiSourceRevision && visible) {
            romajiToken = token;
            romajiRequestRevision = revision;
            romajiRequestOwner = owner;
        } else if (token.length > 0) {
            owner.discardRomaji(token);
        }
    }
    function retrySave() {
        if (visible && enabled && !busy && supported && lyrics.variantsCanRetrySave)
            lyrics.retryVariantsSave();
    }
    // Pede a confirmação de excluir a versão da linha; a escolha não muda.
    function requestRemoval(id, opener) {
        const row = variantForId(id);
        if (!canEdit || row === null || childDialogOpen)
            return;
        confirmMode = "remove";
        confirmOwner = lyrics;
        confirmTrack = actionTrack;
        confirmOpener = opener;
        confirmTarget = {
            id: row.id,
            name: row.name,
            selection: selectedId,
            title: managingQueue ? managerTitle : lyrics.title ?? ""
        };
        confirmation.open();
    }
    function requestReload(opener) {
        if (!canReload || childDialogOpen)
            return;
        if (!lyrics.variantsHasPendingChange) {
            if (managingQueue)
                lyrics.reloadQueuedManager(managerToken);
            else
                lyrics.reloadVariants();
            return;
        }
        confirmMode = "reload";
        confirmOwner = lyrics;
        confirmTrack = actionTrack;
        confirmOpener = opener;
        confirmTarget = null;
        confirmation.open();
    }
    function confirmQuestion() {
        if (confirmMode === "reload")
            return noTrackToReload ? lyricsText.abandonPending : lyricsText.reloadLyrics;
        return confirmTarget === null ? "" : lyricsText.deleteVersionTitle.arg(confirmTarget.name);
    }
    function confirmConsequence() {
        if (confirmMode === "reload")
            return noTrackToReload ? lyricsText.abandonWithoutTrackAdvice : lyricsText.reloadAdvice;
        if (confirmTarget === null)
            return "";
        return confirmTarget.title.length > 0 ? navigationText.fillTwo(lyricsText.deleteTrackVersionAdvice, confirmTarget.name, confirmTarget.title) : lyricsText.deleteVersionAdvice.arg(confirmTarget.name);
    }
    function confirmAction() {
        if (!confirmation.confirmEnabled || !confirmCurrent)
            return;
        const owner = confirmOwner;
        let accepted;
        if (confirmMode === "reload")
            accepted = managingQueue ? owner.reloadQueuedManager(managerToken) : owner.reloadVariants();
        else
            accepted = managingQueue ? owner.removeQueuedVariant(managerToken, confirmTarget.id) : owner.removeVariant(confirmTarget.id);
        if (accepted)
            confirmation.close();
    }
    component FieldLabel: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        wrapMode: Text.WordWrap
        Accessible.ignored: true
    }
    component VersionInput: TextField {
        id: input
        Layout.fillWidth: true
        implicitHeight: root.contract.controlTargetPreferred
        enabled: root.formCurrent
        activeFocusOnTab: true
        selectByMouse: true
        maximumLength: 128
        color: root.contract.textPrimaryColor
        selectionColor: root.contract.accentColor
        selectedTextColor: root.contract.accentTextColor
        Accessible.role: Accessible.EditableText
        Accessible.id: objectName
        Accessible.focusable: enabled
        Accessible.focused: activeFocus
        background: Rectangle {
            color: root.contract.surfaceColor
            radius: root.contract.radiusSmall
            border.width: input.activeFocus ? 3 : 1
            border.color: input.activeFocus ? root.contract.focusColor : root.contract.borderColor
        }
    }
    // 1. A recuperação de uma gravação pendente: o aviso leva o status e as ações; o status abaixo some.
    AuroraNotice {
        id: recoveryNotice
        contract: root.contract
        controlId: "lyrics-variants-recovery"
        width: parent ? parent.width : implicitWidth
        visible: root.recoveryShown
        tone: AuroraNotice.Warning
        text: root.statusText
        primaryActionText: root.retryShown ? lyricsText.trySave : root.reloadText
        secondaryActionText: root.retryShown ? root.reloadText : ""
        primaryButton.enabled: root.canReload
        onPrimaryTriggered: {
            if (root.retryShown)
                root.retrySave();
            else
                root.requestReload(recoveryNotice.primaryButton);
        }
        // O botão secundário não é exposto pelo aviso: quem abriu é quem tinha o foco.
        onSecondaryTriggered: root.requestReload(null)
    }
    // 2. As ações do topo; o ⋯ guarda Salvar letra atual e Gerar romaji e some se os dois somem.
    Flow {
        width: parent ? parent.width : implicitWidth
        spacing: 8
        AuroraButton {
            id: recordingSearchButton
            contract: root.contract
            controlId: "lyrics-variant-search-lrclib"
            kind: AuroraButton.Tonal
            compact: true
            iconName: "search"
            text: lyricsText.searchLrclib
            visible: root.recordingSearchSupported
            enabled: root.recordingSearchAvailable && !root.childDialogOpen
            onClicked: {
                if (!enabled)
                    return;
                if (root.managingQueue) {
                    const tags = root.lyrics.queuedLyricsMetadata ?? {};
                    root.recordingSearchRequested(root.managerToken, tags.title ?? "", tags.artist ?? "", tags.album ?? "", tags.durationMs ?? 0, root.managerTitle);
                } else {
                    root.recordingSearchRequested("", root.lyrics.title, root.lyrics.artist, root.lyrics.album ?? "", root.lyrics.durationMs ?? 0, root.lyrics.title);
                }
            }
        }
        AuroraButton {
            id: addButton
            contract: root.contract
            controlId: "lyrics-variant-add"
            kind: AuroraButton.Tonal
            compact: true
            iconName: "plus"
            text: lyricsText.addVersion
            enabled: root.canEdit
            onClicked: root.openForm("add")
        }
        AuroraIconButton {
            id: moreButton
            // Enter e Espaço abrem o menu pelo teclado; o clique, não.
            property bool pointerPress: false
            property bool spacePress: false
            contract: root.contract
            controlId: "lyrics-variant-more"
            iconName: "more"
            tonal: true
            drawnSize: 32
            iconSize: 16
            visible: root.saveCurrentShown || root.romajiShown
            text: controlsText.moreActions
            Keys.onPressed: event => {
                moreButton.spacePress = event.key === Qt.Key_Space;
            }
            onPressed: pointerPress = !spacePress
            onCanceled: {
                pointerPress = false;
                spacePress = false;
            }
            onClicked: {
                const keyboard = !pointerPress;
                pointerPress = false;
                spacePress = false;
                root.openMoreMenu(keyboard);
            }
        }
    }
    // 3. O status, o do romaji e a dica de salvar a letra carregada.
    Text {
        objectName: "lyrics-variants-status"
        width: parent ? parent.width : implicitWidth
        visible: !recoveryNotice.visible && text.length > 0
        text: root.statusText
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Text {
        width: parent ? parent.width : implicitWidth
        visible: text.length > 0
        text: root.romajiStatusText
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Text {
        width: parent ? parent.width : implicitWidth
        visible: !root.managingQueue && root.selectedVariant !== null
        text: lyricsText.selectCurrentToSave
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeBody
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    // 4. Mais de um resultado online: a escolha e a prévia numa superfície.
    RowLayout {
        width: parent ? parent.width : implicitWidth
        visible: root.showOnlineCandidates
        spacing: 12
        Text {
            text: lyricsText.searchResult
            textFormat: Text.PlainText
            color: root.contract.textPrimaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            Accessible.ignored: true
        }
        AuroraSelect {
            id: onlineChoice
            contract: root.contract
            controlId: "lyrics-online-candidates"
            label: lyricsText.searchResult
            Layout.fillWidth: true
            enabled: root.canSelect && root.showOnlineCandidates
            model: root.onlineCandidates
            textRole: "label"
            currentIndex: root.onlineCandidates.findIndex(candidate => candidate.index === root.selectedOnlineCandidate)
            onActivated: index => {
                const row = root.onlineCandidates[index];
                if (enabled && row)
                    root.lyrics.selectOnlineLyricsCandidate(row.index);
            }
        }
    }
    Rectangle {
        width: parent ? parent.width : implicitWidth
        implicitHeight: onlinePreview.implicitHeight + 24
        visible: root.showOnlineCandidates && onlinePreview.text.length > 0
        color: root.contract.surfaceColor
        radius: root.contract.radiusControl
        Text {
            id: onlinePreview
            objectName: "lyrics-online-preview"
            anchors.fill: parent
            anchors.margins: 12
            visible: root.showOnlineCandidates && text.length > 0
            text: root.showOnlineCandidates ? root.lyrics.plainText : ""
            textFormat: Text.PlainText
            maximumLineCount: 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            color: root.contract.textSecondaryColor
            font.family: root.contract.bodyFontFamily
            font.pixelSize: root.contract.typeBody
            Accessible.role: Accessible.StaticText
        }
    }
    // 5. As versões: a marcada é a em uso; só as salvas têm selo e ⋯.
    AuroraChoiceList {
        id: variantList
        contract: root.contract
        controlId: "lyrics-variants-list"
        label: lyricsText.versionsTitle
        width: parent ? parent.width : implicitWidth
        rows: root.choiceRows
        selectedKey: root.selectedId
        titleObjectName: "lyrics-variant-name"
        moreMenuOpen: rowMenu.visible
        enabled: root.canSelect
        onChosen: (index, key) => root.chooseVariant(key)
        onMoreRequested: (index, key, opener, keyboard) => root.openRowMenu(key, opener, keyboard)
    }
    // 6. Como escolher, editar e excluir; na fila, escolher não usa a versão no player.
    Text {
        objectName: "lyrics-variants-hint"
        width: parent ? parent.width : implicitWidth
        visible: !root.managingQueue
        text: lyricsText.versionsHint
        textFormat: Text.PlainText
        color: root.contract.textSecondaryColor
        font.family: root.contract.bodyFontFamily
        font.pixelSize: root.contract.typeCaption
        wrapMode: Text.WordWrap
    }
    Dialog {
        id: formDialog
        objectName: "lyrics-variant-form"
        parent: root.parent
        anchors.centerIn: parent
        width: Math.min(600, parent ? parent.width - root.contract.spacingUnit * 8 : 600)
        height: Math.min(620, parent ? parent.height - root.contract.spacingUnit * 8 : 620)
        padding: root.contract.spacingUnit * 3
        modal: true
        focus: true
        popupType: Popup.Item
        closePolicy: Popup.CloseOnEscape
        onOpened: nameField.forceActiveFocus(Qt.TabFocusReason)
        onAboutToHide: root.cancelLrcImport()
        onClosed: {
            const mode = root.formMode;
            const owner = root.formOwner;
            const token = root.queuedToken;
            const edited = root.editToken;
            const editedId = root.editId;
            root.formMode = "";
            root.formOwner = null;
            root.formTrack = "";
            root.formLyricsRevision = "";
            root.editToken = "";
            root.editId = "";
            root.queuedToken = "";
            root.queuedTitle = "";
            if (mode === "queued") {
                if (owner && token.length > 0)
                    owner.cancelQueuedVariant(token);
                root.queuedFormClosed(token.length === 0);
            } else if (mode === "edit") {
                if (owner && edited.length > 0)
                    owner.cancelVariantEdit(edited);
                if (root.visible && root.enabled)
                    root.focusList(editedId);
            } else if (mode === "romaji") {
                root.clearRomajiRequest();
                if (root.visible && root.enabled)
                    root.focusMore();
            } else if (root.visible && root.enabled) {
                if (mode === "current")
                    root.focusMore();
                else
                    addButton.forceActiveFocus(Qt.TabFocusReason);
            }
        }
        background: Rectangle {
            color: root.contract.surfaceRaisedColor
            radius: root.contract.radiusMedium
            border.width: 1
            border.color: root.contract.borderColor
        }
        contentItem: ColumnLayout {
            spacing: root.contract.spacingUnit * 2
            Accessible.role: Accessible.Dialog
            Accessible.name: formHeading.text
            RowLayout {
                Layout.fillWidth: true
                Text {
                    id: formHeading
                    Layout.fillWidth: true
                    text: root.editing ? lyricsText.editVersionTitle : root.formMode === "romaji" ? lyricsText.reviewRomaji : root.formMode === "current" ? lyricsText.saveCurrent : lyricsText.addVersionTitle
                    textFormat: Text.PlainText
                    color: root.contract.textPrimaryColor
                    font.bold: true
                    font.pixelSize: root.contract.typeTitle
                    wrapMode: Text.Wrap
                    Accessible.ignored: true
                }
                AccessibleTransportButton {
                    id: importLrcButton
                    objectName: "lyrics-variant-import-lrc"
                    contract: root.contract
                    text: root.lrcImportToken.length > 0 ? lyricsText.readingLrc : lyricsText.importLrc
                    visible: root.lrcImportAvailable
                    enabled: visible && root.formCurrent && !root.lrcPickerArmed && root.lrcImportToken.length === 0
                    onClicked: root.chooseLrcFile()
                }
            }
            Text {
                objectName: "lyrics-variant-queued-target"
                Layout.fillWidth: true
                visible: root.formMode === "queued"
                text: root.queuedTitle
                textFormat: Text.PlainText
                color: root.contract.textSecondaryColor
                elide: Text.ElideRight
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            ScrollView {
                id: formScroll
                objectName: "lyrics-variant-form-scroll"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical: AccessibleScrollBar {
                    contract: root.contract
                }
                ColumnLayout {
                    width: formScroll.availableWidth
                    spacing: root.contract.spacingUnit * 2
                    FieldLabel {
                        text: lyricsText.versionName
                    }
                    VersionInput {
                        id: nameField
                        objectName: "lyrics-variant-name-input"
                        Accessible.name: lyricsText.versionName
                        placeholderText: lyricsText.versionNameHint
                        KeyNavigation.tab: root.formMode === "romaji" ? contentField : languageField
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: root.contract.spacingUnit * 2
                        FieldLabel {
                            text: lyricsText.optionalLanguage
                        }
                        FieldLabel {
                            text: lyricsText.optionalScript
                        }
                        VersionInput {
                            id: languageField
                            objectName: "lyrics-variant-language-input"
                            maximumLength: 64
                            Accessible.name: lyricsText.language
                            placeholderText: lyricsText.languageHint
                            readOnly: root.formMode === "romaji"
                            KeyNavigation.tab: scriptField
                        }
                        VersionInput {
                            id: scriptField
                            objectName: "lyrics-variant-script-input"
                            maximumLength: 64
                            Accessible.name: lyricsText.script
                            placeholderText: lyricsText.scriptHint
                            readOnly: root.formMode === "romaji"
                            KeyNavigation.tab: kindField
                        }
                    }
                    FieldLabel {
                        text: lyricsText.versionType
                    }
                    ComboBox {
                        id: kindField
                        objectName: "lyrics-variant-kind-input"
                        Layout.fillWidth: true
                        implicitHeight: root.contract.controlTargetPreferred
                        enabled: root.formCurrent && root.formMode !== "romaji"
                        textRole: "label"
                        valueRole: "value"
                        model: root.versionKinds
                        Accessible.name: lyricsText.versionType
                        KeyNavigation.tab: root.textEntryMode ? sourceField : formSubmit
                        contentItem: Text {
                            text: kindField.displayText
                            textFormat: Text.PlainText
                            color: root.contract.textPrimaryColor
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            color: root.contract.surfaceColor
                            radius: root.contract.radiusSmall
                            border.width: kindField.activeFocus ? 3 : 1
                            border.color: kindField.activeFocus ? root.contract.focusColor : root.contract.borderColor
                        }
                    }
                    FieldLabel {
                        visible: root.textEntryMode
                        text: lyricsText.optionalOrigin
                    }
                    VersionInput {
                        id: sourceField
                        objectName: "lyrics-variant-source-input"
                        visible: root.textEntryMode
                        maximumLength: 2048
                        readOnly: root.formMode === "romaji" || root.editing
                        Accessible.name: lyricsText.origin
                        KeyNavigation.tab: contentField
                    }
                    FieldLabel {
                        visible: root.textEntryMode
                        text: root.editing ? lyricsText.editingAdvice : root.formMode === "romaji" ? lyricsText.romajiAdvice : lyricsText.pasteAdvice
                    }
                    TextArea {
                        id: contentField
                        objectName: "lyrics-variant-content-input"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180
                        visible: root.textEntryMode
                        enabled: root.formCurrent
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        activeFocusOnTab: true
                        color: root.contract.textPrimaryColor
                        selectionColor: root.contract.accentColor
                        selectedTextColor: root.contract.accentTextColor
                        Accessible.role: Accessible.EditableText
                        Accessible.name: lyricsText.lyricsOrLrc
                        KeyNavigation.tab: root.editing ? timingField : (root.formMode === "romaji" ? formSubmit : generatedField)
                        background: Rectangle {
                            color: root.contract.surfaceColor
                            radius: root.contract.radiusSmall
                            border.width: contentField.activeFocus ? 3 : 1
                            border.color: contentField.activeFocus ? root.contract.focusColor : root.contract.borderColor
                        }
                    }
                    CheckBox {
                        id: generatedField
                        objectName: "lyrics-variant-generated-input"
                        Layout.fillWidth: true
                        visible: root.textEntryMode
                        enabled: root.formCurrent && root.formMode !== "romaji" && !root.editing
                        text: lyricsText.generatedText
                        Accessible.name: text
                        KeyNavigation.tab: formSubmit
                        contentItem: Text {
                            text: generatedField.text
                            textFormat: Text.PlainText
                            color: root.contract.textPrimaryColor
                            leftPadding: generatedField.indicator.width + generatedField.spacing
                            verticalAlignment: Text.AlignVCenter
                            wrapMode: Text.WordWrap
                        }
                    }
                    CheckBox {
                        id: timingField
                        objectName: "lyrics-variant-timing-input"
                        Layout.fillWidth: true
                        visible: root.editing
                        enabled: root.formCurrent
                        text: lyricsText.allowTimingChanges
                        Accessible.name: text
                        KeyNavigation.tab: formSubmit
                        contentItem: Text {
                            text: timingField.text
                            textFormat: Text.PlainText
                            color: root.contract.textPrimaryColor
                            leftPadding: timingField.indicator.width + timingField.spacing
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: root.formRejected
                text: root.lrcImportRejected ? lyricsText.lrcImportRejected : root.editing ? lyricsText.editRejected : root.formMode === "romaji" ? lyricsText.romajiRejected : root.formMode === "queued" ? lyricsText.queuedRejected : lyricsText.addRejected
                textFormat: Text.PlainText
                color: root.contract.textSecondaryColor
                wrapMode: Text.WordWrap
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            RowLayout {
                Layout.fillWidth: true
                Item {
                    Layout.fillWidth: true
                }
                AccessibleTransportButton {
                    contract: root.contract
                    text: lyricsText.cancel
                    onClicked: formDialog.reject()
                }
                AccessibleTransportButton {
                    objectName: "lyrics-variant-save-copy"
                    contract: root.contract
                    text: lyricsText.saveAsNew
                    visible: root.editing
                    enabled: visible && formSubmit.enabled
                    onClicked: if (enabled)
                        root.submitForm(true)
                }
                AccessibleActionButton {
                    id: formSubmit
                    controlId: "lyrics-variant-submit"
                    contract: root.contract
                    text: root.editing ? lyricsText.saveChanges : lyricsText.save
                    enabled: root.formCurrent && !root.lrcPickerArmed && root.lrcImportToken.length === 0 && (root.formMode !== "queued" || root.queuedFormAvailable) && nameField.text.trim().length > 0 && (root.formMode === "current" || contentField.text.trim().length > 0)
                    KeyNavigation.tab: nameField
                    onClicked: root.submitForm(false)
                }
            }
        }
    }
    NativeDialogs.FileDialog {
        id: lrcPicker
        objectName: "lyrics-variant-lrc-picker"
        title: lyricsText.selectLrc
        modality: Qt.WindowModal
        parentWindow: root.parent ? root.parent.Window.window : null
        popupType: Popup.Item
        fileMode: NativeDialogs.FileDialog.OpenFile
        nameFilters: [lyricsText.lrcFilter]
        onAccepted: root.startLrcImport(selectedFile)
        onRejected: {
            root.lrcPickerArmed = false;
            root.restoreLrcPickerFocus();
        }
    }
    AuroraConfirmDialog {
        id: confirmation
        contract: root.contract
        controlId: "lyrics-variant-confirm"
        destructive: true
        question: root.confirmQuestion()
        consequence: root.confirmConsequence()
        confirmText: root.confirmMode === "reload" ? (root.noTrackToReload ? lyricsText.abandon : lyricsText.reload) : lyricsText.deleteAction
        confirmEnabled: root.confirmCurrent
        // A resposta do backend decide se fecha; o foco volta a quem abriu.
        closesOnConfirm: false
        restoresFocus: false
        onAboutToShow: {
            if (!root.confirmOpener)
                root.confirmOpener = previousFocus;
        }
        onConfirmed: root.confirmAction()
        onClosed: {
            const opener = root.confirmOpener;
            root.confirmOpener = null;
            root.confirmOwner = null;
            root.confirmTarget = null;
            root.confirmMode = "";
            if (!root.visible || !root.enabled)
                return;
            const target = opener && opener.visible && opener.enabled ? opener : root.closeItem;
            target.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    // Salvar letra atual e Gerar romaji agem quando o menu fecha; o foco volta ao ⋯.
    AuroraMenu {
        id: moreMenu
        objectName: "lyrics-variants-more-menu"
        contract: root.contract
        onClosed: {
            const action = root.moreAction;
            root.moreAction = LyricsVariantsPanel.NoAction;
            if (!root.visible || !root.enabled)
                return;
            if (action === LyricsVariantsPanel.SaveCurrent)
                root.openForm("current");
            else if (action === LyricsVariantsPanel.Romaji)
                root.requestRomaji();
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "lyrics-variant-save-current"
            iconName: "check"
            text: lyricsText.saveCurrent
            visible: root.saveCurrentShown
            enabled: root.canSaveCurrent
            height: visible ? implicitHeight : 0
            onTriggered: root.moreAction = LyricsVariantsPanel.SaveCurrent
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "lyrics-variant-generate-romaji"
            iconName: "lyrics"
            text: lyricsText.generateRomaji
            visible: root.romajiShown
            enabled: root.canGenerateRomaji
            height: visible ? implicitHeight : 0
            onTriggered: root.moreAction = LyricsVariantsPanel.Romaji
        }
    }
    // Editar versão e Excluir versão… agem só sobre a versão da linha que abriu o menu, quando o menu fecha.
    AuroraMenu {
        id: rowMenu
        objectName: "lyrics-variant-row-menu"
        contract: root.contract
        onClosed: {
            const action = root.rowAction;
            const target = root.menuTarget;
            const current = root.menuTargetCurrent();
            root.rowAction = LyricsVariantsPanel.NoAction;
            root.menuTarget = null;
            root.menuOwner = null;
            root.menuTrack = "";
            if (!current || !root.visible || !root.enabled)
                return;
            if (action === LyricsVariantsPanel.Edit)
                root.requestEdit(target.id);
            else if (action === LyricsVariantsPanel.Remove)
                root.requestRemoval(target.id, variantList);
        }
        AuroraMenuItem {
            id: editItem
            contract: root.contract
            controlId: "lyrics-variant-edit"
            iconName: "pencil"
            text: lyricsText.editVersion
            visible: root.editAvailable
            enabled: visible && root.rowMenuCurrent
            height: visible ? implicitHeight : 0
            onTriggered: root.rowAction = LyricsVariantsPanel.Edit
        }
        AuroraMenuSeparator {
            contract: root.contract
            visible: editItem.visible
            height: visible ? implicitHeight : 0
        }
        AuroraMenuItem {
            contract: root.contract
            controlId: "lyrics-variant-remove"
            iconName: "trash"
            danger: true
            text: lyricsText.deleteVersion
            enabled: root.rowMenuCurrent
            onTriggered: root.rowAction = LyricsVariantsPanel.Remove
        }
    }
}
