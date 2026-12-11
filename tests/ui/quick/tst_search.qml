import QtQuick
import QtTest
import MusicPlayer.M0

// ADR-0019: the online search page (metadata only, download by video ID).
TestCase {
    id: testCase
    name: "SearchPage"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    readonly property ShellUiContract contract: testProductUiContract // qmllint disable unqualified
    property var shell

    SearchText {
        id: searchText
    }
    QtObject {
        id: finder
        property bool available: true
        property bool busy: false
        property bool requesting: false
        property bool searched: false
        property string query: ""
        property string statusText: ""
        property var results: []
        property var searches: []
        property var downloads: []
        property var forms: []
        property bool refuses: false
        property var previews: []
        property bool linksMode: false
        property var linkIssues: []
        property bool canDownloadAll: false
        property var pastedTexts: []
        property int downloadAllCalls: 0
        property int cancels: 0
        function search(text) {
            searches = searches.concat([text]);
            busy = true;
            statusText = "Buscando “" + text + "” no YouTube…";
            return true;
        }
        function cancel() {
            cancels += 1;
        }
        function downloadSuggestion(id) {
            const row = results.find(entry => entry.videoId === id);
            return {
                music: row.title,
                artist: row.channel
            };
        }
        function download(id, music, artist, fileName, playlistId) {
            if (refuses) {
                statusText = "Os downloads estão ocupados agora.";
                return false;
            }
            downloads = downloads.concat([id]);
            forms = forms.concat([
                {
                    music: music,
                    artist: artist,
                    fileName: fileName,
                    playlistId: playlistId
                }
            ]);
            return true;
        }
        function openPreview(id) {
            previews = previews.concat([id]);
            return true;
        }
        function lookupLinks(text) {
            pastedTexts = pastedTexts.concat([text]);
            busy = true;
            linksMode = true;
            return true;
        }
        function downloadAll() {
            downloadAllCalls += 1;
            canDownloadAll = false;
            return true;
        }
    }
    QtObject {
        id: lists
        property bool ready: true
        property bool busy: false
        property bool interactionAllowed: true
        property bool hasPendingChange: false
        property bool canRetrySave: false
        property bool canAddFiles: true
        property bool canReplaceFile: true
        property string statusText: ""
        property string selectedPlaylistId: ""
        property var playlists: []
        property var entries: []
        function selectPlaylist(id) {
            return true;
        }
        function retryLoad() {
            return true;
        }
    }
    Component {
        id: shellComponent
        Main {
            uiContract: testCase.contract
            presenter: testCase.presenter
            onlineSearch: finder
            playlists: lists
        }
    }
    function init() {
        driver.resetLocalScenario();
        finder.available = true;
        finder.busy = false;
        finder.requesting = false;
        finder.statusText = "";
        finder.results = [];
        finder.searches = [];
        finder.downloads = [];
        finder.forms = [];
        finder.refuses = false;
        lists.ready = true;
        lists.playlists = [
            {
                id: "7",
                name: "Favoritas 日本 <b>",
                count: 0
            },
            {
                id: "9",
                name: "Viagem",
                count: 3
            }
        ];
        finder.previews = [];
        finder.linksMode = false;
        finder.linkIssues = [];
        finder.canDownloadAll = false;
        finder.pastedTexts = [];
        finder.downloadAllCalls = 0;
        finder.cancels = 0;
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryCompare(shell, "active", true);
    }
    function cleanup() {
        if (shell)
            shell.destroy();
        shell = null;
        driver.resetLocalScenario();
    }
    function openSearch() {
        const button = findChild(shell, "search");
        verify(button.visible);
        mouseClick(button);
        const panel = findChild(shell, "search-panel");
        tryCompare(panel, "opened", true);
        compare(shell.currentPage, "search");
        verify(button.checked);
        return panel;
    }
    // Chooses Colar links and returns the links field, which has the focus afterwards.
    function chooseLinks(panel) {
        mouseClick(findChild(panel, "search-mode-1"));
        const field = findChild(panel, "search-links-field");
        tryVerify(() => field.visible && field.activeFocus);
        return field;
    }
    function linkResults(count) {
        const rows = [];
        for (let index = 0; index < count; ++index)
            rows.push({
                videoId: "aB0-_Cd1EF" + index,
                title: "Faixa " + index,
                channel: "Canal",
                durationText: "3:0" + index,
                requested: false,
                hasLyricsPage: false
            });
        return rows;
    }

    function test_theSearchOpensAsAPageWithTheFieldFocused() {
        const panel = openSearch();
        compare(panel.modal, false);
        tryVerify(() => findChild(panel, "search-field").activeFocus);
        verify(!findChild(panel, "search-results").visible);
        const submit = findChild(panel, "search-submit");
        verify(!submit.enabled);
        compare(submit.kind, AuroraButton.Primary);
        compare(submit.iconName, "search");
        compare(submit.text, "Buscar");
        const mode = findChild(panel, "search-mode");
        compare(mode.label, "Modo de busca");
        compare(mode.options, ["Buscar", "Colar links"]);
        compare(mode.currentIndex, 0);
        compare(findChild(panel, "search-mode-0").Accessible.name, "Buscar");
        compare(findChild(panel, "search-mode-1").Accessible.name, "Colar links");
        const field = findChild(panel, "search-field");
        compare(field.height, 44);
        compare(field.maximumLength, 400);
        // Nothing but the bar sits under the header: the page does not spread out while it has no results.
        const header = findChild(panel, "page-header");
        verify(waitForPolish(shell));
        const gap = field.mapToItem(null, 0, 0).y - (header.mapToItem(null, 0, 0).y + header.height);
        verify(gap >= 0 && gap <= contract.spacingUnit * 2, "the bar starts " + gap + " px under the header");
    }
    function test_enterRunsTheSearchAndABusySearchCanBeCancelled() {
        const panel = openSearch();
        const field = findChild(panel, "search-field");
        tryVerify(() => field.activeFocus);
        keyClick(Qt.Key_L);
        keyClick(Qt.Key_I);
        keyClick(Qt.Key_A);
        keyClick(Qt.Key_Return);
        compare(finder.searches, ["lia"]);
        tryVerify(() => findChild(panel, "search-cancel").visible);
        verify(!findChild(panel, "search-submit").visible);
        verify(findChild(panel, "search-status").text.indexOf("lia") >= 0);
        compare(findChild(panel, "search-cancel").text, "Cancelar busca");
        mouseClick(findChild(panel, "search-cancel"));
        compare(finder.cancels, 1);
    }
    function test_busySearchKeepsTheKeyboardOnCancel() {
        const panel = openSearch();
        const field = findChild(panel, "search-field");
        tryVerify(() => field.activeFocus);
        field.text = "lia";
        keyClick(Qt.Key_Return);
        compare(finder.searches, ["lia"]);
        const cancel = findChild(panel, "search-cancel");
        tryVerify(() => cancel.visible && cancel.activeFocus);
        // The search ends: the keyboard goes back to the field.
        finder.busy = false;
        tryVerify(() => field.activeFocus);
        // The same from the submit button.
        keyClick(Qt.Key_Tab);
        verify(findChild(panel, "search-submit").activeFocus);
        keyClick(Qt.Key_Return);
        compare(finder.searches, ["lia", "lia"]);
        tryVerify(() => cancel.visible && cancel.activeFocus);
        finder.busy = false;
        tryVerify(() => field.activeFocus);

        // And in the links mode.
        const links = chooseLinks(panel);
        links.text = "https://youtu.be/aB0-_Cd1EF2";
        const submit = findChild(panel, "search-links-submit");
        submit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(finder.pastedTexts.length, 1);
        const linksCancel = findChild(panel, "search-links-cancel");
        tryVerify(() => linksCancel.visible && linksCancel.activeFocus);
        finder.busy = false;
        tryVerify(() => links.activeFocus);

        // A person who moved elsewhere while it ran keeps the focus where they put it.
        links.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(submit.activeFocus);
        keyClick(Qt.Key_Return);
        tryVerify(() => linksCancel.visible && linksCancel.activeFocus);
        findChild(panel, "search-mode-1").forceActiveFocus(Qt.TabFocusReason);
        finder.busy = false;
        verify(findChild(panel, "search-mode-1").activeFocus);
    }
    function test_switchingModeWhileBusyKeepsTheKeyboardOnAnEnabledControl() {
        const panel = openSearch();
        const field = findChild(panel, "search-field");
        tryVerify(() => field.activeFocus);
        field.text = "lia";
        keyClick(Qt.Key_Return);
        const cancel = findChild(panel, "search-cancel");
        tryVerify(() => cancel.visible && cancel.activeFocus);
        // The field of the other mode is disabled while a search runs: the cancel button takes the keyboard.
        findChild(panel, "search-mode-0").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right);
        const linksCancel = findChild(panel, "search-links-cancel");
        tryVerify(() => linksCancel.visible && linksCancel.activeFocus);
        findChild(panel, "search-mode-1").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Left);
        tryVerify(() => cancel.visible && cancel.activeFocus);
        // Once the search ends the next choice goes to the field again.
        finder.busy = false;
        findChild(panel, "search-mode-0").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right);
        tryVerify(() => findChild(panel, "search-links-field").activeFocus);
    }
    // A published list that tests can wait on: the list shows and its rows have their real size.
    function publish(panel, rows) {
        finder.results = rows;
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === rows.length && list.width > 0 && list.height > 0);
        return list;
    }
    function rowOf(list, id) {
        tryVerify(() => findChild(list, "search-row-" + id) !== null);
        return findChild(list, "search-row-" + id);
    }
    function test_eachResultOffersOneDownload() {
        const panel = openSearch();
        const list = publish(panel, [
            {
                videoId: "aB0-_Cd1EF2",
                title: "Canção do Mar",
                channel: "Lia Campos",
                durationText: "3:37",
                requested: false
            },
            {
                videoId: "Zz9_-Yy8Xx7",
                title: "Já pedida",
                channel: "",
                durationText: "",
                requested: true
            }
        ]);
        const first = rowOf(list, "aB0-_Cd1EF2");
        compare(first.Accessible.name, "Canção do Mar, Lia Campos, 3:37");
        compare(findChild(first, "search-result-number").text, "1");
        compare(findChild(first, "search-result-title").font.weight, Font.DemiBold);
        compare(findChild(first, "search-result-title").text, "Canção do Mar");
        compare(findChild(first, "search-result-subtitle").text, "Lia Campos · 3:37");
        const download = findChild(first, "search-download");
        verify(download.visible);
        compare(download.kind, AuroraButton.Tonal);
        compare(download.text, "Baixar");
        compare(download.iconName, "activity");
        compare(download.Accessible.name, "Baixar o áudio de Canção do Mar");
        verify(!findChild(first, "search-requested").visible);
        mouseClick(download);
        confirmForm();
        compare(finder.downloads, ["aB0-_Cd1EF2"]);

        const asked = rowOf(list, "Zz9_-Yy8Xx7");
        compare(findChild(asked, "search-result-number").text, "2");
        verify(!findChild(asked, "search-download").visible);
        const requested = findChild(asked, "search-requested");
        verify(requested && requested.visible);
        const mark = findChild(requested, "feedback-text");
        compare(mark.text, "Pedido");
        verify(Qt.colorEqual(mark.color, contract.successColor));
        compare(requested.Accessible.name, "Já pedida já está na Atividade");
        compare(findChild(asked, "search-result-subtitle").text, "Canal desconhecido");
        verify(findChild(asked, "search-result-subtitle").text.indexOf(" · ") < 0);
    }
    function test_lyricsBadgeShowsOnlyWithALetrasPage() {
        const panel = openSearch();
        const rows = linkResults(3);
        rows[0].hasLyricsPage = true;
        rows[1].hasLyricsPage = false;
        delete rows[2].hasLyricsPage;
        const list = publish(panel, rows);
        const withLyrics = rowOf(list, "aB0-_Cd1EF0");
        const badge = findChild(withLyrics, "search-result-lyrics");
        verify(badge && badge.visible);
        compare(findChild(badge, "chip-label").text, "Com letra");
        compare(badge.Accessible.name, "Letra encontrada no Letras");
        compare(badge.iconName, "lyrics");
        verify(withLyrics.Accessible.description.indexOf("Letra encontrada no Letras") >= 0);
        for (const id of ["aB0-_Cd1EF1", "aB0-_Cd1EF2"]) {
            const plain = rowOf(list, id);
            verify(!findChild(plain, "search-result-lyrics").visible, id);
            compare(plain.Accessible.description, "");
        }
    }
    function test_resultsAreOneTabStopWithArrows() {
        const panel = openSearch();
        const field = findChild(panel, "search-field");
        tryVerify(() => field.activeFocus);
        field.text = "lia";
        const list = publish(panel, linkResults(4));
        const submit = findChild(panel, "search-submit");
        verify(waitForPolish(shell));
        submit.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        compare(focusName(), "search-results");
        verify(list.activeFocus);
        compare(list.currentIndex, 0);
        const first = rowOf(list, "aB0-_Cd1EF0");
        verify(first.cursorFocused);
        verify(findChild(first, "focus-ring").visible);
        compare(findChild(first, "focus-ring").border.width, contract.focusRingWidth);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 1);
        verify(!rowOf(list, "aB0-_Cd1EF0").cursorFocused);
        verify(rowOf(list, "aB0-_Cd1EF1").cursorFocused);
        keyClick(Qt.Key_End);
        compare(list.currentIndex, 3);
        keyClick(Qt.Key_Home);
        compare(list.currentIndex, 0);
        for (let index = 0; index < 4; ++index) {
            const row = rowOf(list, "aB0-_Cd1EF" + index);
            verify(!findChild(row, "search-download").activeFocusOnTab);
            verify(!findChild(row, "search-preview").activeFocusOnTab);
        }
        // Enter changes nothing: nothing is downloaded by accident.
        keyClick(Qt.Key_Return);
        compare(finder.downloads, []);
        keyClick(Qt.Key_Tab);
        verify(!list.activeFocus);
        for (let up = shell.activeFocusItem; up !== null; up = up.parent)
            verify(up !== panel, "the next Tab leaves the page");
    }
    function test_requestingKeepsTheListWhereItWas() {
        const panel = openSearch();
        const list = publish(panel, linkResults(30));
        list.currentIndex = 20;
        list.positionViewAtIndex(20, ListView.Contain);
        const row = rowOf(list, "aB0-_Cd1EF20");
        const top = list.contentY;
        verify(top > 0);
        verify(!findChild(row, "search-requested").visible);
        const again = linkResults(30);
        again[20].requested = true;
        finder.results = again;
        tryVerify(() => findChild(row, "search-requested").visible);
        compare(list.currentIndex, 20);
        compare(list.contentY, top);
        compare(findChild(list, "search-row-aB0-_Cd1EF20"), row);
        compare(findChild(findChild(row, "search-requested"), "feedback-text").text, "Pedido");
        verify(!findChild(row, "search-download").visible);
    }
    function test_aNewSearchStartsAtTheTop() {
        const panel = openSearch();
        const list = publish(panel, linkResults(30));
        list.currentIndex = 20;
        list.positionViewAtIndex(20, ListView.Contain);
        verify(list.contentY > 0);
        const other = [];
        for (let index = 0; index < 30; ++index)
            other.push({
                videoId: "Qw3-_Er4Ty" + index,
                title: "Outra " + index,
                channel: "Canal",
                durationText: "2:0" + (index % 10),
                requested: false,
                hasLyricsPage: false
            });
        finder.results = other;
        tryVerify(() => findChild(list, "search-row-Qw3-_Er4Ty0") !== null);
        compare(list.currentIndex, 0);
        compare(list.contentY, 0);
    }
    // A guard: it already holds before the redesign.
    function test_whileARequestIsSentEveryDownloadWaits() {
        const panel = openSearch();
        const list = publish(panel, linkResults(3));
        finder.requesting = true;
        for (let index = 0; index < 3; ++index) {
            const row = rowOf(list, "aB0-_Cd1EF" + index);
            tryVerify(() => !findChild(row, "search-download").enabled);
            verify(findChild(row, "search-preview").enabled);
        }
        finder.requesting = false;
        tryVerify(() => findChild(rowOf(list, "aB0-_Cd1EF0"), "search-download").enabled);
    }
    // The accessible name of the row is a guard (already literal); the subtitle and the buttons are new.
    function test_titlesWithPlaceholdersStayLiteral() {
        const panel = openSearch();
        const list = publish(panel, [
            {
                videoId: "aB0-_Cd1EF2",
                title: "Faixa %2 日本",
                channel: "%1 Canal",
                durationText: "3:37",
                requested: false,
                hasLyricsPage: false
            }
        ]);
        const row = rowOf(list, "aB0-_Cd1EF2");
        compare(row.Accessible.name, "Faixa %2 日本, %1 Canal, 3:37");
        compare(findChild(row, "search-result-subtitle").text, "%1 Canal · 3:37");
        compare(findChild(row, "search-download").Accessible.name, "Baixar o áudio de Faixa %2 日本");
        compare(findChild(row, "search-preview").Accessible.name, "Abrir Faixa %2 日本 no YouTube");
    }
    function test_resultsFitTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        const panel = openSearch();
        const longTitle = "Título muito longo ".repeat(11).slice(0, 200);
        const list = publish(panel, [
            {
                videoId: "aB0-_Cd1EF2",
                title: longTitle,
                channel: "Lia Campos",
                durationText: "3:37",
                requested: false,
                hasLyricsPage: true
            }
        ]);
        verify(waitForPolish(shell));
        const row = rowOf(list, "aB0-_Cd1EF2");
        compare(longTitle.length, 200);
        const title = findChild(row, "search-result-title");
        tryVerify(() => title.truncated);
        compare(row.Accessible.name, longTitle + ", Lia Campos, 3:37");
        function span(item) {
            const left = item.mapToItem(row, 0, 0).x;
            return [left, left + item.width];
        }
        const subtitle = span(findChild(row, "search-result-subtitle"));
        const badge = span(findChild(row, "search-result-lyrics"));
        const preview = span(findChild(row, "search-preview"));
        const download = span(findChild(row, "search-download"));
        verify(subtitle[0] >= 0);
        verify(subtitle[1] <= badge[0] + 1, "the subtitle ends before the badge");
        verify(badge[1] <= preview[0] + 1, "the badge ends before the preview button: " + badge[1] + " > " + preview[0]);
        verify(preview[1] <= download[0] + 1, "the buttons do not overlap");
        verify(download[1] <= row.width + 1, "the download button stays inside the row");
        verify(span(title)[1] <= preview[0] + 1, "the title ends before the buttons");
    }
    function test_severalLinksCanBePastedAtOnce() {
        const panel = openSearch();
        const choice = findChild(panel, "search-mode-1");
        verify(choice && choice.visible);
        compare(choice.Accessible.name, "Colar links");
        const field = findChild(panel, "search-links-field");
        verify(!field.visible, "The links box opens on demand");
        mouseClick(choice);
        tryVerify(() => field.visible);
        verify(field.activeFocus);
        verify(!findChild(panel, "search-field").visible);
        verify(!findChild(panel, "search-submit").visible);
        compare(field.placeholderText, "Cole um link do YouTube por linha. Para levar a letra junto, cole o link do Letras na mesma linha ou na de baixo.");
        const submit = findChild(panel, "search-links-submit");
        verify(!submit.enabled, "Nothing pasted yet");
        compare(submit.kind, AuroraButton.Tonal);
        compare(submit.iconName, "link");
        field.text = "https://youtu.be/aB0-_Cd1EF2\nhttps://www.letras.mus.br/lia/mar/";
        verify(submit.enabled);
        compare(submit.text, "Consultar links");
        mouseClick(submit);
        compare(finder.pastedTexts, ["https://youtu.be/aB0-_Cd1EF2\nhttps://www.letras.mus.br/lia/mar/"]);
        compare(finder.searches, []);

        finder.busy = false;
        finder.linkIssues = ["Linha 3: não é um link do YouTube nem do Letras."];
        finder.results = [
            {
                videoId: "aB0-_Cd1EF2",
                title: "Canção do Mar",
                channel: "Lia Campos",
                durationText: "3:37",
                requested: false,
                hasLyricsPage: true
            }
        ];
        finder.canDownloadAll = true;
        const issues = findChild(panel, "search-link-issues");
        tryVerify(() => issues.visible);
        compare(issues.Accessible.name, "Linha 3: não é um link do YouTube nem do Letras.");
        const issue = findChild(issues, "search-link-issue-0");
        verify(issue && issue.visible);
        const issueText = findChild(issue, "feedback-text");
        compare(issueText.text, "Linha 3: não é um link do YouTube nem do Letras.");
        verify(Qt.colorEqual(issueText.color, contract.warningColor));
        compare(findChild(issue, "feedback-icon").iconName, "warning");
        const all = findChild(panel, "search-download-all");
        tryVerify(() => all.visible && all.enabled);
        compare(all.text, "Baixar todos");
        compare(all.kind, AuroraButton.Primary);
        compare(all.iconName, "activity");
        compare(all.Accessible.name, "Baixar todos os links listados");
        mouseClick(all);
        compare(finder.downloadAllCalls, 1);
        verify(!all.enabled);
        // Download all belongs to pasted links, not to a text search.
        finder.linksMode = false;
        tryVerify(() => !all.visible);
    }
    function test_aLinksLookupCanBeCancelled() {
        const panel = openSearch();
        const field = chooseLinks(panel);
        field.text = "https://youtu.be/aB0-_Cd1EF2";
        mouseClick(findChild(panel, "search-links-submit"));
        compare(finder.pastedTexts.length, 1);
        const cancel = findChild(panel, "search-links-cancel");
        tryVerify(() => cancel.visible);
        verify(!findChild(panel, "search-links-submit").visible);
        compare(cancel.text, "Cancelar busca");
        mouseClick(cancel);
        compare(finder.cancels, 1);
    }
    function test_choosingAModeMovesTheFocusToItsField() {
        const panel = openSearch();
        tryVerify(() => findChild(panel, "search-field").activeFocus);
        const mode = findChild(panel, "search-mode");
        findChild(panel, "search-mode-0").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right);
        const links = findChild(panel, "search-links-field");
        tryVerify(() => links.activeFocus);
        compare(mode.currentIndex, 1);
        compare(panel.linksChosen, true);
        keyClick(Qt.Key_Backtab);
        verify(findChild(panel, "search-mode-1").activeFocus);
        keyClick(Qt.Key_Left);
        tryVerify(() => findChild(panel, "search-field").activeFocus);
        compare(mode.currentIndex, 0);
        compare(panel.linksChosen, false);
        verify(!links.visible);

        // Back to Buscar with the results of pasted links: the links tools stay away, the list stays.
        mouseClick(findChild(panel, "search-mode-1"));
        tryVerify(() => links.activeFocus);
        finder.linksMode = true;
        finder.linkIssues = ["Linha 1: não é um link do YouTube nem do Letras."];
        finder.results = linkResults(2);
        finder.canDownloadAll = true;
        tryVerify(() => findChild(panel, "search-download-all").visible && findChild(panel, "search-link-issues").visible);
        mouseClick(findChild(panel, "search-mode-0"));
        tryVerify(() => findChild(panel, "search-field").activeFocus);
        verify(!findChild(panel, "search-download-all").visible);
        verify(!findChild(panel, "search-link-issues").visible);
        verify(findChild(panel, "search-results").visible);

        // The choice lasts: the page reopens in Colar links with the focus in its field.
        mouseClick(findChild(panel, "search-mode-1"));
        tryVerify(() => links.activeFocus);
        panel.close();
        tryCompare(panel, "opened", false);
        openSearch();
        tryVerify(() => links.visible && links.activeFocus);
    }
    function test_linksModeTabOrder() {
        const panel = openSearch();
        const field = chooseLinks(panel);
        field.text = "https://youtu.be/aB0-_Cd1EF2";
        finder.linksMode = true;
        finder.results = linkResults(2);
        finder.canDownloadAll = true;
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.height > 0);
        verify(waitForPolish(shell));
        const forward = ["search-links-field", "search-links-submit", "search-download-all", "search-results"];
        findChild(panel, "search-mode-1").forceActiveFocus(Qt.TabFocusReason);
        const walked = [];
        for (let step = 0; step < forward.length; ++step) {
            keyClick(Qt.Key_Tab);
            walked.push(focusName());
        }
        compare(walked, forward);
        const back = [];
        for (let step = 0; step < forward.length; ++step) {
            keyClick(Qt.Key_Backtab);
            back.push(focusName());
        }
        compare(back, ["search-download-all", "search-links-submit", "search-links-field", "search-mode-1"]);
    }
    // The name of the focused control; a row of the list that holds the focus counts as the list.
    function focusName() {
        for (let item = shell.activeFocusItem; item; item = item.parent) {
            if (item.objectName === "search-results")
                return String(item.objectName);
        }
        return String(shell.activeFocusItem.objectName);
    }
    function inside(item, viewport, footer) {
        const box = item.mapToItem(shell.contentItem, 0, 0);
        const view = viewport.mapToItem(shell.contentItem, 0, 0);
        return box.y >= view.y - 1 && box.y + item.height <= view.y + viewport.height + 1 && box.y + item.height <= footer.y + 1 && box.x >= view.x - 1 && box.x + item.width <= view.x + viewport.width + 1;
    }
    function test_searchBarFitsTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        const panel = openSearch();
        const title = findChild(panel, "page-title");
        tryVerify(() => title.visible);
        tryVerify(() => !findChild(panel, "page-eyebrow").visible);
        verify(!findChild(panel, "page-description").visible);
        const rail = findChild(findChild(panel, "search-mode"), "segmented-rail");
        const field = findChild(panel, "search-field");
        const submit = findChild(panel, "search-submit");
        verify(waitForPolish(shell));
        const edge = panel.mapToItem(null, 0, 0).x;
        function span(item) {
            const left = item.mapToItem(null, 0, 0).x - edge;
            return [left, left + item.width];
        }
        const modeSpan = span(rail);
        const fieldSpan = span(field);
        const submitSpan = span(submit);
        verify(modeSpan[0] >= 0, "the switch starts inside the page");
        verify(modeSpan[1] <= fieldSpan[0], "the switch ends before the field: " + modeSpan[1] + " > " + fieldSpan[0]);
        verify(fieldSpan[1] <= submitSpan[0], "the field ends before the button");
        verify(submitSpan[1] <= panel.width, "the button ends inside the page");
    }
    // The search bar and the links area line up with the page's column, as the title and the results do: the first
    // starts where the title starts, the last ends where the results end.
    function test_searchBarLinesUpWithTheColumn_data() {
        return [
            {
                tag: "1440",
                width: 1440,
                height: 900
            },
            {
                tag: "720",
                width: 720,
                height: 520
            }
        ];
    }
    function test_searchBarLinesUpWithTheColumn(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        const panel = openSearch();
        finder.results = linkResults(2);
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === 2 && list.width > 0);
        verify(waitForPolish(shell));
        function left(item) {
            return item.mapToItem(shell.contentItem, 0, 0).x;
        }
        function right(item) {
            return left(item) + item.width;
        }
        const header = findChild(panel, "page-header");
        compare(left(list), left(header), "the results start with the title");
        compare(right(list), right(header), "the results end with the header");
        compare(left(findChild(panel, "search-mode")), left(header), "the mode switch starts with the title");
        compare(right(findChild(panel, "search-submit")), right(list), "Buscar ends with the results");
        const links = chooseLinks(panel);
        verify(waitForPolish(shell));
        const box = findChild(panel, "search-links-box");
        compare(left(box), left(header), "the links area starts with the title");
        compare(right(box), right(list), "the links area ends with the results");
        compare(left(findChild(panel, "search-links-submit")), left(header), "the links button starts with the title");
        verify(links.activeFocus);
    }
    // At 720×520, with the links area open, its issues listed and Baixar todos shown, one result is still whole in view
    // without scrolling the page.
    function test_linksAreaKeepsOneWholeResultAtMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "height", 520);
        const panel = openSearch();
        const field = chooseLinks(panel);
        field.text = "https://youtu.be/aB0-_Cd1EF0\nhttps://youtu.be/aB0-_Cd1EF1\nlinha 3";
        finder.linksMode = true;
        finder.linkIssues = ["Linha 3: não é um link do YouTube nem do Letras."];
        finder.canDownloadAll = true;
        const list = publish(panel, linkResults(3));
        verify(waitForPolish(shell));
        verify(findChild(panel, "search-links-box").visible);
        verify(findChild(panel, "search-link-issues").visible);
        verify(findChild(panel, "search-download-all").visible);
        const row = rowOf(list, "aB0-_Cd1EF0");
        tryVerify(() => row.height > 0);
        const viewport = findChild(panel, "page-viewport");
        const footer = findChild(shell, "player-footer");
        verify(viewport.contentHeight <= viewport.height + 1, "the page scrolls: " + viewport.contentHeight + " > " + viewport.height);
        verify(list.height >= row.height, "list " + list.height + " shorter than a row " + row.height);
        verify(inside(row, list, footer), "the first result is whole in the list and above the player");
    }
    function test_focusRingsOfTheEdgeControlsStayInsideThePage_data() {
        return [
            {
                tag: "mode-switch",
                control: "search-mode-0",
                ring: "search-mode",
                links: false,
                busy: false
            },
            {
                tag: "submit",
                control: "search-submit",
                ring: "search-submit",
                links: false,
                busy: false
            },
            {
                tag: "cancel",
                control: "search-cancel",
                ring: "search-cancel",
                links: false,
                busy: true
            },
            {
                tag: "links-field",
                control: "search-links-field",
                ring: "textarea-frame",
                links: true,
                busy: false
            },
            {
                tag: "links-submit",
                control: "search-links-submit",
                ring: "search-links-submit",
                links: true,
                busy: false
            },
            {
                tag: "links-cancel",
                control: "search-links-cancel",
                ring: "search-links-cancel",
                links: true,
                busy: true
            },
            {
                tag: "download-all",
                control: "search-download-all",
                ring: "search-download-all",
                links: true,
                busy: false
            }
        ];
    }
    function test_focusRingsOfTheEdgeControlsStayInsideThePage(data) {
        shell.width = 720;
        shell.height = 520;
        const panel = openSearch();
        if (data.links)
            chooseLinks(panel).text = "https://youtu.be/aB0-_Cd1EF0";
        else
            findChild(panel, "search-field").text = "lia campos";
        if (data.tag === "download-all") {
            finder.linksMode = true;
            finder.results = linkResults(2);
            finder.canDownloadAll = true;
        }
        if (data.busy)
            finder.busy = true;
        const control = findChild(panel, data.control);
        tryVerify(() => control.visible && control.enabled);
        verify(waitForPolish(shell));
        control.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => control.activeFocus);
        const owner = findChild(panel, data.ring);
        const ring = findChild(owner, "focus-ring");
        verify(ring, data.tag + " has a focus ring");
        tryVerify(() => ring.visible);
        verify(waitForPolish(shell));
        // The page clips what sticks out of its viewport: the whole ring, outside the target, must fit inside it.
        const viewport = findChild(panel, "page-viewport");
        const corner = ring.mapToItem(viewport, 0, 0);
        verify(corner.x >= -0.5, data.tag + ": the left of the ring starts at " + corner.x);
        verify(corner.x + ring.width <= viewport.width + 0.5, data.tag + ": the right of the ring ends at " + (corner.x + ring.width) + " of " + viewport.width);
    }
    function test_theLinksPlaceholderStaysInsideTheFrameInTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        const panel = openSearch();
        const area = chooseLinks(panel);
        // Take the focus away: the placeholder shows while the box is empty either way.
        findChild(panel, "search-mode-1").forceActiveFocus(Qt.TabFocusReason);
        verify(waitForPolish(shell));
        const frame = findChild(panel, "textarea-frame");
        compare(area.text, "");
        let placeholder = null;
        for (let index = 0; index < area.children.length; ++index) {
            if (area.children[index].text === area.placeholderText)
                placeholder = area.children[index];
        }
        verify(placeholder && placeholder.visible, "the placeholder shows");
        verify(area.width <= frame.width + 0.5, "the empty box is " + area.width + " wide in a frame of " + frame.width);
        verify(placeholder.width <= frame.width + 0.5, "the placeholder is " + placeholder.width + " wide in a frame of " + frame.width);
        verify(placeholder.truncated || placeholder.implicitWidth <= frame.width, "a placeholder wider than the frame is elided");
    }
    function test_manyLinkIssuesStayReachableInTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        const panel = openSearch();
        const field = chooseLinks(panel);
        const lines = [];
        const issues = [];
        for (let index = 0; index < 20; ++index) {
            lines.push("https://youtu.be/aB0-_Cd1E" + (10 + index));
            issues.push("Linha " + (index + 1) + ": não é um link do YouTube nem do Letras.");
        }
        field.text = lines.join("\n");
        finder.linksMode = true;
        finder.linkIssues = issues;
        finder.results = linkResults(6);
        finder.canDownloadAll = true;
        finder.statusText = "6 links prontos para baixar.";
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === 6 && list.height > 0);
        verify(waitForPolish(shell));
        const viewport = findChild(panel, "page-viewport");
        const footer = findChild(shell, "player-footer");
        const frame = findChild(panel, "textarea-frame");
        findChild(panel, "search-mode-1").forceActiveFocus(Qt.TabFocusReason);
        const trail = [];
        for (let step = 0; step < 6; ++step) {
            keyClick(Qt.Key_Tab);
            let item = shell.activeFocusItem;
            const name = focusName();
            trail.push(name);
            // The area's own rectangle is its frame, not the text inside it.
            if (name === "search-links-field")
                item = frame;
            tryVerify(() => inside(item, viewport, footer), 2000, name + " stays inside the viewport; trail " + trail.join(", "));
            if (name === "search-results")
                break;
        }
        compare(trail[trail.length - 1], "search-results");
    }
    function test_statusAndLinkIssuesAreReadByAssistiveTechnology() {
        const panel = openSearch();
        chooseLinks(panel);
        finder.statusText = "3 links prontos para baixar.";
        finder.linksMode = true;
        finder.linkIssues = ["Linha 4: não é um link do YouTube nem do Letras."];
        finder.results = linkResults(1);
        const status = findChild(panel, "search-status");
        compare(status.Accessible.role, Accessible.StaticText);
        compare(status.Accessible.name, "3 links prontos para baixar.");
        const issues = findChild(panel, "search-link-issues");
        tryVerify(() => issues.visible);
        compare(issues.Accessible.role, Accessible.StaticText);
        compare(issues.Accessible.name, "Linha 4: não é um link do YouTube nem do Letras.");
        verify(findChild(issues, "search-link-issue-0").Accessible.ignored);
        verify(findChild(issues, "search-link-issue-1") === null);
        finder.linkIssues = ["Linha 4: não é um link do YouTube nem do Letras.", "Linha 7: não é um link do YouTube nem do Letras."];
        tryVerify(() => findChild(issues, "search-link-issue-1") !== null);
        verify(findChild(issues, "search-link-issue-2") === null);
        compare(issues.Accessible.name, "Linha 4: não é um link do YouTube nem do Letras.\nLinha 7: não é um link do YouTube nem do Letras.");
    }
    function test_resultsScrollInsideASmallWindowWithTheLinksBoxOpen() {
        shell.width = 1024;
        shell.height = 760;
        const panel = openSearch();
        mouseClick(findChild(panel, "search-mode-1"));
        finder.linksMode = true;
        finder.statusText = "6 links prontos para baixar.";
        finder.results = linkResults(6);
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === 6 && list.height > 0);
        verify(waitForPolish(shell));
        // The list ends above the player footer and scrolls instead of being cut.
        const bottom = list.mapToItem(shell.contentItem, 0, list.height).y;
        verify(bottom <= findChild(shell, "player-footer").y + 1, "list bottom " + bottom);
        verify(list.height < list.contentHeight, "the list scrolls");
        verify(list.height >= 60, "at least one row stays visible");
        // The page itself does not scroll: the list is the only scroller.
        const viewport = findChild(panel, "page-viewport");
        compare(viewport.contentHeight, viewport.height);
        list.positionViewAtEnd();
        tryVerify(() => findChild(list, "search-row-aB0-_Cd1EF5") !== null);
    }
    function test_eachResultCanBePreviewedInTheBrowser() {
        const panel = openSearch();
        finder.results = [
            {
                videoId: "Zz9_-Yy8Xx7",
                title: "Já pedida",
                channel: "Lia Campos",
                durationText: "3:37",
                requested: true
            }
        ];
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === 1 && list.width > 0 && list.height > 0);
        tryVerify(() => findChild(list, "search-row-Zz9_-Yy8Xx7") !== null);
        const preview = findChild(findChild(list, "search-row-Zz9_-Yy8Xx7"), "search-preview");
        verify(preview && preview.visible);
        // A requested result can still be previewed; previewing never downloads.
        verify(preview.enabled);
        compare(preview.iconName, "youtube");
        compare(preview.Accessible.name, "Abrir Já pedida no YouTube");
        mouseClick(preview);
        compare(finder.previews, ["Zz9_-Yy8Xx7"]);
        compare(finder.downloads, []);
    }
    function resultMenu() {
        return findChild(shell, "search-result-menu");
    }
    function openMenuOnRow(list, id) {
        const row = rowOf(list, id);
        mouseClick(row, row.width / 2, row.height / 2, Qt.RightButton);
        const menu = resultMenu();
        tryCompare(menu, "opened", true);
        return menu;
    }
    function waitMenuGone(menu) {
        tryVerify(() => !menu.visible);
    }
    function test_rightClickOpensTheResultMenu() {
        const panel = openSearch();
        const list = publish(panel, linkResults(3));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF1");
        compare(menu.title, "Faixa 1");
        compare(list.currentIndex, 1);
        const download = findChild(menu, "search-menu-download");
        const preview = findChild(menu, "search-menu-preview");
        compare(download.text, "Baixar");
        compare(download.iconName, "activity");
        compare(preview.text, "Abrir no YouTube");
        compare(preview.iconName, "youtube");
        verify(download.enabled && preview.enabled);
        verify(download.y < preview.y);
        verify(!download.activeFocus && !preview.activeFocus);
        const box = menu.contentItem.mapToItem(shell.contentItem, 0, 0);
        verify(box.x >= 0 && box.y >= 0);
        verify(box.x + menu.width <= shell.width + 1);
        verify(box.y + menu.height <= shell.height + 1);
        mouseClick(download);
        waitMenuGone(menu);
        confirmForm();
        compare(finder.downloads, ["aB0-_Cd1EF1"]);
        tryVerify(() => list.activeFocus);
        compare(finder.previews, []);
    }
    function test_menuKeyAndShiftF10OpenTheMenuOnTheCurrentRow() {
        const panel = openSearch();
        const list = publish(panel, linkResults(3));
        mouseClick(rowOf(list, "aB0-_Cd1EF0"), 100, 30);
        tryVerify(() => list.activeFocus);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Menu);
        const menu = resultMenu();
        tryCompare(menu, "opened", true);
        compare(menu.title, "Faixa 1");
        tryVerify(() => findChild(menu, "search-menu-download").activeFocus);
        keyClick(Qt.Key_Escape);
        waitMenuGone(menu);
        tryVerify(() => list.activeFocus);
        compare(shell.currentPage, "search");
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        tryCompare(menu, "opened", true);
        tryVerify(() => findChild(menu, "search-menu-download").activeFocus);
        keyClick(Qt.Key_Down);
        tryVerify(() => findChild(menu, "search-menu-preview").activeFocus);
        keyClick(Qt.Key_Return);
        compare(finder.previews, ["aB0-_Cd1EF1"]);
        compare(finder.downloads, []);
        waitMenuGone(menu);
    }
    function test_requestedResultMenuOffersOnlyThePreview() {
        const panel = openSearch();
        const rows = linkResults(2);
        rows[1].requested = true;
        rows[1].title = "Já pedida";
        const list = publish(panel, rows);
        mouseClick(rowOf(list, "aB0-_Cd1EF0"), 100, 30);
        tryVerify(() => list.activeFocus);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Menu);
        const menu = resultMenu();
        tryCompare(menu, "opened", true);
        const download = findChild(menu, "search-menu-download");
        verify(!download.enabled);
        compare(download.Accessible.description, "Já pedida já está na Atividade");
        tryVerify(() => findChild(menu, "search-menu-preview").activeFocus);
        download.triggered();
        verify(!downloadForm().visible);
        compare(finder.downloads, []);
    }
    function test_doubleClickAndEnterDoNothing() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const row = rowOf(list, "aB0-_Cd1EF1");
        mouseDoubleClickSequence(row, 100, 30);
        tryVerify(() => list.activeFocus);
        keyClick(Qt.Key_Return);
        keyClick(Qt.Key_Enter);
        compare(finder.downloads, []);
        verify(!downloadForm().visible);
        compare(finder.previews, []);
        verify(resultMenu() === null || !resultMenu().visible);
    }
    function test_resultMenuClosesWhenTheResultsChange() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF1");
        finder.results = [
            {
                videoId: "Zz9_-Yy8Xx7",
                title: "Outra",
                channel: "Canal",
                durationText: "1:00",
                requested: false
            }
        ];
        waitMenuGone(menu);
        findChild(menu, "search-menu-download").triggered();
        findChild(menu, "search-menu-preview").triggered();
        verify(!downloadForm().visible);
        compare(finder.downloads, []);
        compare(finder.previews, []);
    }
    function test_requestedWhileTheMenuIsOpenKeepsItOpenWithoutDownload() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF1");
        verify(findChild(menu, "search-menu-download").enabled);
        const changed = linkResults(2);
        changed[1].requested = true;
        finder.results = changed;
        tryVerify(() => !findChild(menu, "search-menu-download").enabled);
        verify(menu.visible);
        findChild(menu, "search-menu-download").triggered();
        verify(!downloadForm().visible);
        compare(finder.downloads, []);
    }
    function test_theMenuClosesWhenTheSearchBecomesUnavailable() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF1");
        finder.available = false;
        waitMenuGone(menu);
    }
    function test_reopeningTheMenuOnAnotherRowTargetsThatRow() {
        const panel = openSearch();
        const list = publish(panel, linkResults(3));
        let menu = openMenuOnRow(list, "aB0-_Cd1EF0");
        keyClick(Qt.Key_Escape);
        waitMenuGone(menu);
        menu = openMenuOnRow(list, "aB0-_Cd1EF2");
        compare(menu.title, "Faixa 2");
        mouseClick(findChild(menu, "search-menu-download"));
        waitMenuGone(menu);
        confirmForm();
        compare(finder.downloads, ["aB0-_Cd1EF2"]);
    }
    function loadATrack() {
        driver.enqueueLocalSelection(["C:/Fixture/Primeira.mp3", "C:/Fixture/Repetida.mp3"]);
        findChild(shell, "open-audio").Accessible.pressAction();
        tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
        driver.publishLocalPlaying();
        driver.publishLocalPosition(41000, 180000);
        tryCompare(presenter, "playbackState", PlayerPresenter.Playing);
    }
    function playbackCommands() {
        return [driver.localLoadCount(), driver.localUnloadCount(), driver.localPlayCount(), driver.localPauseCount(), driver.localSeekCount()];
    }
    function keyState() {
        return [presenter.currentOccurrenceId, presenter.playbackState, presenter.muted, presenter.shuffleQueueEnabled, presenter.repeatQueueEnabled, presenter.positionMs, shell.currentPage, shell.queueOpen].join();
    }
    function test_resultMenuOwnsItsKeys() {
        loadATrack();
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF1");
        compare(shell.windowContextFree, false, "an open result menu silences the window shortcuts");
        const audio = playbackCommands();
        const state = keyState();
        keyClick(Qt.Key_Space);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_F1);
        keyClick(Qt.Key_F2);
        keyClick(Qt.Key_Right, Qt.ShiftModifier);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        verify(menu.visible, "the menu is still open");
        compare(playbackCommands(), audio);
        compare(keyState(), state);
        keyClick(Qt.Key_Escape);
        waitMenuGone(menu);
        compare(shell.currentPage, "search");
    }
    function test_whileARequestIsSentTheMenuWaits() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        finder.requesting = true;
        const menu = openMenuOnRow(list, "aB0-_Cd1EF0");
        verify(!findChild(menu, "search-menu-download").enabled);
        verify(findChild(menu, "search-menu-preview").enabled);
        findChild(menu, "search-menu-download").triggered();
        verify(!downloadForm().visible);
        compare(finder.downloads, []);
    }
    // The form that opens before a download.
    function downloadForm() {
        return findChild(shell, "search-download-form");
    }
    function formPart(name) {
        const part = findChild(downloadForm(), "search-download-" + name);
        verify(part, name);
        return part;
    }
    function confirmForm() {
        tryCompare(downloadForm(), "opened", true);
        mouseClick(formPart("confirm"));
        tryVerify(() => !downloadForm().visible);
    }
    // Opens the form of one result and waits for its first field.
    function openForm(title = "Canção do Mar", channel = "Lia Campos") {
        const panel = openSearch();
        const list = publish(panel, [
            {
                videoId: "aB0-_Cd1EF2",
                title: title,
                channel: channel,
                durationText: "3:37",
                requested: false
            }
        ]);
        mouseClick(findChild(rowOf(list, "aB0-_Cd1EF2"), "search-download"));
        tryCompare(downloadForm(), "opened", true);
        tryVerify(() => formPart("music").activeFocus);
        return list;
    }
    function typeOver(field, text) {
        field.forceActiveFocus();
        field.selectAll();
        keyClick(Qt.Key_Delete);
        for (const letter of text)
            keyClick(letter);
    }
    function test_theDownloadFormOpensFilledIn() {
        openForm();
        compare(downloadForm().title, "Baixar música");
        compare(formPart("music").text, "Canção do Mar");
        compare(formPart("artist").text, "Lia Campos");
        compare(formPart("file").text, "Canção do Mar - Lia Campos");
        compare(formPart("playlist").displayText, "Nenhuma");
        compare(formPart("music").Accessible.name, "Nome da música");
        compare(formPart("artist").Accessible.name, "Nome do artista");
        compare(formPart("file").Accessible.name, "Nome do arquivo");
        compare(formPart("playlist").Accessible.name, "Adicionar à playlist");
        compare(finder.downloads, []);
        keyClick(Qt.Key_Return);
        tryVerify(() => !downloadForm().visible);
        compare(finder.downloads, ["aB0-_Cd1EF2"]);
        compare(finder.forms, [
            {
                music: "Canção do Mar",
                artist: "Lia Campos",
                fileName: "Canção do Mar - Lia Campos",
                playlistId: ""
            }
        ]);
    }
    function test_theFileNameFollowsTheOtherFieldsUntilItIsEdited() {
        openForm("Mar", "Lia");
        typeOver(formPart("music"), "Sol");
        compare(formPart("file").text, "Sol - Lia");
        typeOver(formPart("artist"), "Rui");
        compare(formPart("file").text, "Sol - Rui");
        typeOver(formPart("file"), "meu arquivo");
        typeOver(formPart("music"), "Lua");
        compare(formPart("file").text, "meu arquivo");
        // Emptied, it shows what it falls back to and follows again.
        typeOver(formPart("file"), "");
        compare(formPart("file").placeholderText, "Lua - Rui");
        typeOver(formPart("artist"), "Ana");
        compare(formPart("file").text, "Lua - Ana");
    }
    function test_musicAndArtistAreRequired() {
        openForm("Mar", "");
        verify(!formPart("confirm").enabled, "a video without a channel has no artist yet");
        compare(formPart("artist-error").text, "Escreva o nome do artista.");
        compare(formPart("file").text, "Mar");
        keyClick(Qt.Key_Return);
        compare(finder.downloads, []);
        verify(downloadForm().visible);
        typeOver(formPart("artist"), "Lia");
        verify(formPart("confirm").enabled);
        verify(!formPart("artist-error").visible);
        typeOver(formPart("music"), "  ");
        verify(!formPart("confirm").enabled);
        compare(formPart("music-error").text, "Escreva o nome da música.");
    }
    function test_theChosenPlaylistGoesWithTheDownload() {
        openForm();
        const select = formPart("playlist");
        compare(select.count, 3);
        select.forceActiveFocus();
        keyClick(Qt.Key_Down);
        compare(select.displayText, "Favoritas 日本 <b>");
        keyClick(Qt.Key_Down);
        compare(select.displayText, "Viagem");
        confirmForm();
        compare(finder.forms[0].playlistId, "9");
        // The next form starts without a playlist again.
        mouseClick(findChild(rowOf(findChild(shell, "search-results"), "aB0-_Cd1EF2"), "search-download"));
        tryCompare(downloadForm(), "opened", true);
        compare(select.displayText, "Nenhuma");
    }
    function test_withoutPlaylistsTheFormOffersNone() {
        lists.ready = false;
        openForm();
        compare(formPart("playlist").count, 1);
        compare(formPart("playlist").displayText, "Nenhuma");
        shell.playlists = null;
        confirmForm();
        compare(finder.forms[0].playlistId, "");
    }
    function test_theFormCanBeCancelled() {
        const list = openForm();
        mouseClick(formPart("cancel"));
        tryVerify(() => !downloadForm().visible);
        tryVerify(() => list.activeFocus);
        compare(finder.downloads, []);
        mouseClick(findChild(rowOf(list, "aB0-_Cd1EF2"), "search-download"));
        tryCompare(downloadForm(), "opened", true);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !downloadForm().visible);
        compare(shell.currentPage, "search");
        compare(finder.downloads, []);
    }
    function test_aRefusedDownloadKeepsTheFormOpenWithTheReason() {
        openForm();
        finder.refuses = true;
        mouseClick(formPart("confirm"));
        verify(downloadForm().visible);
        compare(formPart("refusal").text, "Os downloads estão ocupados agora.");
        verify(formPart("refusal").visible);
        finder.refuses = false;
        confirmForm();
        compare(finder.downloads, ["aB0-_Cd1EF2"]);
    }
    function test_theFormSilencesTheWindowShortcuts() {
        loadATrack();
        openForm();
        compare(shell.windowContextFree, false);
        const audio = playbackCommands();
        keyClick(Qt.Key_Space);
        compare(playbackCommands(), audio);
    }
    function test_theFormClosesWhenTheSearchBecomesUnavailable() {
        openForm();
        finder.available = false;
        tryVerify(() => !downloadForm().visible);
    }
    function test_theFormFitsTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "height", 520);
        openForm();
        for (const name of ["cancel", "confirm"]) {
            const button = formPart(name);
            const box = button.mapToItem(shell.contentItem, 0, 0);
            verify(box.y >= 0 && box.y + button.height <= 520, name);
        }
        formPart("playlist").forceActiveFocus();
        const view = findChild(downloadForm(), "dialog-scroll");
        tryVerify(() => {
            const select = formPart("playlist");
            const top = select.mapToItem(view, 0, 0).y;
            return top >= 0 && top + select.height <= view.height;
        });
    }
    function test_closingThePageClosesTheMenu() {
        const panel = openSearch();
        const list = publish(panel, linkResults(2));
        const menu = openMenuOnRow(list, "aB0-_Cd1EF0");
        mouseClick(findChild(shell, "preferences"));
        waitMenuGone(menu);
        tryVerify(() => !panel.visible);
        compare(shell.currentPage, "preferences");
    }
    // Captures of the Buscar page (slice 7): the results with a hovered, a requested and a lyrics row, a running
    // search (its rows are cleared first, as the real binding does), the pasted links with two line issues, and the result menu opened by the
    // keyboard. They are evidence for visual review and are saved only when RC_MUSIC_UI_ARTIFACT_DIR is set.
    function test_searchCaptures_data() {
        const rows = [];
        for (const scene of ["results", "busy", "links", "menu", "form"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function captureResults() {
        const rows = linkResults(5);
        rows[0].title = "Canção do Mar (ao vivo no estúdio, edição especial remasterizada)";
        rows[0].channel = "Lia Campos";
        rows[0].hasLyricsPage = true;
        rows[1].title = "Maré Alta";
        rows[2].title = "Já pedida";
        rows[2].requested = true;
        rows[3].title = "Vento Sul";
        rows[4].title = "Farol";
        return rows;
    }
    function test_searchCaptures(data) {
        const audio = playbackCommands();
        shell.width = data.width;
        shell.height = data.height;
        presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme);
        tryCompare(contract, "darkTheme", data.dark);
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        const panel = openSearch();
        const field = findChild(panel, "search-field");
        tryVerify(() => field.activeFocus);
        if (data.scene === "links") {
            const links = chooseLinks(panel);
            links.text = "https://youtu.be/aB0-_Cd1EF0\nhttps://youtu.be/aB0-_Cd1EF1\nhttps://www.letras.mus.br/lia/mar/\nisto não é um link\nhttps://www.letras.mus.br/lia/farol/";
            finder.linksMode = true;
            finder.statusText = "2 links encontrados.";
            finder.linkIssues = ["Linha 4: não é um link do YouTube nem do Letras.", "Linha 5: o link do Letras não tem um vídeo do YouTube antes dele."];
            finder.results = captureResults().slice(0, 2);
            finder.canDownloadAll = true;
            const list = findChild(panel, "search-results");
            tryVerify(() => list.visible && list.count === 2 && list.height > 0);
            tryVerify(() => findChild(panel, "search-link-issue-1") !== null);
        } else if (data.scene === "busy") {
            field.text = "lia campos";
            keyClick(Qt.Key_Return);
            compare(finder.searches, ["lia campos"]);
            tryVerify(() => findChild(panel, "search-cancel").visible);
        } else {
            field.text = "lia campos";
            finder.statusText = "5 resultados para “lia campos”.";
            const list = publish(panel, captureResults());
            if (data.scene === "form") {
                mouseClick(findChild(rowOf(list, "aB0-_Cd1EF1"), "search-download"));
                tryCompare(downloadForm(), "opened", true);
            } else if (data.scene === "results") {
                const hovered = rowOf(list, "aB0-_Cd1EF1");
                mouseMove(hovered, 100, hovered.height / 2);
                tryCompare(hovered, "emphasized", true);
            } else {
                const first = rowOf(list, "aB0-_Cd1EF1");
                mouseClick(first, 100, first.height / 2);
                tryVerify(() => list.activeFocus);
                keyClick(Qt.Key_Menu);
                const menu = resultMenu();
                tryCompare(menu, "opened", true);
            }
        }
        wait(300);
        verify(waitForPolish(shell));
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, data.width);
        compare(image.height, data.height);
        const artifact = driver.artifactPath("aurora-buscar-" + data.scene + "-" + data.width + "-" + (data.dark ? "dark" : "light") + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(playbackCommands(), audio, "the captures never start or stop the audio");
    }
    function test_reviewedSearchCopy() {
        compare(searchText.unavailable, "A busca no YouTube só funciona com o componente de downloads ativo.");
        compare(searchText.requestedName.arg("Canção"), "Canção já está na Atividade");
        compare(searchText.modeName, "Modo de busca");
        compare(searchText.searchMode, "Buscar");
    }
    function test_theEntryIsHiddenWhileTheSearchIsUnavailable() {
        finder.available = false;
        tryVerify(() => !findChild(shell, "search").visible);
        finder.available = true;
        tryVerify(() => findChild(shell, "search").visible);
    }
}
