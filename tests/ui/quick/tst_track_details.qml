import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "TrackDetails"
    when: windowShown

    Component {
        id: shellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testDetailsFixturePresenter // qmllint disable unqualified
        }
    }

    Component {
        id: localShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    // The product wiring: the local presenter's theme preference drives this contract, as the app paints it.
    Component {
        id: productShellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    function isInside(item, ancestor) {
        while (item) {
            if (item === ancestor)
                return true;
            item = item.parent;
        }
        return false;
    }

    function isFullyVisibleInViewport(item, viewport) {
        const mapped = item.mapToItem(viewport, 0, 0);
        return mapped.y >= 0 && mapped.y + item.height <= viewport.height;
    }

    function verifyFocusCycle(controls, viewport) {
        controls[0].forceActiveFocus(Qt.TabFocusReason);
        for (let index = 1; index < controls.length; ++index) {
            keyClick(Qt.Key_Tab);
            tryVerify(function () {
                return controls[index].activeFocus;
            }, 5000, "Tab should focus " + controls[index].objectName);
            tryVerify(function () {
                return isFullyVisibleInViewport(controls[index], viewport);
            }, 5000, "Tab focus should be visible for " + controls[index].objectName);
        }
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return controls[0].activeFocus;
        }, 5000, "Tab should wrap to " + controls[0].objectName);
        for (let index = controls.length - 1; index >= 0; --index) {
            keyClick(Qt.Key_Backtab);
            tryVerify(function () {
                return controls[index].activeFocus;
            }, 5000, "Backtab should focus " + controls[index].objectName);
            if (index > 0)
                tryVerify(function () {
                    return isFullyVisibleInViewport(controls[index], viewport);
                }, 5000, "Backtab focus should be visible for " + controls[index].objectName);
        }
    }

    // A Popup is not a visual child: its own object hangs from an item's resources, or from a
    // Loader's item when the Loader loads it, while only its popup item sits in the overlay.
    function countNamed(item, name) {
        if (!item)
            return 0;
        let count = item.objectName === name ? 1 : 0;
        const resources = item.resources;
        if (resources !== undefined) {
            for (let index = 0; index < resources.length; ++index) {
                if (resources[index] && resources[index].children === undefined && resources[index].objectName === name)
                    ++count;
            }
        }
        const loaded = item.sourceComponent !== undefined ? item.item : undefined;
        if (loaded && loaded.children === undefined && loaded.objectName === name)
            ++count;
        const children = item.children;
        if (children !== undefined) {
            for (let index = 0; index < children.length; ++index)
                count += countNamed(children[index], name);
        }
        return count;
    }

    // QtTest does not descend into a Popup: search from the popup's visual item. The dialog parts
    // (eyebrow, subtitle, scrollbar) repeat in every AuroraDialog, so they are found from this one.
    function child(item, name) {
        const isPopup = item && item.contentItem && item.contentItem.parent && item.open !== undefined;
        const root = isPopup ? item.contentItem.parent : item;
        const found = findChild(root, name);
        verify(found, "missing child " + name);
        return found;
    }

    function openLocalDetails(shell, source) {
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        testScenarioDriver.enqueueLocalSelection([source]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified
    }

    function openDetailsPanel(shell) {
        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        return panel;
    }

    // The details popup sits in the window overlay, outside contentItem: count from the window root.
    function countInWindow(shell, name) {
        let root = shell.contentItem;
        while (root.parent)
            root = root.parent;
        return countNamed(root, name);
    }

    function test_onlyOneDetailsSurfaceExists_data() {
        return [
            {
                tag: "aurora",
                fixture: false
            },
            {
                tag: "fixture",
                fixture: true
            }
        ];
    }

    function test_onlyOneDetailsSurfaceExists(data) {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const presenter = data.fixture ? testDetailsFixturePresenter : testLocalPlayerPresenter; // qmllint disable unqualified
        const shell = createTemporaryObject(data.fixture ? shellComponent : localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        compare(shell.inlinePages, !data.fixture);

        if (!data.fixture)
            testScenarioDriver.enqueueLocalSelection(["C:/Música/Uma superfície só.mp3"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryVerify(function () {
            return presenter.detailsAvailable;
        });
        const opener = findChild(shell, "track-details-playing");
        verify(opener);
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        verify(panel);
        tryVerify(function () {
            return panel.opened;
        });
        compare(countInWindow(shell, "track-details-panel"), 1);
        compare(shell.trackDetailsOpen, true);

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        compare(shell.trackDetailsOpen, false);
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    Component {
        id: plainTextComponent
        Text {}
    }

    // The label of a details field: the text beside its value in the same row.
    function fieldLabel(value) {
        const row = value.parent;
        for (let index = 0; index < row.children.length; ++index) {
            const item = row.children[index];
            if (item !== value && item instanceof Text)
                return item;
        }
        verify(false, "missing the label of " + value.objectName);
        return null;
    }

    function test_detailsFieldsUseTheBodyFontOnlyInTheAuroraDialog_data() {
        return [
            {
                tag: "aurora",
                fixture: false
            },
            {
                tag: "fixture",
                fixture: true
            }
        ];
    }

    // The Aurora dialog draws its fields with the body tokens; the frozen fixture panel keeps the default font of today.
    function test_detailsFieldsUseTheBodyFontOnlyInTheAuroraDialog(data) {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const presenter = data.fixture ? testDetailsFixturePresenter : testLocalPlayerPresenter; // qmllint disable unqualified
        const contract = testShellUiContract; // qmllint disable unqualified
        const shell = createTemporaryObject(data.fixture ? shellComponent : localShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        if (!data.fixture)
            testScenarioDriver.enqueueLocalSelection(["C:/Música/Fonte dos campos.mp3"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryVerify(function () {
            return presenter.detailsAvailable;
        });
        const panel = openDetailsPanel(shell);

        const value = findChild(shell, "details-title-value");
        verify(value);
        const label = fieldLabel(value);
        compare(label.text, "Título");
        if (data.fixture) {
            const plain = createTemporaryObject(plainTextComponent, testCase);
            for (const text of [label, value]) {
                compare(text.font.family, plain.font.family, "the fixture keeps the default family");
                compare(text.font.pixelSize, plain.font.pixelSize, "the fixture keeps the default size");
            }
        } else {
            for (const text of [label, value]) {
                compare(text.font.family, contract.bodyFontFamily);
                compare(text.font.pixelSize, contract.typeBody);
            }
        }

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    // The Aurora dialog over a presenter with no file path: the fixture presenter is the one that has none.
    Component {
        id: pathlessDialogComponent
        Item {
            property alias dialog: pathlessDialog
            property alias fallback: pathlessFallback
            width: 1440
            height: 900

            Item {
                id: pathlessFallback
                activeFocusOnTab: true
            }
            TrackDetailsDialog {
                id: pathlessDialog
                contract: testShellUiContract // qmllint disable unqualified
                presenter: testDetailsFixturePresenter // qmllint disable unqualified
                fallbackFocusItem: pathlessFallback
                focusRestoreAllowed: true
            }
        }
    }

    // Without a path, as in the legacy panel: the box says so, takes no Tab stop, and Copy path is off.
    function test_auroraDetailsWithoutAPathSayNotInformed() {
        const presenter = testDetailsFixturePresenter; // qmllint disable unqualified
        if (!presenter.detailsAvailable)
            verify(presenter.openAudio());
        tryVerify(function () {
            return presenter.detailsAvailable;
        });
        verify(!presenter.hasDetailsFilePath);
        const host = createTemporaryObject(pathlessDialogComponent, testCase);
        verify(host);
        const panel = host.dialog;
        panel.openFrom(host.fallback);
        tryVerify(function () {
            return panel.opened;
        });

        const path = child(panel, "details-file-path-value");
        compare(path.text, "Não informado");
        compare(path.Accessible.name, "Caminho completo: Não informado");
        verify(!path.activeFocusOnTab, "the empty path is not a Tab stop");
        const copyPath = child(panel, "details-copy-path");
        verify(copyPath.visible);
        verify(!copyPath.enabled, "there is nothing to copy");
        const close = child(panel, "track-details-close");
        tryVerify(function () {
            return close.activeFocus;
        });
        for (let index = 0; index < 4; ++index) {
            keyClick(Qt.Key_Tab);
            verify(!path.activeFocus && !copyPath.activeFocus, "Tab skips the path and its copy");
            verify(isInside(panel.contentItem.Window.activeFocusItem, panel.contentItem.parent), "the focus stays in the dialog");
        }
        verify(!child(panel, "details-path-copied").visible);

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
    }

    function test_fixtureDetailsAreModalCompleteAndFocusSafe() {
        const shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });

        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testDetailsFixturePresenter, "playbackState", PlayerPresenter.Playing); // qmllint disable unqualified
        verify(testDetailsFixturePresenter.togglePlayback()); // qmllint disable unqualified
        tryCompare(testDetailsFixturePresenter, "playbackState", PlayerPresenter.Paused); // qmllint disable unqualified

        const opener = findChild(shell, "track-details-playing");
        verify(opener);
        compare(opener.Accessible.role, Accessible.Button);
        compare(opener.Accessible.name, "Detalhes da faixa");
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);

        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        compare(panel.contentItem.Accessible.role, Accessible.Dialog);
        compare(panel.contentItem.Accessible.name, "Detalhes da faixa");
        compare(testScenarioDriver.accessibleAnnouncementCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite); // qmllint disable unqualified
        verify(isInside(shell.activeFocusItem, panel.contentItem));
        compare(panel.width, 672);
        verify(panel.height <= 472);
        verify(!findChild(shell, "source-drop-area").enabled);

        compare(findChild(shell, "details-file-name-value").text, "Canção nº 17 — São João, ação e café ☕.m4a");
        const path = findChild(shell, "details-file-path-value");
        compare(path.text, "Não informado");
        compare(path.textFormat, Text.PlainText);
        compare(findChild(shell, "details-file-size-value").text, "7.483.921 bytes");
        compare(findChild(shell, "details-modified-value").text, "2026-08-23T00:00:00Z");
        compare(findChild(shell, "details-title-value").text, "Canção nº 17 — São João, ação e café ☕");
        compare(findChild(shell, "details-artist-value").text, "Artista Sintética Ç");
        compare(findChild(shell, "details-album-value").text, "Coleção Ação e Emoção");
        compare(findChild(shell, "details-duration-value").text, "04:08");
        compare(findChild(shell, "details-container-value").text, "M4A");
        compare(findChild(shell, "details-codec-value").text, "AAC-LC");
        compare(findChild(shell, "details-bitrate-value").text, "256 kbps");
        compare(findChild(shell, "details-sample-rate-value").text, "48.000 Hz");
        compare(findChild(shell, "details-channels-value").text, "2");
        compare(findChild(shell, "details-bit-depth-value").text, "Não informado");
        compare(findChild(shell, "details-diagnostics-empty").text, "Nenhum diagnóstico.");

        testScenarioDriver.setHighContrast(true, false); // qmllint disable unqualified
        compare(panel.background.color.a, 1);
        compare(panel.background.border.width, 2);
        testScenarioDriver.setHighContrast(false, false); // qmllint disable unqualified

        const occurrence = testDetailsFixturePresenter.currentOccurrenceId; // qmllint disable unqualified
        const position = testDetailsFixturePresenter.positionMs; // qmllint disable unqualified
        keyClick(Qt.Key_L, Qt.ControlModifier);
        keyClick(Qt.Key_Comma, Qt.ControlModifier);
        keyClick(Qt.Key_Right, Qt.ControlModifier);
        verify(panel.opened);
        verify(!findChild(shell, "queue-panel").visible);
        verify(!findChild(shell, "preferences-panel").visible);
        compare(testDetailsFixturePresenter.currentOccurrenceId, occurrence); // qmllint disable unqualified
        compare(testDetailsFixturePresenter.positionMs, position); // qmllint disable unqualified

        for (let index = 0; index < 12; ++index) {
            keyClick(Qt.Key_Tab);
            verify(isInside(shell.activeFocusItem, panel.contentItem));
        }
        for (let index = 0; index < 12; ++index) {
            keyClick(Qt.Key_Tab, Qt.ShiftModifier);
            verify(isInside(shell.activeFocusItem, panel.contentItem));
        }

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible && opener.activeFocus;
        });
    }

    function test_localPartialDetailsUpdateCopyAndRemainActionableOnError() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        testScenarioDriver.setSystemAppearance(false, false); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });

        testScenarioDriver.enqueueLocalSelection(["C:/Música/Coleção 日本/Faixa número 07.mp3"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified

        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        const path = findChild(shell, "details-file-path-value");
        compare(path.text, "C:/Música/Coleção 日本/Faixa número 07.mp3");
        verify(path.readOnly);
        compare(path.textFormat, TextEdit.PlainText);
        compare(path.Accessible.name, "Caminho completo: C:/Música/Coleção 日本/Faixa número 07.mp3");
        compare(findChild(shell, "details-file-size-value").text, "Não informado");
        compare(findChild(shell, "details-duration-value").text, "Não informado");
        compare(findChild(shell, "details-bitrate-value").text, "Não informado");
        compare(findChild(shell, "details-sample-rate-value").text, "Não informado");
        compare(findChild(shell, "details-channels-value").text, "Não informado");
        compare(findChild(shell, "details-bit-depth-value").text, "Não informado");

        const copyPath = findChild(shell, "details-copy-path");
        const pathCopied = findChild(shell, "details-path-copied");
        verify(!pathCopied.visible);
        copyPath.forceActiveFocus(Qt.TabFocusReason);
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        keyClick(Qt.Key_Return);
        compare(testScenarioDriver.clipboardText(), path.text); // qmllint disable unqualified
        verify(pathCopied.visible);
        compare(pathCopied.text, "Caminho copiado.");
        compare(pathCopied.tone, AuroraFeedback.Success);
        compare(testScenarioDriver.accessibleAnnouncementCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncement(), "Caminho copiado."); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite); // qmllint disable unqualified
        const focusBeforeMetadata = shell.activeFocusItem;
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        tryCompare(findChild(shell, "details-file-size-value"), "text", "4.096 bytes");
        compare(shell.activeFocusItem, focusBeforeMetadata);
        compare(findChild(shell, "details-title-value").text, "Título controlado");
        compare(findChild(shell, "details-track-number-value").text, "7");
        compare(findChild(shell, "details-year-value").text, "2026");
        compare(findChild(shell, "details-duration-value").text, "02:03");
        compare(findChild(shell, "details-bitrate-value").text, "320 kbps");
        compare(findChild(shell, "details-bit-depth-value").text, "24 bits");

        const diagnosticsToggle = findChild(shell, "details-diagnostics-toggle");
        verify(diagnosticsToggle.visible);
        compare(diagnosticsToggle.Accessible.checked, false);
        diagnosticsToggle.Accessible.pressAction();
        compare(diagnosticsToggle.Accessible.checked, true);
        const diagnostics = findChild(shell, "details-diagnostics-value");
        verify(diagnostics.visible);
        verify(diagnostics.text.includes("16.385 bytes"));
        verify(diagnostics.text.includes("16.384 bytes"));
        verify(diagnostics.text.includes("4.097 × 320 px"));
        verify(!diagnostics.text.includes("DO NOT EXPOSE"));
        const copyDiagnostics = findChild(shell, "details-copy-diagnostics");
        const close = findChild(shell, "track-details-close");
        const scroll = findChild(shell, "track-details-scroll");
        verifyFocusCycle([close, path, copyPath, diagnosticsToggle, diagnostics, copyDiagnostics], scroll);
        shell.height = 800;
        tryVerify(function () {
            return panel.implicitHeight > 472 && panel.height === Math.min(panel.implicitHeight, 640);
        }, 5000, "The details dialog should grow with the window up to 640");
        copyDiagnostics.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return isFullyVisibleInViewport(copyDiagnostics, scroll);
        });
        wait(1);
        shell.height = 520;
        tryCompare(panel, "height", 472);
        verify(copyDiagnostics.activeFocus);
        tryVerify(function () {
            return isFullyVisibleInViewport(copyDiagnostics, scroll);
        }, 5000, "Focused diagnostics action should remain visible after viewport reflow");
        copyDiagnostics.Accessible.pressAction();
        compare(testScenarioDriver.clipboardText(), diagnostics.text); // qmllint disable unqualified

        copyDiagnostics.forceActiveFocus(Qt.TabFocusReason);
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Coleção 日本/Próxima faixa.mp3"]); // qmllint disable unqualified
        verify(testLocalPlayerPresenter.openAudio()); // qmllint disable unqualified
        tryVerify(function () {
            return close.activeFocus;
        }, 5000, "Focus should move safely when focused diagnostics controls disappear");

        testScenarioDriver.publishLocalError(); // qmllint disable unqualified
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Error); // qmllint disable unqualified

        keyClick(Qt.Key_Escape);
        const fallback = findChild(shell, "preferences");
        tryVerify(function () {
            return !panel.visible && fallback.activeFocus;
        });
        shell.destroy();
        wait(0);

        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const errorShell = createTemporaryObject(localShellComponent, null);
        verify(errorShell);
        errorShell.requestActivate();
        tryVerify(function () {
            return errorShell.active;
        });
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Falha secreta.flac"]); // qmllint disable unqualified
        mouseClick(findChild(errorShell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified
        testScenarioDriver.publishFailedLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return testLocalPlayerPresenter.hasDetailsDiagnostics; // qmllint disable unqualified
        });
        testScenarioDriver.publishLocalError(); // qmllint disable unqualified
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Error); // qmllint disable unqualified
        const errorOpener = findChild(errorShell, "track-details-error");
        verify(errorOpener);
        errorOpener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const errorPanel = findChild(errorShell, "track-details-panel");
        tryVerify(function () {
            return errorPanel.opened;
        });
        findChild(errorShell, "details-diagnostics-toggle").Accessible.pressAction();
        const errorDiagnostics = findChild(errorShell, "details-diagnostics-value");
        verify(errorDiagnostics.text.includes("As informações deste arquivo estão danificadas."));
        verify(errorDiagnostics.text.includes("A reprodução falhou porque a mídia é inválida."));
        verify(!errorDiagnostics.text.includes("DO NOT EXPOSE"));
        compare(findChild(errorShell, "details-file-size-value").text, "Não informado");
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !errorPanel.visible && errorOpener.activeFocus;
        });
        errorShell.destroy();
        testScenarioDriver.setSystemAppearance(false, false); // qmllint disable unqualified
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_sanitizedMetadataDiagnosticsRemainPlainTextAndActionable_data() {
        return [
            {
                tag: "unknown-values",
                numericFallback: false
            },
            {
                tag: "valid-secondary-values",
                numericFallback: true
            }
        ];
    }

    function test_sanitizedMetadataDiagnosticsRemainPlainTextAndActionable(data) {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Diagnóstico ajustado.mp3"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified
        testScenarioDriver.publishLocalPlaying(); // qmllint disable unqualified
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Playing); // qmllint disable unqualified
        const currentId = testLocalPlayerPresenter.currentOccurrenceId; // qmllint disable unqualified
        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        const copyPath = findChild(shell, "details-copy-path");
        copyPath.forceActiveFocus(Qt.TabFocusReason);
        testScenarioDriver.publishSanitizedLocalMetadata(data.numericFallback); // qmllint disable unqualified
        tryVerify(function () {
            return testLocalPlayerPresenter.hasDetailsDiagnostics; // qmllint disable unqualified
        });
        verify(copyPath.activeFocus);
        const title = findChild(shell, "details-title-value");
        compare(title.text, "<b>Título ajustado 日本語</b>");
        compare(title.textFormat, Text.PlainText);
        compare(findChild(shell, "details-artist-value").text, "Artista ☕");
        compare(findChild(shell, "details-track-number-value").text, data.numericFallback ? "7" : "Não informado");
        compare(findChild(shell, "details-year-value").text, data.numericFallback ? "2026" : "Não informado");
        const toggle = findChild(shell, "details-diagnostics-toggle");
        toggle.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const diagnostics = findChild(shell, "details-diagnostics-value");
        tryVerify(function () {
            return diagnostics.visible;
        });
        compare(diagnostics.textFormat, TextEdit.PlainText);
        compare(diagnostics.text, "Título foi ajustado para exibição.\nUm valor inválido de Número da faixa foi ignorado.\nUm valor inválido de Ano foi ignorado.");
        verify(!diagnostics.text.includes("metadata_") && !diagnostics.text.includes("undefined") && !diagnostics.text.includes("NaN"));
        verify(!diagnostics.text.includes("<b>") && !diagnostics.text.includes("C:/") && !diagnostics.text.includes("0 bytes"));
        const copyDiagnostics = findChild(shell, "details-copy-diagnostics");
        copyDiagnostics.forceActiveFocus(Qt.TabFocusReason);
        const scroll = findChild(shell, "track-details-scroll");
        tryVerify(function () {
            return isFullyVisibleInViewport(copyDiagnostics, scroll);
        });
        keyClick(Qt.Key_Return);
        compare(testScenarioDriver.clipboardText(), diagnostics.text); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.playbackState, PlayerPresenter.Playing); // qmllint disable unqualified
        compare(testLocalPlayerPresenter.currentOccurrenceId, currentId); // qmllint disable unqualified
        compare(testScenarioDriver.localLoadCount(), 1); // qmllint disable unqualified
        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible && opener.activeFocus;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_byteCountsBeyondJavaScriptSafeIntegerRemainExact() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });

        testScenarioDriver.enqueueLocalSelection(["C:/Música/Contagens exatas.flac"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified
        testScenarioDriver.publishExactLargeLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return testLocalPlayerPresenter.hasDetailsDiagnostics; // qmllint disable unqualified
        });

        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        compare(findChild(shell, "details-file-size-value").text, "9.007.199.254.740.993 bytes");

        findChild(shell, "details-diagnostics-toggle").Accessible.pressAction();
        const diagnostics = findChild(shell, "details-diagnostics-value").text;
        verify(diagnostics.includes("9.007.199.254.740.993 bytes"));
        verify(diagnostics.includes("9.007.199.254.740.992 bytes"));
        verify(diagnostics.includes("(9.007.199.254.740.991 bytes)"));

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible && opener.activeFocus;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_closingUnderLifecycleNoticeDoesNotStealItsFocus() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        testScenarioDriver.setTrayAvailable(true); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        shell.requestActivate();
        tryVerify(function () {
            return shell.active;
        });

        testScenarioDriver.enqueueLocalSelection(["C:/Música/Faixa modal.mp3"]); // qmllint disable unqualified
        mouseClick(findChild(shell, "open-audio"));
        tryCompare(testLocalPlayerPresenter, "playbackState", PlayerPresenter.Loading); // qmllint disable unqualified
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        const opener = findChild(shell, "track-details-playing");
        opener.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const panel = findChild(shell, "track-details-panel");
        tryVerify(function () {
            return panel.opened;
        });
        findChild(shell, "details-diagnostics-toggle").Accessible.pressAction();
        const panelFocus = findChild(shell, "details-copy-diagnostics");
        panelFocus.forceActiveFocus(Qt.TabFocusReason);

        shell.close();
        const notice = findChild(shell, "window-notice");
        const confirm = findChild(shell, "window-notice-confirm");
        tryVerify(function () {
            return notice.opened && confirm.activeFocus;
        });
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Faixa modal nova.mp3"]); // qmllint disable unqualified
        verify(testLocalPlayerPresenter.openAudio()); // qmllint disable unqualified
        tryVerify(function () {
            return !panelFocus.visible && confirm.activeFocus;
        }, 5000, "A disappearing details control must not steal focus from the competing modal");
        testLocalPlayerPresenter.cancelWindowNotice(); // qmllint disable unqualified
        const panelFallback = findChild(shell, "track-details-close");
        tryVerify(function () {
            return panel.opened && panelFallback.activeFocus;
        }, 5000, "Focus should return safely after the competing modal closes");

        shell.close();
        tryVerify(function () {
            return notice.opened && confirm.activeFocus;
        });
        panel.close();
        wait(0);
        verify(confirm.activeFocus);

        testLocalPlayerPresenter.cancelWindowNotice(); // qmllint disable unqualified
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        testScenarioDriver.setTrayAvailable(false); // qmllint disable unqualified
    }

    function test_detailsHeaderShowsCoverTitleAndArtistAlbum() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const contract = testShellUiContract; // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        openLocalDetails(shell, "C:/Música/Sem etiquetas.mp3");
        const panel = openDetailsPanel(shell);

        const eyebrow = child(panel, "dialog-eyebrow");
        verify(eyebrow.visible);
        compare(eyebrow.text, "Detalhes da faixa");
        const title = child(panel, "dialog-title");
        compare(title.text, "Sem etiquetas.mp3", "Without a title in the tags, the file name heads the details");
        compare(title.font.family, contract.headingFontFamily);
        compare(title.font.pixelSize, contract.typeHeading);
        const subtitle = child(panel, "dialog-subtitle");
        compare(subtitle.text, "");
        verify(!subtitle.visible);
        const close = child(panel, "track-details-close");
        compare(close.Accessible.name, "Fechar detalhes");
        verify(close.activeFocus);
        const cover = child(panel, "track-details-cover");
        compare(cover.width, 96);
        compare(cover.height, 96);
        compare(String(cover.source), String(presenter.currentArtworkSource));

        testScenarioDriver.publishNamedLocalMetadata("Título nomeado", "Artista sozinho", ""); // qmllint disable unqualified
        tryCompare(title, "text", "Título nomeado");
        compare(subtitle.text, "Artista sozinho");
        verify(subtitle.visible);

        testScenarioDriver.enqueueLocalSelection(["C:/Música/Com capa.mp3"]); // qmllint disable unqualified
        verify(presenter.openAudio());
        tryCompare(title, "text", "Com capa.mp3");
        verify(!subtitle.visible);
        testScenarioDriver.publishArtworkLocalMetadata(); // qmllint disable unqualified
        tryCompare(title, "text", "Título controlado");
        compare(subtitle.text, "Artista · Álbum");
        tryVerify(function () {
            return String(presenter.currentArtworkSource).length > 0;
        });
        compare(String(cover.source), String(presenter.currentArtworkSource));

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_trackAndAudioCardsSitSideBySide() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        openLocalDetails(shell, "C:/Música/Cartões lado a lado.mp3");
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        const panel = openDetailsPanel(shell);
        tryCompare(findChild(shell, "details-title-value"), "text", "Título controlado");
        verify(waitForPolish(shell));

        const track = child(panel, "details-track-card");
        const audio = child(panel, "details-audio-card");
        const file = child(panel, "details-file-card");
        const diagnostics = child(panel, "details-diagnostics-card");
        const at = item => item.mapToItem(panel.contentItem, 0, 0);
        compare(at(track).y, at(audio).y, "Track and audio cards share a row");
        verify(at(audio).x >= at(track).x + track.width, "The audio card sits right of the track card");
        verify(at(file).y >= at(track).y + Math.max(track.height, audio.height), "The file card sits below both");
        verify(at(diagnostics).y >= at(file).y + file.height, "The diagnostics card sits below the file card");
        for (const wide of [file, diagnostics]) {
            fuzzyCompare(at(wide).x, at(track).x, 0.5);
            fuzzyCompare(at(wide).x + wide.width, at(audio).x + audio.width, 0.5);
        }

        verify(isInside(findChild(shell, "details-title-value"), track));
        verify(isInside(findChild(shell, "details-duration-value"), track));
        verify(isInside(findChild(shell, "details-codec-value"), audio));
        verify(isInside(findChild(shell, "details-bit-depth-value"), audio));
        verify(isInside(findChild(shell, "details-file-name-value"), file));
        verify(isInside(findChild(shell, "details-file-path-value"), file));
        verify(isInside(findChild(shell, "details-copy-path"), file));
        verify(isInside(findChild(shell, "details-diagnostics-toggle"), diagnostics));
        const modified = findChild(shell, "details-modified-value");
        compare(modified.Accessible.name, "Modificado em (UTC): " + modified.text);

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_copyingTheDiagnosticsShowsItsFeedback() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        openLocalDetails(shell, "C:/Música/Retornos visíveis.mp3");
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return presenter.hasDetailsDiagnostics;
        });
        let panel = openDetailsPanel(shell);

        const toggle = child(panel, "details-diagnostics-toggle");
        compare(toggle.iconName, "caret-right");
        compare(toggle.text, "Mostrar diagnóstico");
        compare(toggle.Accessible.checked, false);
        toggle.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(toggle.iconName, "caret-down");
        compare(toggle.text, "Ocultar diagnóstico");
        compare(toggle.Accessible.checked, true);

        const pathCopied = child(panel, "details-path-copied");
        const diagnosticsCopied = child(panel, "details-diagnostics-copied");
        verify(!pathCopied.visible && !diagnosticsCopied.visible);
        child(panel, "details-copy-path").Accessible.pressAction();
        verify(pathCopied.visible);

        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        child(panel, "details-copy-diagnostics").Accessible.pressAction();
        compare(testScenarioDriver.clipboardText(), child(panel, "details-diagnostics-value").text); // qmllint disable unqualified
        verify(diagnosticsCopied.visible);
        compare(diagnosticsCopied.text, "Diagnóstico copiado.");
        compare(diagnosticsCopied.tone, AuroraFeedback.Success);
        verify(!pathCopied.visible, "Copying the diagnostics hides the path feedback");
        compare(testScenarioDriver.accessibleAnnouncementCount(), 1); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncement(), "Diagnóstico copiado."); // qmllint disable unqualified
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite); // qmllint disable unqualified

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        panel = openDetailsPanel(shell);
        verify(!pathCopied.visible && !diagnosticsCopied.visible, "Reopening the details shows no feedback");

        child(panel, "details-copy-path").Accessible.pressAction();
        verify(pathCopied.visible);
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Outra faixa.mp3"]); // qmllint disable unqualified
        verify(presenter.openAudio());
        tryVerify(function () {
            return !pathCopied.visible;
        }, 5000, "Changing the track hides the feedback");

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    // "Diagnóstico copiado." goes away when the diagnostics collapse and when their text changes, as the path
    // feedback goes away when the path changes.
    function test_diagnosticsCopiedClearsWhenCollapsedOrChanged() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        openLocalDetails(shell, "C:/Música/Retornos visíveis.mp3");
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return presenter.hasDetailsDiagnostics;
        });
        const panel = openDetailsPanel(shell);
        const toggle = child(panel, "details-diagnostics-toggle");
        const copied = child(panel, "details-diagnostics-copied");
        const diagnostics = child(panel, "details-diagnostics-value");
        toggle.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryVerify(function () {
            return diagnostics.visible;
        });
        child(panel, "details-copy-diagnostics").Accessible.pressAction();
        verify(copied.visible);

        // Collapsing hides it, and expanding again does not bring it back.
        toggle.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        tryVerify(function () {
            return !diagnostics.visible;
        });
        verify(!copied.visible, "Collapsing the diagnostics hides their feedback");
        keyClick(Qt.Key_Return);
        tryVerify(function () {
            return diagnostics.visible;
        });
        verify(!copied.visible, "Expanding again shows no old feedback");

        // New diagnostics for the same file (opened again, read again) hide it too.
        child(panel, "details-copy-diagnostics").Accessible.pressAction();
        verify(copied.visible);
        const path = child(panel, "details-file-path-value").text;
        const before = diagnostics.text;
        testScenarioDriver.enqueueLocalSelection(["C:/Música/Retornos visíveis.mp3"]); // qmllint disable unqualified
        verify(presenter.openAudio());
        tryVerify(function () {
            return testScenarioDriver.localLoadCount() === 2; // qmllint disable unqualified
        }, 5000, "The same file is read again");
        testScenarioDriver.publishSanitizedLocalMetadata(false); // qmllint disable unqualified
        tryCompare(diagnostics, "text", "Título foi ajustado para exibição.\nUm valor inválido de Número da faixa foi ignorado.\nUm valor inválido de Ano foi ignorado.");
        verify(diagnostics.text !== before);
        compare(child(panel, "details-file-path-value").text, path);
        verify(panel.opened);
        verify(!copied.visible, "New diagnostics hide the feedback of the old ones");

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    // The flickable that scrolls a text box: the nearest ancestor with a vertical content position.
    function scrollerOf(item) {
        let parent = item.parent;
        while (parent && !(parent.flickableDirection !== undefined && parent.contentY !== undefined))
            parent = parent.parent;
        verify(parent, "missing the flickable of " + item.objectName);
        return parent;
    }
    // The details of a track with a path longer than two lines at the minimum window, opened from the playing track.
    function openLongPathDetails(shell, path) {
        shell.width = 720;
        shell.height = 520;
        openLocalDetails(shell, path);
        testScenarioDriver.publishArtworkLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return testLocalPlayerPresenter.hasDetailsDiagnostics; // qmllint disable unqualified
        });
        const panel = openDetailsPanel(shell);
        verify(waitForPolish(shell));
        return panel;
    }
    // Copying selects the whole text for a moment; the box goes back to its start, so the first lines stay in view.
    function test_copyingThePathKeepsItsStartInView() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        const path = "C:/Música/Lia Campos/Depois da Chuva (edição especial de aniversário, remasterizada)/Disco 1 — Gravações ao vivo no Teatro Municipal/01 Maré de Vidro (versão estendida).mp3";
        const panel = openLongPathDetails(shell, path);

        const pathBox = child(panel, "details-file-path-value");
        compare(pathBox.text, path);
        const scroller = scrollerOf(pathBox);
        verify(scroller.contentHeight > scroller.height, "the path is longer than its two lines");
        compare(scroller.contentY, 0);
        const copyPath = child(panel, "details-copy-path");
        copyPath.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(function () {
            return copyPath.activeFocus;
        });
        keyClick(Qt.Key_Space);
        tryVerify(function () {
            return child(panel, "details-path-copied").visible;
        });
        compare(testScenarioDriver.clipboardText(), path, "the whole path is copied"); // qmllint disable unqualified
        compare(pathBox.selectedText, "");
        compare(scroller.contentY, 0, "the first lines of the path stay in view");
        compare(pathBox.cursorPosition, 0, "the cursor goes back to where it was");

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }
    // The same for the diagnostics. No scenario of the driver fills more than their four lines, so the cursor shows the
    // restore here, and the path above shows the scroll.
    function test_copyingTheDiagnosticsKeepsTheirStartInView() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        const panel = openLongPathDetails(shell, "C:/Música/Diagnóstico copiado.mp3");

        child(panel, "details-diagnostics-toggle").Accessible.pressAction();
        const diagnosticsBox = child(panel, "details-diagnostics-value");
        tryVerify(function () {
            return diagnosticsBox.visible;
        });
        verify(waitForPolish(shell));
        verify(diagnosticsBox.text.length > 0);
        const scroller = scrollerOf(diagnosticsBox);
        compare(scroller.contentY, 0);
        compare(diagnosticsBox.cursorPosition, 0);
        child(panel, "details-copy-diagnostics").Accessible.pressAction();
        compare(testScenarioDriver.clipboardText(), diagnosticsBox.text, "the whole diagnostics are copied"); // qmllint disable unqualified
        compare(diagnosticsBox.selectedText, "");
        compare(scroller.contentY, 0, "the first lines of the diagnostics stay in view");
        compare(diagnosticsBox.cursorPosition, 0, "the cursor goes back to where it was");

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    function test_detailsFitTheMinimumWindow() {
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
        const shell = createTemporaryObject(localShellComponent, null);
        verify(shell);
        shell.width = 720;
        shell.height = 520;
        openLocalDetails(shell, "C:/Música/Uma pasta com nome comprido/Outra pasta com nome mais comprido ainda/Faixa na janela mínima.mp3");
        testScenarioDriver.publishCompleteLocalMetadata(); // qmllint disable unqualified
        tryVerify(function () {
            return testLocalPlayerPresenter.hasDetailsDiagnostics; // qmllint disable unqualified
        });
        const panel = openDetailsPanel(shell);
        const toggle = child(panel, "details-diagnostics-toggle");
        toggle.Accessible.pressAction();
        verify(waitForPolish(shell));

        compare(panel.width, 672);
        verify(panel.height <= 472);
        const box = panel.contentItem.parent.mapToItem(null, 0, 0);
        verify(box.x >= 0 && box.y >= 0, "The dialog starts inside the window");
        verify(box.x + panel.width <= shell.width && box.y + panel.height <= shell.height, "The dialog ends inside the window");

        const track = child(panel, "details-track-card");
        const audio = child(panel, "details-audio-card");
        const twoColumns = track.parent.width >= 560;
        const at = item => item.mapToItem(panel.contentItem, 0, 0);
        if (twoColumns) {
            compare(at(track).y, at(audio).y);
            verify(at(audio).x > at(track).x);
        } else {
            compare(at(track).x, at(audio).x);
            verify(at(audio).y >= at(track).y + track.height);
        }
        for (const name of ["details-track-card", "details-audio-card", "details-file-card", "details-diagnostics-card"]) {
            const card = child(panel, name);
            verify(at(card).x >= 0 && at(card).x + card.width <= panel.width, name + " stays inside the dialog");
        }

        const scroll = child(panel, "track-details-scroll");
        verifyFocusCycle([child(panel, "track-details-close"), child(panel, "details-file-path-value"), child(panel, "details-copy-path"), toggle, child(panel, "details-diagnostics-value"), child(panel, "details-copy-diagnostics")], scroll);

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !panel.visible;
        });
        shell.destroy();
        testScenarioDriver.resetLocalScenario(); // qmllint disable unqualified
    }

    // Every flickable shown under this item: the page, the dialog's body and the lists they hold.
    function scrollers(item, found) {
        if (!item.visible)
            return found;
        if (item.flickableDirection !== undefined && item.contentY !== undefined)
            found.push(item);
        const items = item.children || [];
        for (let index = 0; index < items.length; ++index)
            scrollers(items[index], found);
        return found;
    }
    // Nothing scrolls, and each bar is at rest, not fading in or out.
    function scrollBarsSettled(roots) {
        for (const root of roots) {
            for (const view of scrollers(root, [])) {
                if (view.moving)
                    return false;
                const bar = view.ScrollBar.vertical;
                if (bar && bar.contentItem && bar.contentItem.opacity !== 0 && bar.contentItem.opacity !== 1)
                    return false;
            }
        }
        return true;
    }
    // Captures of the details (slice 11): the Aurora dialog with the cover, a path longer than two lines at 720, the
    // path copied and the diagnostics open; also in high contrast. They are evidence for visual review; no scene plays
    // sound.
    function test_detailsCaptures_data() {
        const rows = [];
        for (const size of [[1440, 900], [720, 520]]) {
            for (const dark of [false, true]) {
                rows.push({
                    tag: "detalhes-" + size[0] + "-" + (dark ? "dark" : "light"),
                    width: size[0],
                    height: size[1],
                    dark: dark,
                    highContrast: false
                });
            }
        }
        rows.push({
            tag: "detalhes-1440-hc",
            width: 1440,
            height: 900,
            dark: false,
            highContrast: true
        });
        return rows;
    }
    function test_detailsCaptures(data) {
        const driver = testScenarioDriver; // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const contract = testProductUiContract; // qmllint disable unqualified
        const savedTheme = presenter.themePreference;
        driver.resetLocalScenario();
        const shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        try {
            shell.width = data.width;
            shell.height = data.height;
            verify(presenter.setThemePreference(data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme) || presenter.themePreference === (data.dark ? PlayerPresenter.DarkTheme : PlayerPresenter.LightTheme));
            driver.setHighContrast(data.highContrast, false);
            tryCompare(contract, "highContrast", data.highContrast);
            if (!data.highContrast)
                tryCompare(contract, "darkTheme", data.dark);
            tryCompare(shell.contentItem, "width", data.width);
            tryCompare(shell.contentItem, "height", data.height);
            const path = "C:/Música/Lia Campos/Depois da Chuva (edição especial de aniversário, remasterizada)/Disco 1 — Gravações ao vivo no Teatro Municipal/01 Maré de Vidro (versão estendida).mp3";
            openLocalDetails(shell, path);
            const plays = driver.localPlayCount();
            driver.publishArtworkLocalMetadata();
            tryVerify(function () {
                return presenter.hasDetailsDiagnostics && String(presenter.currentArtworkSource).length > 0;
            });
            const panel = openDetailsPanel(shell);
            tryCompare(child(panel, "dialog-title"), "text", "Título controlado");
            compare(child(panel, "details-file-path-value").text, path);
            const toggle = child(panel, "details-diagnostics-toggle");
            toggle.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Return);
            compare(toggle.Accessible.checked, true);
            tryVerify(function () {
                return child(panel, "details-diagnostics-value").visible;
            });
            const copyPath = child(panel, "details-copy-path");
            copyPath.forceActiveFocus(Qt.TabFocusReason);
            tryVerify(function () {
                return copyPath.activeFocus;
            });
            keyClick(Qt.Key_Space);
            const copied = child(panel, "details-path-copied");
            tryVerify(function () {
                return copied.visible;
            });
            compare(driver.clipboardText(), path);
            const scroll = child(panel, "track-details-scroll");
            tryVerify(function () {
                return isFullyVisibleInViewport(copyPath, scroll);
            }, 5000, "the focused Copy path is in the dialog's view");
            const roots = [shell.contentItem, panel.contentItem.parent];
            tryVerify(function () {
                return testCase.scrollBarsSettled(roots);
            }, 2000, "the scroll bars stopped fading");
            verify(waitForPolish(shell));
            shell.update();
            verify(waitForRendering(shell.contentItem));
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            const variant = data.highContrast ? "hc" : (data.dark ? "dark" : "light");
            const artifact = driver.artifactPath("aurora-configuracoes-detalhes-" + data.width + "-" + variant + ".png");
            if (artifact.length > 0)
                image.save(artifact);
            compare(driver.localPlayCount(), plays, "the details never ask the player to play");
            keyClick(Qt.Key_Escape);
            tryVerify(function () {
                return !panel.visible;
            });
        } finally {
            presenter.setThemePreference(savedTheme);
            driver.setHighContrast(false, false);
            shell.destroy();
            driver.resetLocalScenario();
        }
    }
}
