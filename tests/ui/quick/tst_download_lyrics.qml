import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "DownloadLyricsPanel"
    when: windowShown

    property var shell: null
    property var backend: null
    property var currentBackend: null

    Component {
        id: backendComponent
        QtObject {
            id: fake
            property bool hasRequest: true
            property bool busy: false
            property bool canSave: true
            property bool canSavePasted: true
            property bool canRetry: true
            property bool canRetrySave: false
            property bool canDismiss: true
            property bool hasLyricsPage: false
            property bool lyricsCopyProtected: false
            property bool recordingSearchBusy: false
            property string lyricsAttribution: ""
            property string album: ""
            property string recordingResultToken: ""
            property var recordings: []
            property string pendingDiscardToken: ""
            property string title: "Original 日本語"
            property string artist: "Synthetic artist"
            property string requestToken: "request-a"
            property string statusText: "<b>Confira as versões</b>"
            property var candidates: [
                {
                    index: 42,
                    label: "<b>Original 日本語</b>",
                    text: "[00:01.001]独自のテスト\n[00:05.000]次の行",
                    synced: true
                },
                {
                    index: 7,
                    label: "Romanizada",
                    text: "<i>Dokujino tesuto</i>\nTsugino gyō",
                    synced: false
                }
            ]
            property int retryCalls: 0
            property int recordingSearchCalls: 0
            property int recordingSaveCalls: 0
            property int recordingCancelCalls: 0
            property int saveCalls: 0
            property int pasteCalls: 0
            property int batchCalls: 0
            property var submittedVersions: []
            property int retrySaveCalls: 0
            property int discardCalls: 0
            property int dismissCalls: 0
            property int openLyricsPageCalls: 0
            property string submittedTitle: ""
            property string submittedArtist: ""
            property int submittedIndex: -1
            property string submittedName: ""
            property string submittedLanguage: ""
            property string submittedScript: ""
            property string submittedKind: ""
            property string submittedToken: ""
            property string submittedDiscardToken: ""
            property string submittedContent: ""
            property string submittedRecordingId: ""
            property string submittedRecordingResult: ""
            property bool submittedLyricsPageSource: false
            property bool retryAccepted: true
            property bool pasteAccepted: true
            signal changed
            function retry(title, artist) {
                fake.retryCalls++;
                fake.submittedTitle = title;
                fake.submittedArtist = artist;
                if (fake.retryAccepted) {
                    fake.title = title;
                    fake.artist = artist;
                    fake.changed();
                }
                return fake.retryAccepted;
            }
            function searchRecordings(token, title, artist) {
                ++fake.recordingSearchCalls;
                fake.submittedToken = token;
                fake.submittedTitle = title;
                fake.submittedArtist = artist;
                return true;
            }
            function cancelRecordingSearch() {
                ++fake.recordingCancelCalls;
                fake.recordingResultToken = "";
                fake.recordings = [];
            }
            function previewRecordingCandidate(requestToken, resultToken, id, format) {
                return "<b>Text " + id + " / " + format + "</b>";
            }
            function saveRecordingCandidate(requestToken, resultToken, id, format) {
                ++fake.recordingSaveCalls;
                fake.submittedToken = requestToken;
                fake.submittedRecordingResult = resultToken;
                fake.submittedRecordingId = id;
                fake.submittedIndex = format;
                return true;
            }
            function saveCandidate(index, name, language, script, kind) {
                fake.saveCalls++;
                fake.submittedIndex = index;
                fake.submittedName = name;
                fake.submittedLanguage = language;
                fake.submittedScript = script;
                fake.submittedKind = kind;
                return true;
            }
            function savePasted(token, content, name, language, script, kind, lyricsPageSource) {
                ++fake.pasteCalls;
                fake.submittedToken = token;
                fake.submittedContent = content;
                fake.submittedName = name;
                fake.submittedLanguage = language;
                fake.submittedScript = script;
                fake.submittedKind = kind;
                fake.submittedLyricsPageSource = lyricsPageSource === true;
                return fake.pasteAccepted;
            }
            function saveLetrasVersions(token, versions) {
                ++fake.batchCalls;
                fake.submittedToken = token;
                fake.submittedVersions = versions;
                return fake.pasteAccepted;
            }
            function openLyricsPage(token) {
                ++fake.openLyricsPageCalls;
                fake.submittedToken = token;
                return true;
            }
            function retrySave() {
                fake.retrySaveCalls++;
                return true;
            }
            function discardPendingSave(requestToken, discardToken) {
                ++fake.discardCalls;
                fake.submittedToken = requestToken;
                fake.submittedDiscardToken = discardToken;
                fake.pendingDiscardToken = "";
                return true;
            }
            function dismiss() {
                fake.dismissCalls++;
                return true;
            }
        }
    }
    Component {
        id: windowComponent
        ApplicationWindow {
            width: 720
            height: 520
            visible: true
            property alias panel: acquisitionPanel
            Button {
                id: opener
                objectName: "download-lyrics-opener"
                text: "Letras"
                onClicked: acquisitionPanel.open()
            }
            DownloadLyricsPanel {
                id: acquisitionPanel
                contract: testShellUiContract // qmllint disable unqualified
                backend: testCase.currentBackend
            }
        }
    }

    function init() {
        backend = createTemporaryObject(backendComponent, testCase);
        verify(backend);
        currentBackend = backend;
        shell = createTemporaryObject(windowComponent, null);
        verify(shell);
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        shell.panel.open();
        tryCompare(shell.panel, "opened", true);
        verify(waitForPolish(shell));
    }
    function cleanup() {
        if (shell) {
            shell.panel.close();
            shell.destroy();
        }
        shell = null;
        currentBackend = null;
        backend = null;
        wait(0);
    }
    function field(suffix) {
        const item = findChild(shell.panel, "download-lyrics-" + suffix);
        verify(item !== null, "The acquisition dialog exposes " + suffix);
        return item;
    }
    function prepareVersion(kindIndex) {
        field("version-name").text = "Versão revisada";
        field("kind").currentIndex = kindIndex;
    }
    // Chooses a found version as a click on its row would.
    function chooseCandidate(index) {
        const candidates = field("candidates");
        candidates.chosen(index, candidates.rows[index].key);
        compare(candidates.selectedKey, candidates.rows[index].key);
    }
    function scenePoint(item, x, y) {
        return item.mapToItem(shell.contentItem, x, y);
    }
    // Clicks once the dialog has laid out what the last change showed and scrolled the item into view.
    function clickWhenPlaced(item) {
        verify(item);
        verify(waitForPolish(shell));
        shell.panel.reveal(item);
        mouseClick(item);
    }
    function clickRow(list, index) {
        verify(waitForPolish(shell));
        tryVerify(() => list.rowAt(index) !== null);
        clickWhenPlaced(list.rowAt(index));
    }
    // Every visible Aurora button of the dialog, with its kind.
    function visibleButtons(item, found) {
        for (const child of item.children) {
            if (!child.visible)
                continue;
            if (child.kind !== undefined && child.controlId !== undefined && child.iconOnly !== undefined)
                found.push(child);
            visibleButtons(child, found);
        }
        return found;
    }
    function primaryButtons() {
        return visibleButtons(shell.panel.contentItem, []).filter(button => button.kind === AuroraButton.Primary).map(button => button.controlId);
    }
    function formatOption(index) {
        return findChild(field("recording-formats"), "download-lyrics-recording-formats-" + index);
    }
    function showRecordings(recordings) {
        press(field("search-recordings"));
        backend.recordings = recordings;
        backend.recordingResultToken = "result-a";
        const list = field("recordings");
        tryVerify(() => list.visible && list.rows.length === recordings.length);
        verify(waitForPolish(shell));
        tryVerify(() => list.rowAt(0) !== null);
        return list;
    }
    function test_licensedPreviewDoesNotExposeSelectableText() {
        backend.lyricsAttribution = "<b>Writer</b> · Publisher";
        backend.lyricsCopyProtected = true;
        backend.canSave = false;
        const regular = field("preview");
        const protectedPreview = field("protected-preview");
        const credit = field("provider-credit");
        verify(!regular.visible && protectedPreview.visible && credit.visible);
        compare(regular.text, "");
        compare(protectedPreview.text, backend.candidates[0].text);
        compare(protectedPreview.textFormat, Text.PlainText);
        compare(credit.text, backend.lyricsAttribution);
        prepareVersion(0);
        shell.panel.saveVersion();
        compare(backend.saveCalls, 0);
    }
    function test_letrasVersionsAreSubmittedTogether() {
        backend.hasLyricsPage = true;
        shell.panel.togglePaste();
        // The Letras page as the source is an Aurora check box.
        const source = field("pasted-letras-source");
        verify(source instanceof CheckBox);
        verify(findChild(source, "check-icon"), "The Letras source is an AuroraCheckBox");
        compare(source.text, "Usar página do Letras como origem");
        shell.panel.pasteFromLetras = true;
        verify(source.checked);
        const content = field("pasted-content");
        content.text = "Original";
        prepareVersion(0);
        field("version-name").text = "Original";
        const add = field("stage-version");
        const undo = field("undo-staged-version");
        const staged = field("staged");
        // The label names what "Salvar versões" will save, wrapping instead of cutting.
        compare(staged.wrapMode, Text.WordWrap);
        compare(staged.elide, Text.ElideNone);
        compare(add.kind, AuroraButton.Tonal);
        compare(add.text, "Colar outra versão");
        verify(!staged.visible);
        verify(add.enabled);
        add.clicked();
        compare(content.text, "");
        compare(backend.batchCalls, 0);
        verify(staged.visible);
        compare(staged.text, "Prontas para salvar: Original");
        verify(undo.visible);
        compare(undo.kind, AuroraButton.Quiet);
        compare(undo.text, "Editar a última adicionada");
        compare(field("save").text, "Salvar versões");
        verify(!field("dismiss").enabled);
        shell.panel.close();
        tryCompare(shell.panel, "opened", false);
        shell.panel.open();
        tryCompare(shell.panel, "opened", true);
        compare(shell.panel.stagedVersions.length, 1);
        content.text = "Tradução";
        prepareVersion(2);
        field("version-name").text = "Tradução";
        field("language").text = "pt";
        press(add);
        compare(staged.text, "Prontas para salvar: Original, Tradução");
        verify(waitForPolish(shell));
        verify(!staged.truncated, "Both names stay readable");
        verify(staged.width <= staged.parent.width + 0.5);
        compare(backend.batchCalls, 0);
        // Taking the last one back keeps it in the draft, which is saved with the batch.
        press(undo);
        compare(staged.text, "Prontas para salvar: Original");
        compare(content.text, "Tradução");
        compare(field("language").text, "pt");
        shell.panel.saveVersion();
        compare(backend.batchCalls, 1);
        compare(backend.submittedToken, "request-a");
        compare(backend.submittedVersions.length, 2);
        compare(backend.submittedVersions[0].kind, "original");
        compare(backend.submittedVersions[1].kind, "translation");
        compare(backend.submittedVersions[1].language, "pt");
    }
    function test_linkAndAttributionRequireExplicitActions() {
        const link = field("open-letras-page");
        const attribution = field("pasted-letras-source");
        verify(!link.visible);
        backend.hasLyricsPage = true;
        verify(link.visible);
        compare(backend.openLyricsPageCalls, 0);
        link.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        compare(backend.openLyricsPageCalls, 1);
        compare(backend.submittedToken, "request-a");

        shell.panel.togglePaste();
        verify(attribution.visible);
        verify(!attribution.checked);
        const content = field("pasted-content");
        tryVerify(() => content.activeFocus);
        content.text = "Synthetic romaji";
        prepareVersion(1);
        keyClick(Qt.Key_Tab);
        verify(attribution.activeFocus);
        keyClick(Qt.Key_Space);
        verify(attribution.checked);
        shell.panel.saveVersion();
        compare(backend.pasteCalls, 1);
        verify(backend.submittedLyricsPageSource);
        verify(!attribution.checked);
        shell.panel.saveVersion();
        compare(backend.pasteCalls, 2);
        verify(!backend.submittedLyricsPageSource);

        backend.requestToken = "request-b";
        link.clicked();
        compare(backend.openLyricsPageCalls, 1);
    }
    function press(item) {
        verify(item.enabled);
        item.Accessible.pressAction();
    }

    function test_openingPreviewsWithoutLookupSaveOrDismiss() {
        compare(shell.panel.objectName, "download-lyrics-panel");
        verify(shell.panel.modal);
        verify(shell.panel.focus);
        compare(shell.panel.popupType, Popup.Item);
        compare(field("title").text, backend.title);
        compare(field("artist").text, backend.artist);
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
        compare(backend.dismissCalls, 0);
    }
    function test_allCandidateFormsAndMarkupRemainPlainText() {
        const candidates = field("candidates");
        const preview = field("preview");
        compare(candidates.count, 2);
        compare(candidates.Accessible.name, "Versão encontrada");
        compare(candidates.rows[0].title, backend.candidates[0].label);
        compare(candidates.rows[0].chips.length, 0);
        tryVerify(() => candidates.rowAt(0) !== null);
        compare(findChild(candidates.rowAt(0), "download-lyrics-candidates-title").text, backend.candidates[0].label);
        compare(findChild(candidates.rowAt(0), "download-lyrics-candidates-title").textFormat, Text.PlainText);
        compare(preview.textFormat, TextEdit.PlainText);
        verify(preview.readOnly);
        // The first found version is chosen on opening, as before.
        compare(candidates.selectedKey, candidates.rows[0].key);
        compare(preview.text, backend.candidates[0].text);
        chooseCandidate(1);
        compare(preview.text, backend.candidates[1].text);
        chooseCandidate(0);
        compare(preview.text, backend.candidates[0].text);
        compare(field("status").text, backend.statusText);
        compare(field("status").textFormat, Text.PlainText);
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
    }
    function test_searchRequiresClickAndUsesCorrectedMetadata() {
        const title = field("title");
        const artist = field("artist");
        title.text = "Corrected title";
        artist.text = "Corrected artist";
        title.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(backend.retryCalls, 0);
        press(field("search"));
        compare(backend.retryCalls, 1);
        compare(backend.submittedTitle, "Corrected title");
        compare(backend.submittedArtist, "Corrected artist");
        compare(backend.saveCalls, 0);
    }
    // A new search starts the found versions at their first row, as on opening, whatever row was chosen before.
    function test_newSearchStartsTheFoundVersionsAtTheFirstRow() {
        chooseCandidate(1);
        const candidates = field("candidates");
        const preview = field("preview");
        compare(preview.text, backend.candidates[1].text);
        press(field("search"));
        compare(backend.retryCalls, 1);
        backend.candidates = [
            {
                index: 3,
                label: "Nova original",
                text: "[00:02.000]Nova linha",
                synced: true
            },
            {
                index: 4,
                label: "Nova tradução",
                text: "Outra linha",
                synced: false
            }
        ];
        tryCompare(candidates, "selectedKey", candidates.rows[0].key);
        tryCompare(preview, "text", "[00:02.000]Nova linha");
        // A refused search keeps the chosen row.
        chooseCandidate(1);
        backend.retryAccepted = false;
        press(field("search"));
        compare(backend.retryCalls, 2);
        compare(candidates.selectedKey, candidates.rows[1].key);
        compare(preview.text, "Outra linha");
        compare(backend.saveCalls, 0);
    }
    function test_lrcLibSearchRequiresExplicitRecordingAndFormatBeforeSave() {
        const button = field("search-recordings");
        const recordings = field("recordings");
        const formats = field("recording-formats");
        const save = field("save");
        field("artist").text = "";
        compare(backend.recordingSearchCalls, 0);
        press(button);
        compare(backend.recordingSearchCalls, 1);
        compare(backend.submittedToken, "request-a");
        compare(backend.submittedArtist, "");
        backend.recordings = [
            {
                id: "51",
                title: "Same title",
                artist: "Other artist",
                album: "Other album",
                durationMs: 123000,
                instrumental: true,
                formats: []
            },
            {
                id: "52",
                title: "Same title",
                artist: "<b>Wanted Artist</b>",
                album: "Album",
                durationMs: 120000,
                instrumental: false,
                formats: [
                    {
                        label: "LRC"
                    },
                    {
                        label: "Texto"
                    }
                ]
            }
        ];
        backend.recordingResultToken = "result-a";
        prepareVersion(0);
        const hint = field("recording-hint");
        compare(recordings.indexOfKey(recordings.selectedKey), -1, "no recording is chosen");
        verify(hint.visible);
        compare(hint.text, "Escolha a gravação");
        verify(!save.enabled);
        verify(recordings.rows[1].title.includes("<b>Wanted Artist</b>"));
        recordings.chosen(1, recordings.rows[1].key);
        compare(recordings.selectedKey, "52");
        compare(formats.currentIndex, -1);
        verify(!formats.hasChoice, "no format is chosen");
        compare(hint.text, "Escolha o formato");
        verify(!save.enabled);
        formats.select(1);
        verify(!hint.visible);
        compare(field("preview").text, "<b>Text 52 / 1</b>");
        compare(field("preview").textFormat, TextEdit.PlainText);
        verify(save.enabled);
        shell.panel.saveVersion();
        compare(backend.recordingSaveCalls, 1);
        compare(backend.submittedRecordingResult, "result-a");
        compare(backend.submittedRecordingId, "52");
        compare(backend.submittedIndex, 1);
        compare(backend.saveCalls, 0);
        field("title").text = "Different query";
        verify(!save.enabled);
        press(field("close-recording-search"));
        compare(backend.recordingCancelCalls, 1);
    }
    function test_saveRequiresNameAndAnExplicitFormChoice() {
        const save = field("save");
        const kind = field("kind");
        verify(kind instanceof ComboBox);
        compare(kind.count, 3);
        compare(kind.currentIndex, -1);
        compare(kind.displayText, "Escolha o tipo");
        compare(kind.Accessible.name, "Tipo de versão");
        compare(kind.textAt(0), "Original");
        compare(kind.textAt(1), "Romanizada");
        verify(!save.enabled);
        field("version-name").text = "Original revisada";
        verify(!save.enabled, "The provider and script must not infer the role");
        kind.currentIndex = 0;
        verify(save.enabled);
        field("version-name").text = " \t ";
        verify(!save.enabled);
        compare(backend.saveCalls, 0);
    }
    function test_savingAnOriginalPreservesOptionalTagsAndCandidateIdentity() {
        chooseCandidate(0);
        prepareVersion(0);
        field("language").text = "ja";
        field("script").text = "Jpan";
        press(field("save"));
        compare(backend.saveCalls, 1);
        compare(backend.submittedIndex, 42);
        compare(backend.submittedName, "Versão revisada");
        compare(backend.submittedLanguage, "ja");
        compare(backend.submittedScript, "Jpan");
        compare(backend.submittedKind, "original");
        compare(backend.retryCalls, 0);
    }
    function test_savingRomanizedAllowsEmptyLanguageAndScriptWithoutInference() {
        chooseCandidate(1);
        prepareVersion(1);
        compare(field("language").text, "");
        compare(field("script").text, "");
        press(field("save"));
        compare(backend.saveCalls, 1);
        compare(backend.submittedIndex, 7);
        compare(backend.submittedKind, "romanized");
        compare(backend.submittedLanguage, "");
        compare(backend.submittedScript, "");
        compare(backend.retryCalls, 0);
    }
    function test_changedLookupMetadataRevokesSavingUntilAConfirmedNewSearch() {
        prepareVersion(0);
        verify(field("save").enabled);
        field("title").text = "Corrected title";
        verify(!field("save").enabled);
        field("artist").text = "Corrected artist";
        verify(!field("save").enabled);
        compare(backend.retryCalls, 0);
        press(field("search"));
        compare(backend.retryCalls, 1);
        verify(field("save").enabled);
        compare(backend.saveCalls, 0);
    }
    function test_refusedSearchDoesNotAuthorizeSavingCorrectedMetadata() {
        prepareVersion(0);
        backend.retryAccepted = false;
        field("title").text = "Unaccepted title";
        press(field("search"));
        compare(backend.retryCalls, 1);
        verify(!field("save").enabled);
        compare(backend.saveCalls, 0);
    }
    function recoveryAction(suffix) {
        const action = findChild(field("recovery"), "download-lyrics-recovery-" + suffix);
        verify(action !== null, "The recovery notice exposes " + suffix);
        return action;
    }
    function confirmationButton(suffix) {
        const button = findChild(field("discard-confirmation"), "download-lyrics-discard-confirmation-" + suffix);
        verify(button !== null, "The discard confirmation exposes " + suffix);
        return button;
    }
    function test_retrySaveIsSeparateFromLookup() {
        backend.canSave = false;
        backend.canRetry = false;
        backend.canRetrySave = true;
        backend.changed();
        const retrySave = recoveryAction("primary");
        verify(retrySave.visible && retrySave.enabled);
        compare(retrySave.text, "Tentar salvar novamente");
        press(retrySave);
        compare(backend.retrySaveCalls, 1);
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
    }
    // The second recovery action follows actionsCurrent, as the first one does.
    function test_recoverySecondaryActionFollowsTheCurrentPanel() {
        backend.canRetrySave = true;
        backend.pendingDiscardToken = "draft-a";
        backend.changed();
        const secondary = recoveryAction("secondary");
        verify(secondary.visible);
        verify(secondary.enabled, "enabled while the panel is current");
        shell.panel.enabled = false;
        tryCompare(secondary, "enabled", false);
    }
    function test_recoveryNoticeCarriesRetryAndDiscard() {
        const notice = field("recovery");
        const status = field("status");
        verify(!notice.visible);
        verify(status.visible);
        backend.canRetrySave = true;
        backend.pendingDiscardToken = "draft-a";
        backend.changed();
        verify(notice.visible);
        compare(notice.tone, AuroraNotice.Warning);
        compare(notice.text, backend.statusText);
        verify(!status.visible, "The notice carries the status");
        const primary = recoveryAction("primary");
        const secondary = recoveryAction("secondary");
        verify(primary.visible && primary.enabled);
        compare(primary.text, "Tentar salvar novamente");
        compare(primary.kind, AuroraButton.Primary);
        verify(secondary.visible);
        compare(secondary.text, "Descartar alterações…");
        compare(secondary.kind, AuroraButton.Tonal);
        // The notice holds the only primary action.
        compare(primaryButtons(), ["download-lyrics-recovery-primary"]);
        press(secondary);
        const confirmation = field("discard-confirmation");
        // While it enters, the confirmation cannot confirm yet, and its button says so.
        verify(confirmation.visible && !confirmation.opened, "the confirmation is still entering");
        verify(!confirmationButton("confirm").enabled, "the button waits for the confirmation to open");
        tryCompare(confirmation, "opened", true);
        verify(confirmation.destructive);
        compare(findChild(confirmation, "dialog-title").text, "Descartar alterações?");
        compare(findChild(confirmation, "confirm-consequence").text, "O áudio e as versões já salvas continuam. Você pode seguir revisando.");
        const confirm = confirmationButton("confirm");
        compare(confirm.text, "Descartar alterações");
        compare(confirm.kind, AuroraButton.DangerFilled);
        verify(confirm.enabled);
        press(confirmationButton("cancel"));
        tryCompare(confirmation, "visible", false);
        compare(backend.discardCalls, 0);
        compare(backend.retrySaveCalls, 0);
        // Without a retry, discarding is the primary action and nothing is secondary.
        backend.canRetrySave = false;
        backend.changed();
        verify(notice.visible);
        compare(primary.text, "Descartar alterações…");
        verify(!secondary.visible);
        // Without a draft to discard either, the notice leaves and the status comes back.
        backend.pendingDiscardToken = "";
        verify(!notice.visible);
        verify(status.visible);
    }
    function test_staleDiscardConfirmationIsRevoked() {
        backend.pendingDiscardToken = "draft-a";
        const primary = recoveryAction("primary");
        press(primary);
        const confirmation = field("discard-confirmation");
        tryCompare(confirmation, "opened", true);
        const confirm = confirmationButton("confirm");
        verify(confirm.enabled);
        backend.pendingDiscardToken = "draft-b";
        verify(!confirm.enabled, "A newer draft revokes the confirmation at once");
        confirm.Accessible.pressAction();
        confirmation.confirmed();
        compare(backend.discardCalls, 0);
        tryCompare(confirmation, "visible", false);
        compare(backend.discardCalls, 0);
        tryCompare(primary, "activeFocus", true);
        // The newer draft needs its own confirmation.
        press(primary);
        tryCompare(confirmation, "opened", true);
        press(confirmationButton("confirm"));
        tryCompare(confirmation, "visible", false);
        compare(backend.discardCalls, 1);
        compare(backend.submittedDiscardToken, "draft-b");
        compare(backend.dismissCalls, 0);
    }
    function test_discardDraftRequiresKeyboardConfirmationAndKeepsReviewOpen() {
        const discard = recoveryAction("primary");
        verify(!discard.visible && !discard.enabled);
        backend.pendingDiscardToken = "draft-a";
        verify(discard.visible && discard.enabled);
        compare(discard.Accessible.name, "Descartar alterações…");
        discard.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const confirmation = field("discard-confirmation");
        const cancel = confirmationButton("cancel");
        const confirm = confirmationButton("confirm");
        tryCompare(confirmation, "opened", true);
        tryCompare(cancel, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(confirmation, "visible", false);
        tryCompare(discard, "activeFocus", true);
        compare(backend.discardCalls, 0);
        keyClick(Qt.Key_Return);
        tryCompare(confirmation, "opened", true);
        tryCompare(cancel, "activeFocus", true);
        keyClick(Qt.Key_Tab);
        tryCompare(confirm, "activeFocus", true);
        keyClick(Qt.Key_Return);
        tryCompare(confirmation, "visible", false);
        tryCompare(field("title"), "activeFocus", true);
        verify(shell.panel.opened && backend.hasRequest);
        compare(backend.discardCalls, 1);
        compare(backend.submittedToken, "request-a");
        compare(backend.submittedDiscardToken, "draft-a");
        compare(backend.dismissCalls, 0);
        compare(backend.retrySaveCalls, 0);
    }
    function test_staleDraftConfirmationCannotDiscard(data) {
        backend.pendingDiscardToken = "draft-a";
        press(recoveryAction("primary"));
        const confirmation = field("discard-confirmation");
        const confirm = confirmationButton("confirm");
        tryCompare(confirmation, "opened", true);
        switch (data.change) {
        case "new draft":
            backend.pendingDiscardToken = "draft-b";
            break;
        case "new request":
            backend.requestToken = "request-b";
            break;
        case "new backend":
            {
                const replacement = createTemporaryObject(backendComponent, testCase);
                verify(replacement);
                replacement.pendingDiscardToken = "draft-a";
                currentBackend = replacement;
                break;
            }
        case "busy":
            backend.busy = true;
            break;
        case "disabled":
            shell.panel.enabled = false;
            break;
        case "closed":
            shell.panel.close();
            break;
        }
        confirm.Accessible.pressAction();
        tryCompare(confirmation, "visible", false);
        compare(backend.discardCalls, 0);
        compare(currentBackend.discardCalls, 0);
        compare(backend.dismissCalls, 0);
    }
    function test_staleDraftConfirmationCannotDiscard_data() {
        return ["new draft", "new request", "new backend", "busy", "disabled", "closed"].map(change => ({
                    tag: change,
                    change: change
                }));
    }
    function test_busyAndBackendCapabilitiesGateEveryMutatingAction() {
        prepareVersion(0);
        backend.busy = true;
        backend.canSave = false;
        backend.canRetry = false;
        backend.canDismiss = false;
        backend.canRetrySave = false;
        backend.changed();
        verify(!field("save").enabled);
        verify(!field("search").enabled);
        verify(!field("dismiss").enabled);
        verify(!field("recovery").visible);
        verify(field("close").enabled);
        // A save to retry shows the notice, but its action waits while the backend is busy.
        backend.canRetrySave = true;
        backend.changed();
        verify(field("recovery").visible);
        const retrySave = recoveryAction("primary");
        verify(!retrySave.enabled);
        retrySave.Accessible.pressAction();
        compare(backend.retrySaveCalls, 0);
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
        compare(backend.dismissCalls, 0);
    }
    function test_finishReviewRequiresDismissCapabilityAndExplicitAction() {
        const dismiss = field("dismiss");
        compare(dismiss.text, "Concluir revisão");
        compare(dismiss.Accessible.name, dismiss.text);
        backend.canDismiss = false;
        backend.changed();
        verify(!dismiss.enabled);
        compare(backend.dismissCalls, 0);
        backend.canDismiss = true;
        backend.changed();
        press(dismiss);
        compare(backend.dismissCalls, 1);
        compare(backend.retryCalls, 0);
    }
    function test_escapeClosesPreviewWithoutDismissingOrCancellingWork() {
        backend.busy = true;
        backend.canDismiss = false;
        backend.changed();
        field("title").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Escape);
        tryCompare(shell.panel, "visible", false);
        compare(backend.dismissCalls, 0);
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
        verify(backend.hasRequest);
    }
    function test_closeButtonOnlyClosesThePreview() {
        // The close button is the × of the dialog header.
        const close = field("close");
        compare(close.iconName, "close");
        compare(close.Accessible.name, "Fechar");
        verify(shell.panel.closeItem === close);
        press(close);
        tryCompare(shell.panel, "visible", false);
        compare(backend.dismissCalls, 0);
        compare(backend.retryCalls, 0);
        verify(backend.hasRequest);
    }
    function test_newRequestTokenClosesAndRevokesOldActions() {
        prepareVersion(0);
        const staleSave = field("save");
        backend.requestToken = "request-b";
        backend.changed();
        tryCompare(shell.panel, "visible", false);
        staleSave.Accessible.pressAction();
        compare(backend.saveCalls, 0);
        compare(backend.dismissCalls, 0);
    }
    function test_replacingBackendClosesAndRevokesOldActions() {
        prepareVersion(0);
        const staleSave = field("save");
        const replacement = createTemporaryObject(backendComponent, testCase);
        verify(replacement);
        currentBackend = replacement;
        tryCompare(shell.panel, "visible", false);
        staleSave.Accessible.pressAction();
        compare(backend.saveCalls, 0);
        compare(replacement.saveCalls, 0);
        compare(backend.dismissCalls, 0);
    }
    function test_losingTheRequestOrBackendClosesWithoutDismissing() {
        backend.hasRequest = false;
        backend.changed();
        tryCompare(shell.panel, "visible", false);
        compare(backend.dismissCalls, 0);
        currentBackend = null;
        shell.panel.open();
        tryCompare(shell.panel, "visible", false);
        compare(backend.retryCalls, 0);
    }
    function test_noCandidatesOrSaveCapabilityCannotSubmitAVersion() {
        prepareVersion(0);
        backend.candidates = [];
        backend.changed();
        compare(field("candidates").count, 0);
        compare(field("preview").text, "");
        verify(!field("save").enabled);
        backend.candidates = [
            {
                index: 0,
                label: "Other",
                text: "Another synthetic verse",
                synced: false
            }
        ];
        backend.canSave = false;
        backend.changed();
        verify(!field("save").enabled);
        compare(backend.saveCalls, 0);
    }
    function test_pastedLrcCanSaveWithoutLookupCandidates() {
        backend.candidates = [];
        backend.canSave = false;
        backend.canRetry = false;
        field("title").text = "An unsubmitted lookup edit";
        backend.busy = true;
        const paste = field("paste");
        const content = field("pasted-content");
        verify(!content.visible);
        paste.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryCompare(content, "activeFocus", true);
        verify(content.visible && !content.readOnly);
        verify(content.Accessible.name.length > 0);
        compare(content.textFormat, TextEdit.PlainText);
        const lrc = "[00:01.125]日本語 <b>literal</b>\n[00:05.000]次の行";
        content.text = lrc;
        field("version-name").text = "Japonês original";
        verify(!field("save").enabled, "Pasted text still requires an explicit form choice");
        field("kind").currentIndex = 0;
        field("language").text = "ja";
        field("script").text = "Jpan";
        press(field("save"));
        compare(backend.pasteCalls, 1);
        compare(backend.submittedToken, "request-a");
        compare(backend.submittedContent, lrc);
        compare(backend.submittedName, "Japonês original");
        compare(backend.submittedLanguage, "ja");
        compare(backend.submittedScript, "Jpan");
        compare(backend.submittedKind, "original");
        compare(backend.retryCalls, 0);
        compare(backend.saveCalls, 0);
    }
    function test_pastedDraftSurvivesRefusedSaveAndCannotRetarget() {
        backend.pasteAccepted = false;
        press(field("paste"));
        const content = field("pasted-content");
        const plain = "Dokujino tesuto\nTsugino gyō";
        content.text = plain;
        prepareVersion(1);
        const staleSave = field("save");
        press(staleSave);
        compare(backend.pasteCalls, 1);
        compare(content.text, plain);
        compare(field("version-name").text, "Versão revisada");
        compare(backend.submittedKind, "romanized");
        backend.requestToken = "request-b";
        tryCompare(shell.panel, "visible", false);
        staleSave.Accessible.pressAction();
        compare(backend.pasteCalls, 1);
        shell.panel.open();
        tryCompare(shell.panel, "opened", true);
        press(field("paste"));
        compare(content.text, "");
        verify(!field("save").enabled);
    }
    function test_downloadedLyricsHeaderAndActions() {
        const dialog = shell.panel;
        compare(dialog.width, 640);
        compare(findChild(dialog, "dialog-eyebrow").text, "Letra");
        compare(findChild(dialog, "dialog-title").text, "Letra da faixa baixada");
        const subtitle = findChild(dialog, "dialog-subtitle");
        verify(subtitle.visible);
        compare(subtitle.text, "Original 日本語 · Synthetic artist");
        // Title and artist side by side, as Aurora fields.
        const title = field("title");
        const artist = field("artist");
        compare(title.Accessible.name, "Título");
        compare(artist.Accessible.name, "Artista");
        for (const input of [title, artist, field("version-name"), field("language"), field("script")])
            verify(findChild(input, "field-background"), input.objectName + " is an Aurora field");
        verify(waitForPolish(shell));
        verify(scenePoint(artist, 0, 0).x > scenePoint(title, title.width, 0).x);
        compare(scenePoint(artist, 0, 0).y, scenePoint(title, 0, 0).y);
        // A body under 480 px: one column, the same rule as the other lyrics dialogs.
        dialog.preferredWidth = 480;
        verify(waitForPolish(shell));
        tryVerify(() => scenePoint(artist, 0, 0).y > scenePoint(title, 0, title.height).y);
        compare(scenePoint(artist, 0, 0).x, scenePoint(title, 0, 0).x);
        dialog.preferredWidth = 640;
        verify(waitForPolish(shell));
        tryVerify(() => scenePoint(artist, 0, 0).x > scenePoint(title, title.width, 0).x);
        // The actions: the search with its icon; pasting and the Letras page are tonal.
        const search = field("search");
        compare(search.text, "Buscar letra");
        compare(search.iconName, "search");
        const paste = field("paste");
        verify(paste.visible);
        compare(paste.text, "Colar letra");
        compare(paste.kind, AuroraButton.Tonal);
        backend.hasLyricsPage = true;
        const page = field("open-letras-page");
        verify(page.visible);
        compare(page.text, "Abrir no Letras.mus.br");
        compare(page.kind, AuroraButton.Tonal);
        compare(page.iconName, "external");
        // What the search sends, beside a lock.
        const notice = field("notice");
        verify(notice.visible);
        const lock = findChild(notice, "download-lyrics-notice-icon");
        verify(lock && lock.visible);
        compare(lock.iconName, "lock");
        compare(lock.size, 14);
        verify(Qt.colorEqual(lock.color, dialog.contract.textSecondaryColor));
        compare(notice.text, "A busca no LRCLIB envia o título e, se houver, o artista.");
        compare(notice.Accessible.name, notice.text);
        // Other results and the way back are quiet.
        const others = field("search-recordings");
        compare(others.text, "Ver outros resultados");
        compare(others.kind, AuroraButton.Quiet);
        const back = field("close-recording-search");
        verify(!back.visible);
        press(others);
        verify(back.visible);
        compare(back.text, "Voltar ao resultado encontrado");
        compare(back.kind, AuroraButton.Quiet);
        backend.recordingSearchBusy = true;
        compare(back.text, "Cancelar busca");
        // The footer: finishing the review is tonal.
        compare(field("dismiss").kind, AuroraButton.Tonal);
        compare(field("version-name").Accessible.name, "Nome da versão");
    }
    function test_downloadedLyricsHasOnePrimaryAction() {
        const search = field("search");
        const save = field("save");
        // Nothing to save yet: the search is the primary action.
        verify(!save.enabled);
        compare(primaryButtons(), ["download-lyrics-search"]);
        compare(save.kind, AuroraButton.Tonal);
        compare(save.text, "Salvar como nova versão");
        chooseCandidate(1);
        prepareVersion(0);
        verify(save.enabled);
        compare(primaryButtons(), ["download-lyrics-save"]);
        compare(search.kind, AuroraButton.Tonal);
        // The recovery notice takes the primary action, even if the backend still says a version can be saved.
        backend.canRetrySave = true;
        backend.changed();
        tryVerify(() => findChild(shell.panel, "download-lyrics-recovery").visible);
        verify(save.enabled);
        compare(save.kind, AuroraButton.Tonal);
        compare(primaryButtons(), ["download-lyrics-recovery-primary"]);
        backend.canRetrySave = false;
        backend.changed();
        tryCompare(save, "kind", AuroraButton.Primary);
        // Without a name there is nothing to save again.
        field("version-name").text = "";
        compare(primaryButtons(), ["download-lyrics-search"]);
        compare(save.kind, AuroraButton.Tonal);
        // From the other results, once a recording and its format are chosen.
        field("version-name").text = "Versão revisada";
        const list = showRecordings([
            {
                id: "52",
                title: "Same title",
                artist: "Wanted artist",
                album: "",
                durationMs: 120000,
                instrumental: false,
                formats: [
                    {
                        label: "LRC",
                        synchronized: true
                    }
                ]
            }
        ]);
        compare(primaryButtons(), ["download-lyrics-search"]);
        list.chosen(0, list.rows[0].key);
        field("recording-formats").select(0);
        verify(save.enabled);
        compare(primaryButtons(), ["download-lyrics-save"]);
        press(field("close-recording-search"));
        // Pasting hides the search: an empty draft has nothing to save, so nothing is primary.
        shell.panel.togglePaste();
        verify(!search.visible);
        verify(!save.enabled);
        compare(primaryButtons(), []);
        compare(save.kind, AuroraButton.Tonal);
        // Once the pasted draft can be saved, saving is the only primary action.
        field("pasted-content").text = "Synthetic verse";
        prepareVersion(0);
        verify(save.enabled);
        compare(primaryButtons(), ["download-lyrics-save"]);
    }
    function test_recordingsAndFormatsAreChoices() {
        const list = showRecordings([
            {
                id: "51",
                title: "Same title",
                artist: "Other artist",
                album: "Other album",
                durationMs: 123000,
                instrumental: true,
                formats: []
            },
            {
                id: "52",
                title: "Same title",
                artist: "Wanted artist",
                album: "",
                durationMs: 120000,
                instrumental: false,
                formats: [
                    {
                        label: "LRC",
                        synchronized: true
                    },
                    {
                        label: "Texto",
                        synchronized: false
                    }
                ]
            }
        ]);
        verify(!field("candidates").visible);
        compare(list.Accessible.name, "Gravações do LRCLIB");
        verify(list.compact);
        compare(list.rows.map(row => row.title), ["Same title · Other artist · Other album", "Same title · Wanted artist"]);
        compare(list.rows.map(row => row.trailingText), ["2:03", "2:00"]);
        compare(list.rows[0].chips.map(chip => chip.text), ["Instrumental"]);
        compare(list.rows[1].chips.map(chip => chip.text), ["Sincronizada"]);
        compare(list.rows[0].chips[0].tone, AuroraChip.Neutral);
        compare(list.rows[1].chips[0].tone, AuroraChip.Neutral);
        const second = list.rowAt(1);
        verify(second);
        compare(findChild(second, "choice-row-trailing").text, "2:00");
        compare(second.Accessible.description, "Sincronizada");
        // Nothing is chosen: no format and no preview until both are.
        compare(list.indexOfKey(list.selectedKey), -1);
        const formats = field("recording-formats");
        const preview = field("preview");
        const hint = field("recording-hint");
        verify(!formats.visible);
        verify(!preview.visible);
        compare(hint.text, "Escolha a gravação");
        clickRow(list, 1);
        compare(list.selectedKey, "52");
        verify(list.rowAt(1).Accessible.selected);
        tryVerify(() => formats.visible);
        compare(formats.Accessible.name, "Formato da letra");
        compare(formats.options, ["LRC", "Texto"]);
        compare(formats.currentIndex, -1);
        verify(!formats.hasChoice);
        compare(hint.text, "Escolha o formato");
        verify(!preview.visible);
        clickWhenPlaced(formatOption(1));
        compare(formats.currentIndex, 1);
        tryVerify(() => preview.visible);
        compare(preview.text, "<b>Text 52 / 1</b>");
        compare(preview.textFormat, TextEdit.PlainText);
        verify(!hint.visible);
        // Another recording starts without a format again.
        clickRow(list, 0);
        compare(list.selectedKey, "51");
        verify(!formats.visible);
        verify(!preview.visible);
        clickRow(list, 1);
        tryVerify(() => formats.visible);
        compare(formats.currentIndex, -1);
        verify(!preview.visible);
    }
    // Plano 12, pergunta 7: a recording with a single format chooses it alone, as the LRCLIB search does.
    function test_aRecordingWithOneFormatChoosesItAlone() {
        const list = showRecordings([
            {
                id: "52",
                title: "Same title",
                artist: "Wanted artist",
                album: "",
                durationMs: 120000,
                instrumental: false,
                formats: [
                    {
                        label: "LRC",
                        synchronized: true
                    },
                    {
                        label: "Texto",
                        synchronized: false
                    }
                ]
            },
            {
                id: "53",
                title: "Only one",
                artist: "Wanted artist",
                album: "",
                durationMs: 120000,
                instrumental: false,
                formats: [
                    {
                        label: "Texto",
                        synchronized: false
                    }
                ]
            }
        ]);
        const formats = field("recording-formats");
        const preview = field("preview");
        const hint = field("recording-hint");
        clickRow(list, 1);
        compare(list.selectedKey, "53");
        tryVerify(() => preview.visible);
        compare(preview.text, "<b>Text 53 / 0</b>");
        verify(!formats.visible, "one format leaves nothing to choose");
        verify(!hint.visible);
        // Two formats still wait for the person's choice.
        clickRow(list, 0);
        tryVerify(() => formats.visible);
        compare(formats.currentIndex, -1);
        verify(!preview.visible);
        clickRow(list, 1);
        tryVerify(() => preview.visible);
        prepareVersion(0);
        verify(field("save").enabled);
        shell.panel.saveVersion();
        compare(backend.recordingSaveCalls, 1);
        compare(backend.submittedRecordingId, "53");
        compare(backend.submittedIndex, 0);
    }
    function verifyFitsTheWindow() {
        const panel = shell.panel;
        verify(waitForPolish(shell));
        const position = panel.contentItem.mapToItem(shell.contentItem, 0, 0);
        verify(position.x >= 0 && position.y >= 0);
        verify(panel.width <= shell.width);
        verify(panel.height <= shell.height);
        verify(position.x + panel.contentItem.width <= shell.width + 0.5);
        verify(position.y + panel.contentItem.height <= shell.height + 0.5);
        const scroll = field("scroll");
        verify(scroll.clip);
        verify(scroll.contentHeight > scroll.availableHeight, "All form controls remain reachable by scrolling");
    }
    // The item (or the frame it shows) lies inside the window and, in the body, inside the visible part of the scroll.
    function verifyInView(item) {
        verify(waitForPolish(shell));
        const shown = item.revealItem ? item.revealItem : item;
        const top = scenePoint(shown, 0, 0);
        const label = item.objectName + " is in view";
        verify(top.x >= -0.5 && top.y >= -0.5, label);
        verify(top.x + shown.width <= shell.width + 0.5 && top.y + shown.height <= shell.height + 0.5, label);
        const scroll = field("scroll");
        if (shell.panel.contains(scroll, item)) {
            const view = scenePoint(scroll, 0, 0);
            verify(top.y >= view.y - 0.5 && top.y + shown.height <= view.y + scroll.height + 0.5, label);
        }
    }
    function test_dialogFitsTheMinimumWindowAndItsFormCanScroll() {
        verifyFitsTheWindow();
        compare(field("save").text, "Salvar como nova versão");
        // Pasting with the Letras batch still fits, and every part of it scrolls into view.
        backend.hasLyricsPage = true;
        shell.panel.togglePaste();
        shell.panel.pasteFromLetras = true;
        // Two long names wrap the batch label over several lines, all of them in view.
        const longName = "Versão japonesa original revisada com os versos do encarte da edição especial";
        for (const suffix of ["first", "second"]) {
            field("pasted-content").text = "Original " + suffix;
            prepareVersion(0);
            field("version-name").text = longName + " " + suffix;
            press(field("stage-version"));
        }
        const staged = field("staged");
        compare(staged.text, "Prontas para salvar: " + longName + " first, " + longName + " second");
        verifyFitsTheWindow();
        verify(staged.lineCount > 1, "The names wrap");
        verify(!staged.truncated, "The names are not cut");
        for (const suffix of ["pasted-content", "pasted-letras-source", "version-name", "kind", "staged", "stage-version", "undo-staged-version"]) {
            const item = field(suffix);
            verify(item.visible, suffix + " is shown");
            shell.panel.reveal(item);
            verifyInView(item);
        }
        compare(field("save").text, "Salvar versões");
    }
    // Tabs once per expected stop from the ×, checking each stop and that it is in view.
    function verifyTabOrder(expected) {
        shell.panel.closeItem.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => shell.panel.closeItem.activeFocus);
        const stops = [];
        for (let index = 0; index < expected.length; ++index) {
            keyClick(Qt.Key_Tab);
            // A list holds the focus on its cursor row, which shows the ring: the stop is the control that owns it.
            const focused = shell.activeFocusItem;
            let item = focused;
            while (item && !item.objectName.startsWith("download-lyrics-"))
                item = item.parent;
            verify(item, "The focus stays on a control of the dialog");
            stops.push(item.objectName);
            verifyInView(focused);
        }
        compare(stops, expected);
    }
    function test_tabFollowsTheVisualOrder() {
        // Search mode, with the recovery notice, the Letras page and a version ready to save.
        backend.hasLyricsPage = true;
        backend.canRetrySave = true;
        backend.pendingDiscardToken = "draft-a";
        backend.changed();
        prepareVersion(0);
        verify(field("save").enabled);
        verifyTabOrder(["download-lyrics-recovery-primary", "download-lyrics-recovery-secondary", "download-lyrics-title", "download-lyrics-artist", "download-lyrics-search", "download-lyrics-paste", "download-lyrics-open-letras-page", "download-lyrics-search-recordings", "download-lyrics-candidates", "download-lyrics-preview", "download-lyrics-version-name", "download-lyrics-language", "download-lyrics-script", "download-lyrics-kind", "download-lyrics-dismiss", "download-lyrics-save", "download-lyrics-close"]);
    }
    function test_tabFollowsTheVisualOrderWhilePastingABatch() {
        backend.hasLyricsPage = true;
        shell.panel.togglePaste();
        tryVerify(() => field("pasted-content").activeFocus);
        shell.panel.pasteFromLetras = true;
        // Before the batch, the source can still change.
        field("pasted-content").text = "Original";
        prepareVersion(0);
        verifyTabOrder(["download-lyrics-paste", "download-lyrics-open-letras-page", "download-lyrics-pasted-content", "download-lyrics-pasted-letras-source", "download-lyrics-version-name", "download-lyrics-language", "download-lyrics-script", "download-lyrics-kind", "download-lyrics-stage-version", "download-lyrics-dismiss", "download-lyrics-save", "download-lyrics-close"]);
        // With a batch, going back, the source and finishing wait; a ready draft can join the batch.
        press(field("stage-version"));
        field("pasted-content").text = "Romaji";
        prepareVersion(1);
        verifyTabOrder(["download-lyrics-open-letras-page", "download-lyrics-pasted-content", "download-lyrics-version-name", "download-lyrics-language", "download-lyrics-script", "download-lyrics-kind", "download-lyrics-stage-version", "download-lyrics-save", "download-lyrics-close"]);
        // An empty draft can take the last one back instead.
        field("pasted-content").text = "";
        field("version-name").text = "";
        field("kind").currentIndex = -1;
        verifyTabOrder(["download-lyrics-open-letras-page", "download-lyrics-pasted-content", "download-lyrics-version-name", "download-lyrics-language", "download-lyrics-script", "download-lyrics-kind", "download-lyrics-undo-staged-version", "download-lyrics-save", "download-lyrics-close"]);
    }
}
