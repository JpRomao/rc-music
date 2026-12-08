import QtQuick
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "LocalSourceDrop"
    when: windowShown

    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    // The product wiring for the captures: the local presenter's theme preference drives this contract.
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    property var shell

    QtObject {
        id: fakeLyrics
        property string title: "Cantiga"
        property string artist: "Artista"
        property string album: "Disco"
        property int durationMs: 180000
        property string statusText: ""
        property string currentLine: "Primeiro verso"
        property string nextLine: "Segundo verso"
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property bool lyricsCopyProtected: false
    }

    function scenePoint(item, x, y) {
        return item.mapToItem(null, x, y);
    }

    function revealRow(listView, index) {
        listView.currentIndex = index;
        listView.positionViewAtIndex(index, ListView.Contain);
        listView.forceLayout();
        tryVerify(function () {
            return listView.currentItem !== null && listView.currentItem.index === index;
        });
        return listView.currentItem;
    }

    function beginUrlDragAt(point, sources) {
        return testScenarioDriver.beginUrlDrag(shell, point.x, point.y, sources); // qmllint disable unqualified
    }

    function moveDragTo(point) {
        return testScenarioDriver.moveDrag(shell, point.x, point.y); // qmllint disable unqualified
    }

    function dropAt(point) {
        return testScenarioDriver.dropDrag(shell, point.x, point.y); // qmllint disable unqualified
    }

    function pollSource() {
        testScenarioDriver.pollSourceImport(); // qmllint disable unqualified
    }

    function completeSource(inspectedCount, acceptedCount, issueCount) {
        testScenarioDriver.enqueueSourceCompletion(inspectedCount, acceptedCount, issueCount); // qmllint disable unqualified
        pollSource();
    }

    function seedQueue(paths) {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Entrada"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
        testScenarioDriver.enqueueSourceBatch(paths, 0, paths.length); // qmllint disable unqualified
        pollSource();
        tryCompare(findChild(shell, "queue-list"), "count", paths.length);
        completeSource(paths.length, paths.length, 0);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Completed); // qmllint disable unqualified
        verify(testLocalPlayerPresenter.dismissSourceImportStatus()); // qmllint disable unqualified
    }

    function init() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
    }

    function cleanup() {
        if (shell)
            testScenarioDriver.cancelDrag(shell); // qmllint disable unqualified
        if (shell)
            shell.destroy();
        shell = null;
    }

    function test_globalOverlayOffersCopyAndEmptyDropStartsImport() {
        const dropArea = findChild(shell, "source-drop-area");
        const overlay = findChild(shell, "source-drop-overlay");
        verify(dropArea);
        verify(overlay);
        verify(!overlay.visible);
        compare(dropArea.width, shell.width);
        compare(dropArea.height, shell.height);

        const firstCorner = Qt.point(2, 2);
        compare(beginUrlDragAt(firstCorner, ["C:/Música/Abertura.mp3", "C:/Música/Álbum"]), Qt.CopyAction);
        tryVerify(function () {
            return overlay.visible;
        });
        compare(dropArea.acceptedDropAction, Qt.CopyAction);

        const oppositeCorner = Qt.point(shell.width - 2, shell.height - 2);
        compare(moveDragTo(oppositeCorner), Qt.CopyAction);
        compare(dropArea.acceptedDropAction, Qt.CopyAction);
        compare(dropAt(oppositeCorner), Qt.CopyAction);

        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
        compare(testScenarioDriver.sourceRequestCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.sourceRequestRootCount(0), 2); // qmllint disable unqualified
        verify(testScenarioDriver.sourceRequestRoot(0, 0).endsWith("Abertura.mp3")); // qmllint disable unqualified
        verify(testScenarioDriver.sourceRequestRoot(0, 1).endsWith("Álbum")); // qmllint disable unqualified
        verify(!overlay.visible);
    }

    function test_queueDropCalculatesBeforeAfterAndEndAndPreservesFocusAndCurrent() {
        seedQueue(["C:/Música/Primeira.mp3", "C:/Música/Segunda.flac"]);
        keyClick(Qt.Key_L, Qt.ControlModifier);
        const queuePanel = findChild(shell, "queue-panel");
        const queueList = findChild(shell, "queue-list");
        const indicator = findChild(shell, "queue-drop-indicator");
        const dropArea = findChild(shell, "source-drop-area");
        const overlay = findChild(shell, "source-drop-overlay");
        verify(indicator);
        verify(dropArea);
        verify(overlay);
        compare(indicator.parent, dropArea);
        verify(indicator.z > overlay.z);
        tryVerify(function () {
            return queuePanel.visible && queueList.activeFocus && queueList.count === 2;
        });

        const currentId = testLocalPlayerPresenter.currentOccurrenceId; // qmllint disable unqualified
        const currentRowId = revealRow(queueList, testLocalPlayerPresenter.currentQueueIndex).occurrenceId; // qmllint disable unqualified
        compare(currentRowId, currentId);
        const firstRow = revealRow(queueList, 0);
        const beforeFirst = scenePoint(firstRow, firstRow.width / 2, 1);
        compare(beginUrlDragAt(beforeFirst, ["C:/Música/Inserida.wav"]), Qt.CopyAction);
        tryVerify(function () {
            return indicator.visible;
        });
        compare(dropArea.insertionIndex, 0);
        compare(indicator.insertionIndex, 0);

        const afterFirst = scenePoint(firstRow, firstRow.width / 2, firstRow.height - 1);
        compare(moveDragTo(afterFirst), Qt.CopyAction);
        compare(dropArea.insertionIndex, 1);
        compare(indicator.insertionIndex, 1);

        const endOfList = scenePoint(queueList, queueList.width / 2, queueList.height - 2);
        compare(moveDragTo(endOfList), Qt.CopyAction);
        compare(dropArea.insertionIndex, queueList.count);
        compare(indicator.insertionIndex, queueList.count);

        compare(moveDragTo(afterFirst), Qt.CopyAction);
        compare(dropAt(afterFirst), Qt.CopyAction);
        testScenarioDriver.enqueueSourceBatch(["C:/Música/Inserida.wav"], 0, 1); // qmllint disable unqualified
        pollSource();
        completeSource(1, 1, 0);

        tryCompare(queueList, "count", 3);
        compare(testLocalPlayerPresenter.currentOccurrenceId, currentId); // qmllint disable unqualified
        tryVerify(function () {
            return queueList.activeFocus && queueList.currentItem !== null && queueList.currentItem.occurrenceId === currentId;
        });
        compare(revealRow(queueList, 1).fileName, "Inserida.wav");
        verify(!indicator.visible);
    }

    function test_progressCancelAndDismissAreObservableAndAccessible() {
        shell.width = 720;
        shell.height = 520;
        const stateLayer = findChild(shell, "state-layer");
        tryVerify(function () {
            return stateLayer.width > 0 && stateLayer.height > 0;
        });
        const stateHeightBeforeImport = stateLayer.height;
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);

        const status = findChild(shell, "source-import-status");
        const progress = findChild(shell, "source-import-progress");
        const cancel = findChild(shell, "source-import-cancel");
        const dismiss = findChild(shell, "source-import-dismiss");
        verify(status);
        verify(progress);
        verify(cancel);
        verify(dismiss);
        tryVerify(function () {
            return status.visible && cancel.visible && cancel.enabled;
        });
        compare(cancel.Accessible.role, Accessible.Button);
        compare(cancel.text, "Cancelar");
        compare(cancel.Accessible.name, "Cancelar importação");
        compare(dismiss.text, "Fechar");
        compare(dismiss.Accessible.name, "Fechar resumo da importação");
        const recover = findChild(shell, "source-import-recover");
        verify(recover);
        for (const button of [cancel, dismiss, recover]) {
            verify(button.text !== "×" && button.text !== "✓", button.objectName + " shows a word, not a glyph");
            verify(button.text.length > 0, button.objectName + " has a visible label");
        }
        const bar = findChild(shell, "source-import-busy-indicator");
        verify(bar && bar.visible);
        compare(bar.Accessible.role, Accessible.ProgressBar);
        verify(!dismiss.visible);
        tryCompare(stateLayer, "height", stateHeightBeforeImport);

        testScenarioDriver.enqueueSourceBatch(["C:/Música/Encontrada.ogg"], 1, 2); // qmllint disable unqualified
        pollSource();
        tryCompare(testLocalPlayerPresenter, "sourceImportAcceptedCount", 1); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.sourceImportIssueCount, 1); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.sourceImportInspectedCount, 2); // qmllint disable unqualified
        verify(progress.text.includes("1"));
        verify(progress.text.includes("2"));

        cancel.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        cancel.Accessible.pressAction();
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Cancelling); // qmllint disable unqualified
        compare(testScenarioDriver.sourceCancelCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.sourceCancelledGeneration(0), testScenarioDriver.sourceRequestGeneration(0)); // qmllint disable unqualified
        testScenarioDriver.enqueueSourceCancelled(); // qmllint disable unqualified
        pollSource();
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Cancelled); // qmllint disable unqualified
        tryVerify(function () {
            return status.visible && !cancel.visible && dismiss.visible && dismiss.enabled && dismiss.activeFocus;
        });
        compare(dismiss.Accessible.role, Accessible.Button);
        dismiss.Accessible.pressAction();
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        tryVerify(function () {
            return !status.visible;
        });
        tryVerify(function () {
            return findChild(shell, "player-queue").activeFocus;
        });
    }

    function test_terminalDoesNotStealFocusAfterCancelLosesItToPreferences() {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified

        const cancel = findChild(shell, "source-import-cancel");
        const dismiss = findChild(shell, "source-import-dismiss");
        const preferencesButton = findChild(shell, "preferences");
        const preferencesPanel = findChild(shell, "preferences-panel");
        cancel.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return cancel.activeFocus;
        });

        mouseClick(preferencesButton);
        tryVerify(function () {
            return preferencesPanel.opened && findChild(shell, "preferences-general").activeFocus;
        });
        completeSource(1, 0, 1);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified
        wait(50);

        verify(preferencesPanel.opened);
        verify(findChild(shell, "preferences-general").activeFocus);
        verify(!dismiss.activeFocus, "A terminal import must not take focus back from an open modal");
    }

    function test_newImportDoesNotReuseFocusOwnershipFromPreviousTerminalState() {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Primeira"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        const cancel = findChild(shell, "source-import-cancel");
        const dismiss = findChild(shell, "source-import-dismiss");
        const recover = findChild(shell, "source-import-recover");
        cancel.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        completeSource(1, 0, 1);
        tryVerify(function () {
            return recover.visible && recover.activeFocus;
        });

        compare(beginUrlDragAt(center, ["C:/Música/Segunda"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
        const preferencesButton = findChild(shell, "preferences");
        preferencesButton.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return preferencesButton.activeFocus;
        });

        completeSource(1, 0, 1);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified
        wait(50);
        verify(preferencesButton.activeFocus, "A new import must not inherit the prior terminal focus latch");
        verify(!dismiss.activeFocus);
        verify(!recover.activeFocus);
    }

    function test_programmaticDismissDoesNotRestoreFocusAfterUserLeavesAction() {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        const cancel = findChild(shell, "source-import-cancel");
        const recover = findChild(shell, "source-import-recover");
        cancel.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        completeSource(1, 0, 1);
        tryVerify(function () {
            return recover.visible && recover.activeFocus;
        });

        const preferencesButton = findChild(shell, "preferences");
        preferencesButton.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return preferencesButton.activeFocus;
        });
        verify(testLocalPlayerPresenter.dismissSourceImportStatus()); // qmllint disable unqualified
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        wait(50);

        verify(preferencesButton.activeFocus, "A non-user dismissal must preserve the focus chosen after the action");
    }

    function test_remoteAndMissingUrlsAreRejectedWithoutDiscovery() {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["https://example.invalid/audio.mp3"]), Qt.CopyAction);
        compare(dropAt(center), Qt.IgnoreAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Rejected); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.sourceImportIssueCount, 1); // qmllint disable unqualified
        compare(testScenarioDriver.sourceRequestCount(), 0); // qmllint disable unqualified
        const status = findChild(shell, "source-import-status");
        const progress = findChild(shell, "source-import-progress");
        const advice = findChild(shell, "source-import-advice");
        const recover = findChild(shell, "source-import-recover");
        verify(status.visible);
        compare(progress.text, "Adicionados: 0 · Examinados: 0 · Ignorados: 1");
        verify(advice.visible);
        compare(advice.text, "Escolha arquivos ou pastas deste computador.");
        verify(recover.visible && recover.enabled);
        compare(recover.Accessible.name, "Escolher outros arquivos");
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Assertive); // qmllint disable unqualified

        testScenarioDriver.enqueueLocalSelection(["C:/Música/Recuperada.mp3"]); // qmllint disable unqualified
        recover.Accessible.pressAction();
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        tryCompare(findChild(shell, "queue-list"), "count", 1);
        compare(testLocalPlayerPresenter.currentTitle, "Recuperada"); // qmllint disable unqualified

        compare(testScenarioDriver.beginTextDrag(shell, center.x, center.y, "sem URLs"), Qt.IgnoreAction); // qmllint disable unqualified
        verify(!findChild(shell, "source-drop-overlay").visible);
        compare(dropAt(center), Qt.IgnoreAction);
        compare(testLocalPlayerPresenter.sourceImportState, PlayerPresenter.Idle); // qmllint disable unqualified
        compare(testScenarioDriver.sourceRequestCount(), 0); // qmllint disable unqualified
    }

    function test_partialFailureKeepsValidFilesAndAnnouncesCompletionOnce() {
        const center = Qt.point(shell.width / 2, shell.height / 2);
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        compare(beginUrlDragAt(center, ["C:/Música/Mista", "https://example.invalid/remota.ogg"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        compare(testLocalPlayerPresenter.sourceImportIssueCount, 1); // qmllint disable unqualified
        compare(testScenarioDriver.sourceRequestRootCount(0), 1); // qmllint disable unqualified

        testScenarioDriver.enqueueSourceBatch(["C:/Música/Válida 1.mp3", "C:/Música/Válida 2.flac"], 1, 3); // qmllint disable unqualified
        pollSource();
        tryCompare(findChild(shell, "queue-list"), "count", 2);
        compare(testLocalPlayerPresenter.sourceImportAcceptedCount, 2); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.sourceImportIssueCount, 2); // qmllint disable unqualified
        compare(testScenarioDriver.accessibleAnnouncementCount(), 0); // qmllint disable unqualified

        testScenarioDriver.enqueueSourceBatch([], 1, 1); // qmllint disable unqualified
        pollSource();
        compare(testLocalPlayerPresenter.sourceImportIssueCount, 3); // qmllint disable unqualified
        compare(testScenarioDriver.accessibleAnnouncementCount(), 0); // qmllint disable unqualified
        // The discovery summary reports only worker-side issues. The presenter
        // adds the rejected remote URL counted at its QUrl boundary.
        completeSource(4, 2, 2);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified

        const status = findChild(shell, "source-import-status");
        const progress = findChild(shell, "source-import-progress");
        const advice = findChild(shell, "source-import-advice");
        const recover = findChild(shell, "source-import-recover");
        tryVerify(function () {
            return status.visible && status.accessibilityAnnouncement.length > 0;
        });
        compare(progress.text, "Adicionados: 2 · Examinados: 4 · Ignorados: 3");
        verify(advice.visible);
        compare(advice.text, "Alguns itens não são áudios que o RC Music toca ou não puderam ser lidos.");
        verify(recover.visible && recover.enabled);
        compare(testScenarioDriver.accessibleAnnouncementCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncement(), status.accessibilityAnnouncement); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Assertive); // qmllint disable unqualified
        verify(status.accessibilityAnnouncement.includes("2"));
        verify(status.accessibilityAnnouncement.includes("3"));
    }

    function test_cardFloatsAboveTheVerseLineWithoutPushingThePage_data() {
        return [
            {
                tag: "720x520 with the verse line",
                width: 720,
                height: 520,
                line: true,
                selection: false,
                edge: 16
            },
            {
                tag: "720x520 without the verse line",
                width: 720,
                height: 520,
                line: false,
                selection: false,
                edge: 16
            },
            {
                tag: "1440x900 with the verse line",
                width: 1440,
                height: 900,
                line: true,
                selection: false,
                edge: 32
            },
            {
                tag: "1440x900 without the verse line",
                width: 1440,
                height: 900,
                line: false,
                selection: false,
                edge: 32
            },
            {
                tag: "1440x900 above the file selection status",
                width: 1440,
                height: 900,
                line: true,
                selection: true,
                edge: 32
            }
        ];
    }

    function test_cardFloatsAboveTheVerseLineWithoutPushingThePage(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        seedQueue(["C:/Música/Primeira.mp3"]);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        if (data.line)
            shell.lyrics = fakeLyrics;
        const panel = findChild(shell, "lyrics-panel");
        const footer = findChild(shell, "player-footer");
        const stateLayer = findChild(shell, "state-layer");
        tryVerify(function () {
            return panel.lineVisible === data.line && findChild(shell, "lyrics-line").visible === data.line;
        });
        const selectionStatus = findChild(shell, "audio-file-selection-status");
        if (data.selection) {
            testScenarioDriver.deferLocalAudioSelection(true); // qmllint disable unqualified
            verify(testLocalPlayerPresenter.openAudio()); // qmllint disable unqualified
            tryCompare(testLocalPlayerPresenter, "selectingAudioFiles", true); // qmllint disable unqualified
            testScenarioDriver.failLocalAudioSelection(); // qmllint disable unqualified
            tryCompare(testLocalPlayerPresenter, "audioFileSelectionFailed", true); // qmllint disable unqualified
        }
        tryCompare(selectionStatus, "visible", data.selection);
        verify(waitForPolish(shell));
        const stateHeightBeforeImport = stateLayer.height;
        verify(stateHeightBeforeImport > 0);

        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
        const card = findChild(shell, "source-import-status");
        tryVerify(function () {
            return card.visible && card.height > 0;
        });
        verify(waitForPolish(shell));

        const topLeft = card.mapToItem(shell.contentItem, 0, 0);
        verify(topLeft.x >= 0 && topLeft.y >= 0, "the card starts inside the window");
        verify(topLeft.x + card.width <= shell.width && topLeft.y + card.height <= shell.height, "the card ends inside the window");
        compare(shell.width - (topLeft.x + card.width), data.edge);
        compare(card.width, Math.min(380, stateLayer.width));
        const anchorItem = data.selection ? selectionStatus : (data.line ? panel : footer);
        const anchorY = anchorItem.mapToItem(shell.contentItem, 0, 0).y;
        compare(topLeft.y + card.height, anchorY - 12);
        verify(topLeft.y + card.height <= footer.mapToItem(shell.contentItem, 0, 0).y, "the card never covers the player");
        compare(stateLayer.height, stateHeightBeforeImport);

        // The summary keeps the same place, and growing advice still does not push the page.
        completeSource(1, 0, 1);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified
        verify(waitForPolish(shell));
        const summaryTopLeft = card.mapToItem(shell.contentItem, 0, 0);
        verify(summaryTopLeft.y >= 0);
        compare(summaryTopLeft.y + card.height, anchorY - 12);
        compare(shell.width - (summaryTopLeft.x + card.width), data.edge);
        compare(stateLayer.height, stateHeightBeforeImport);
    }

    // The card and the preference band at the minimum window. The card may sit over the band's actions until it is
    // closed (recorded in docs/ui-tests.md); this row only pins what must stay true.
    function test_cardWithTheBandStaysReachableAtTheMinimumWindow() {
        shell.width = 720;
        shell.height = 520;
        tryCompare(shell.contentItem, "width", 720);
        tryCompare(shell.contentItem, "height", 520);
        seedQueue(["C:/Música/Primeira.mp3"]);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        shell.lyrics = fakeLyrics;
        tryVerify(function () {
            return findChild(shell, "lyrics-panel").lineVisible;
        });
        // The test harness has no persistence warning to raise; the band's input stands in for the presenter's.
        const band = findChild(shell, "preference-persistence-notice");
        band.warningScope = PlayerPresenter.PreferencePersistence;
        band.warning = PlayerPresenter.SaveFailed;
        tryVerify(function () {
            return band.visible && band.height > 0;
        });
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
        compare(dropAt(center), Qt.CopyAction);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
        completeSource(1, 0, 1);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified
        const card = findChild(shell, "source-import-status");
        const dismiss = findChild(shell, "source-import-dismiss");
        tryVerify(function () {
            return card.visible && card.height > 0 && dismiss.visible && dismiss.enabled;
        });
        verify(waitForPolish(shell));
        verify(band.visible, "the band stays up under the card");

        const topLeft = card.mapToItem(shell.contentItem, 0, 0);
        verify(topLeft.x >= 0 && topLeft.y >= 0 && topLeft.x + card.width <= shell.width && topLeft.y + card.height <= shell.height, "the card is inside the window");
        // Fechar answers the pointer, so nothing above it takes the hover.
        const dismissCenter = dismiss.mapToItem(shell.contentItem, dismiss.width / 2, dismiss.height / 2);
        mouseMove(shell.contentItem, 1, 1);
        mouseMove(shell.contentItem, dismissCenter.x, dismissCenter.y);
        tryVerify(function () {
            return dismiss.hovered;
        }, 2000, "Fechar is reachable under the pointer");
        mouseClick(shell.contentItem, dismissCenter.x, dismissCenter.y);
        tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Idle); // qmllint disable unqualified
        tryVerify(function () {
            return !card.visible;
        });

        // With the card gone, nothing above the band covers its actions.
        verify(waitForPolish(shell));
        for (const name of ["preference-persistence-notice-primary", "preference-persistence-notice-secondary"]) {
            const button = findChild(shell, name);
            verify(button && button.visible, name + " is shown");
            const buttonCenter = button.mapToItem(shell.contentItem, button.width / 2, button.height / 2);
            verify(buttonCenter.x >= 0 && buttonCenter.y >= 0 && buttonCenter.x <= shell.width && buttonCenter.y <= shell.height, name + " is inside the window");
            mouseMove(shell.contentItem, 1, 1);
            mouseMove(shell.contentItem, buttonCenter.x, buttonCenter.y);
            tryVerify(function () {
                return button.hovered;
            }, 2000, name + " is reachable under the pointer");
        }
    }

    function test_summaryTitleAndActionsFitInTheCard_data() {
        return [
            {
                tag: "1440x900 with ignored items",
                width: 1440,
                height: 900,
                rejected: false
            },
            {
                tag: "720x520 with ignored items",
                width: 720,
                height: 520,
                rejected: false
            },
            {
                tag: "1440x900 rejected",
                width: 1440,
                height: 900,
                rejected: true
            },
            {
                tag: "720x520 rejected",
                width: 720,
                height: 520,
                rejected: true
            }
        ];
    }

    function test_summaryTitleAndActionsFitInTheCard(data) {
        shell.width = data.width;
        shell.height = data.height;
        tryCompare(shell.contentItem, "width", data.width);
        tryCompare(shell.contentItem, "height", data.height);
        const center = Qt.point(shell.width / 2, shell.height / 2);
        if (data.rejected) {
            compare(beginUrlDragAt(center, ["https://example.invalid/audio.mp3"]), Qt.CopyAction);
            compare(dropAt(center), Qt.IgnoreAction);
            tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Rejected); // qmllint disable unqualified
        } else {
            compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
            compare(dropAt(center), Qt.CopyAction);
            tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.Discovering); // qmllint disable unqualified
            completeSource(1, 0, 1);
            tryCompare(testLocalPlayerPresenter, "sourceImportState", PlayerPresenter.CompletedWithIssues); // qmllint disable unqualified
        }
        const card = findChild(shell, "source-import-status");
        tryVerify(function () {
            return card.visible && card.height > 0;
        });
        verify(waitForPolish(shell));
        compare(card.width, 380);
        const title = findChild(card, "floating-notice-title");
        verify(title.text.length > 0);
        verify(!title.truncated, "the summary title is not cut: " + title.text);
        verify(title.width >= title.implicitWidth);
        for (const name of ["source-import-recover", "source-import-dismiss"]) {
            const button = findChild(card, name);
            verify(button && button.visible, name);
            const p = button.mapToItem(card, 0, 0);
            verify(p.x >= 0 && p.y >= 0 && p.x + button.width <= card.width && p.y + button.height <= card.height, name + " stays inside the card");
        }
    }

    function test_dropOverlayUsesTheLargeRadius() {
        const overlay = findChild(shell, "source-drop-overlay");
        const prompt = findChild(shell, "source-drop-prompt");
        verify(overlay && prompt);
        const center = Qt.point(shell.width / 2, shell.height / 2);
        compare(beginUrlDragAt(center, ["C:/Música/Raio.mp3"]), Qt.CopyAction);
        tryVerify(function () {
            return overlay.visible;
        });
        compare(overlay.radius, testShellUiContract.radiusLarge); // qmllint disable unqualified
        compare(overlay.radius, 16);
        compare(prompt.radius, testShellUiContract.radiusMedium); // qmllint disable unqualified
        testScenarioDriver.cancelDrag(shell); // qmllint disable unqualified
        tryVerify(function () {
            return !overlay.visible;
        });
    }

    function test_highContrastDropFeedbackUsesOpaqueSystemPairs() {
        const dropArea = findChild(shell, "source-drop-area");
        const overlay = findChild(shell, "source-drop-overlay");
        const prompt = findChild(shell, "source-drop-prompt");
        verify(dropArea);
        verify(overlay);
        verify(prompt);

        const verifyPalette = function (light) {
            testScenarioDriver.setHighContrast(true, light); // qmllint disable unqualified
            const center = Qt.point(shell.width / 2, shell.height / 2);
            compare(beginUrlDragAt(center, ["C:/Música/Contraste.mp3"]), Qt.CopyAction);
            tryVerify(function () {
                return overlay.visible;
            });
            compare(overlay.color.a, 0);
            compare(prompt.color.toString(), testShellUiContract.surfaceRaisedColor); // qmllint disable unqualified
            compare(prompt.opacity, 1);
            compare(prompt.border.color.toString(), testShellUiContract.focusColor); // qmllint disable unqualified
            testScenarioDriver.cancelDrag(shell); // qmllint disable unqualified
            tryVerify(function () {
                return !overlay.visible;
            });
        };

        verifyPalette(false);
        verifyPalette(true);
        testScenarioDriver.setHighContrast(false, false); // qmllint disable unqualified
    }

    // The lyrics the captures show under the page: the verse line is in view, so the card floats above it.
    QtObject {
        id: captureLyrics
        property string title: "Maré de Vidro"
        property string artist: "Lia Campos"
        property string album: "Depois da Chuva"
        property int durationMs: 246000
        property string statusText: ""
        property string currentLine: "Maré de vidro, leva o que eu não disse"
        property string nextLine: "Volta na areia o que ficou"
        property string plainText: ""
        property bool hasSyncedLyrics: true
        property bool busy: false
        property bool canSearch: true
        property bool lyricsCopyProtected: false
    }

    // True when no view of the window or of its popups is moving and no scroll bar is halfway through its fade.
    function capturesSettled(item) {
        if (!item)
            return true;
        if (item.moving === true)
            return false;
        if (item.policy !== undefined && item.size !== undefined && item.contentItem && item.contentItem.opacity !== 0 && item.contentItem.opacity !== 1)
            return false;
        for (let index = 0; index < item.children.length; ++index) {
            if (!capturesSettled(item.children[index]))
                return false;
        }
        return true;
    }

    // Captures of the import card (slice 13): the search running with the verse line in view, and the summary with
    // ignored items, at 1440x900 and 720x520, light and dark. The import is the driver's fake discovery; no scene plays
    // sound or uses the network.
    function test_importCaptures_data() {
        const rows = [];
        for (const scene of ["importando", "importacao-fim"]) {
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
    function test_importCaptures(data) {
        const driver = testScenarioDriver; // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const contract = testProductUiContract; // qmllint disable unqualified
        const savedTheme = presenter.themePreference;
        const theme = data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme;
        // The captures paint with the product contract, which follows the presenter's theme.
        shell.destroy();
        shell = null;
        wait(0);
        driver.resetLocalScenario();
        shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        try {
            shell.width = data.width;
            shell.height = data.height;
            verify(presenter.setThemePreference(theme) || presenter.themePreference === theme);
            tryCompare(contract, "darkTheme", data.dark);
            tryCompare(shell.contentItem, "width", data.width);
            tryCompare(shell.contentItem, "height", data.height);
            shell.requestActivate();
            tryVerify(function () {
                return shell.active;
            });
            seedQueue(["C:/Música/Lia Campos/Maré de Vidro.mp3", "C:/Música/Lia Campos/Volta na Areia.mp3"]);
            tryCompare(presenter, "sourceImportState", PlayerPresenter.Idle);
            shell.lyrics = captureLyrics;
            const panel = findChild(shell, "lyrics-panel");
            tryVerify(function () {
                return panel.lineVisible && findChild(shell, "lyrics-line").visible;
            });
            const plays = driver.localPlayCount();
            const state = presenter.playbackState;

            const center = Qt.point(shell.width / 2, shell.height / 2);
            compare(beginUrlDragAt(center, ["C:/Música/Discografia"]), Qt.CopyAction);
            compare(dropAt(center), Qt.CopyAction);
            tryCompare(presenter, "sourceImportState", PlayerPresenter.Discovering);
            const added = [];
            for (let index = 1; index <= 12; ++index)
                added.push("C:/Música/Discografia/Faixa " + index + ".flac");
            driver.enqueueSourceBatch(added, 1, 40);
            pollSource();
            const progress = findChild(shell, "source-import-progress");
            tryCompare(progress, "text", "Adicionados: 12 · Examinados: 40 · Ignorados: 1");
            if (data.scene === "importacao-fim") {
                completeSource(40, 12, 1);
                tryCompare(presenter, "sourceImportState", PlayerPresenter.CompletedWithIssues);
                tryVerify(function () {
                    return findChild(shell, "source-import-recover").visible && findChild(shell, "source-import-advice").visible;
                });
            } else {
                verify(findChild(shell, "source-import-cancel").visible);
            }
            const card = findChild(shell, "source-import-status");
            tryVerify(function () {
                return card.visible && card.height > 0;
            });
            mouseMove(shell.contentItem, 1, data.height / 2);
            tryVerify(function () {
                return testCase.capturesSettled(shell.contentItem.parent);
            }, 2000, "the views and scroll bars stopped moving");
            verify(waitForPolish(shell));
            const topLeft = card.mapToItem(shell.contentItem, 0, 0);
            verify(topLeft.x >= 0 && topLeft.y >= 0 && topLeft.x + card.width <= data.width, "the card is inside the window");
            compare(topLeft.y + card.height, panel.mapToItem(shell.contentItem, 0, 0).y - 12);
            shell.update();
            verify(waitForRendering(shell.contentItem));
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            const artifact = driver.artifactPath("aurora-avisos-" + data.tag + ".png");
            if (artifact.length > 0)
                image.save(artifact);
            compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
            compare(presenter.playbackState, state, "the captures never start or stop the audio");
            // The search ends before the next row, which starts from an idle import.
            if (presenter.sourceImportActive) {
                completeSource(40, 12, 1);
                tryVerify(function () {
                    return !presenter.sourceImportActive;
                });
            }
            verify(presenter.dismissSourceImportStatus());
        } finally {
            presenter.setThemePreference(savedTheme);
        }
    }
}
