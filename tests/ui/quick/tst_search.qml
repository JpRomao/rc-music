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
        function download(id) {
            downloads = downloads.concat([id]);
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
    Component {
        id: shellComponent
        Main {
            uiContract: testCase.contract
            presenter: testCase.presenter
            onlineSearch: finder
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
    function test_eachResultOffersOneDownload() {
        const panel = openSearch();
        finder.results = [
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
        ];
        const list = findChild(panel, "search-results");
        tryVerify(() => list.visible && list.count === 2);
        // Showing the list relayouts the page; wait until it has its real size.
        tryVerify(() => list.width > 0 && list.height > 0);
        tryVerify(() => findChild(list, "search-row-aB0-_Cd1EF2") !== null);
        const first = findChild(list, "search-row-aB0-_Cd1EF2");
        verify(first.Accessible.name.indexOf("Lia Campos") >= 0);
        mouseClick(findChild(first, "search-download"));
        compare(finder.downloads, ["aB0-_Cd1EF2"]);
        tryVerify(() => findChild(list, "search-row-Zz9_-Yy8Xx7") !== null);
        verify(!findChild(findChild(list, "search-row-Zz9_-Yy8Xx7"), "search-download").enabled);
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
            walked.push(stopName(shell.activeFocusItem, list));
        }
        compare(walked, forward);
        const back = [];
        for (let step = 0; step < forward.length; ++step) {
            keyClick(Qt.Key_Backtab);
            back.push(stopName(shell.activeFocusItem, list));
        }
        compare(back, ["search-download-all", "search-links-submit", "search-links-field", "search-mode-1"]);
    }
    // Today a result row is a part of the list; the list is the stop once its rows stop taking Tab.
    function stopName(item, list) {
        for (let up = item; up !== null; up = up.parent) {
            if (up === list)
                return "search-results";
        }
        return item.objectName;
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
            const name = stopName(item, list);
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
        compare(preview.text, "Abrir no YouTube");
        compare(preview.accessibleName, "Abrir Já pedida no YouTube");
        mouseClick(preview);
        compare(finder.previews, ["Zz9_-Yy8Xx7"]);
        compare(finder.downloads, []);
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
