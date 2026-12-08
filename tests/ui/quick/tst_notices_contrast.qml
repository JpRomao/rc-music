import QtQuick
import QtTest
import MusicPlayer.M0

// The high contrast captures of the notices (slice 13): the save failure band of the settings on the Home page, and
// the import card searching above the verse line. They live in their own file because a second shell in the process
// of another test aborted a run in slice 11. The scenes are the ones of tst_preference_persistence_notice and
// tst_local_source_drop; they are evidence for visual review, and no scene plays sound or uses the network.
TestCase {
    id: testCase
    name: "NoticesContrast"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter presenter: testLocalPlayerPresenter // qmllint disable unqualified
    property var shell

    Component {
        id: shellComponent
        Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testCase.presenter
        }
    }

    // The lyrics under the page: the verse line is in view, so the card floats above it.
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

    function init() {
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        shell = createTemporaryObject(shellComponent, null);
        verify(shell);
        shell.width = 1440;
        shell.height = 900;
        shell.requestActivate();
        tryVerify(function () {
            return testCase.shell.active;
        });
        tryCompare(shell.contentItem, "width", 1440);
        tryCompare(shell.contentItem, "height", 900);
    }
    function cleanup() {
        driver.setHighContrast(false, false);
        if (shell) {
            driver.cancelDrag(shell);
            shell.destroy();
        }
        shell = null;
        wait(0);
        driver.resetLocalScenario();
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
    function dropFolder(source) {
        const center = shell.contentItem.mapToItem(null, shell.width / 2, shell.height / 2);
        compare(driver.beginUrlDrag(shell, center.x, center.y, [source]), Qt.CopyAction);
        compare(driver.dropDrag(shell, center.x, center.y), Qt.CopyAction);
        tryCompare(presenter, "sourceImportState", PlayerPresenter.Discovering);
    }

    function test_highContrastCaptures_data() {
        return [
            {
                tag: "faixa-1440-hc",
                scene: "faixa"
            },
            {
                tag: "importando-1440-hc",
                scene: "importando"
            }
        ];
    }
    function test_highContrastCaptures(data) {
        const contract = testProductUiContract; // qmllint disable unqualified
        driver.setHighContrast(true, false);
        tryCompare(contract, "highContrast", true);
        if (data.scene === "faixa") {
            driver.enqueueLocalSelection(["C:/Música/Lia Campos/Maré de Vidro.mp3", "C:/Música/Lia Campos/Volta na Areia.mp3"]);
            findChild(shell, "open-audio").Accessible.pressAction();
            tryCompare(presenter, "playbackState", PlayerPresenter.Loading);
            driver.publishNamedLocalMetadata("Maré de Vidro", "Lia Campos", "Depois da Chuva", 246000);
            tryCompare(presenter, "currentTitle", "Maré de Vidro");
        } else {
            // The queue comes from a first import, which ends before the one the capture shows.
            dropFolder("C:/Música/Lia Campos");
            driver.enqueueSourceBatch(["C:/Música/Lia Campos/Maré de Vidro.mp3", "C:/Música/Lia Campos/Volta na Areia.mp3"], 0, 2);
            driver.pollSourceImport();
            tryCompare(findChild(shell, "queue-list"), "count", 2);
            driver.enqueueSourceCompletion(2, 2, 0);
            driver.pollSourceImport();
            tryCompare(presenter, "sourceImportState", PlayerPresenter.Completed);
            verify(presenter.dismissSourceImportStatus());
            shell.lyrics = captureLyrics;
            const panel = findChild(shell, "lyrics-panel");
            tryVerify(function () {
                return panel.lineVisible && findChild(shell, "lyrics-line").visible;
            });
        }
        const plays = driver.localPlayCount();
        const state = presenter.playbackState;

        if (data.scene === "faixa") {
            // The test harness has no persistence warning to raise; the band's input stands in for the presenter's.
            const notice = findChild(shell, "preference-persistence-notice");
            notice.warningScope = PlayerPresenter.PreferencePersistence;
            notice.warning = PlayerPresenter.SaveFailed;
            tryVerify(function () {
                return notice.visible && notice.height > 0;
            });
            compare(findChild(shell, "preference-persistence-notice-primary").text, "Abrir configurações");
            compare(findChild(shell, "preference-persistence-notice-secondary").text, "Tentar salvar novamente");
        } else {
            dropFolder("C:/Música/Discografia");
            const added = [];
            for (let index = 1; index <= 12; ++index)
                added.push("C:/Música/Discografia/Faixa " + index + ".flac");
            driver.enqueueSourceBatch(added, 1, 40);
            driver.pollSourceImport();
            tryCompare(findChild(shell, "source-import-progress"), "text", "Adicionados: 12 · Examinados: 40 · Ignorados: 1");
            const card = findChild(shell, "source-import-status");
            tryVerify(function () {
                return card.visible && card.height > 0;
            });
            verify(findChild(shell, "source-import-busy-indicator").visible);
        }
        mouseMove(shell.contentItem, 1, 450);
        tryVerify(function () {
            return testCase.capturesSettled(testCase.shell.contentItem.parent);
        }, 2000, "the views and scroll bars stopped moving");
        verify(waitForPolish(shell));
        const noticeItem = findChild(shell, data.scene === "faixa" ? "preference-persistence-notice" : "source-import-status");
        const topLeft = noticeItem.mapToItem(shell.contentItem, 0, 0);
        verify(topLeft.x >= 0 && topLeft.y >= 0 && topLeft.x + noticeItem.width <= 1440 && topLeft.y + noticeItem.height <= 900, "the notice is inside the window");
        shell.update();
        verify(waitForRendering(shell.contentItem));
        const image = grabImage(shell.contentItem);
        compare(image.width, 1440);
        compare(image.height, 900);
        const artifact = driver.artifactPath("aurora-avisos-" + data.tag + ".png");
        if (artifact.length > 0)
            image.save(artifact);
        compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
        compare(presenter.playbackState, state, "the captures never start or stop the audio");
        if (presenter.sourceImportActive) {
            driver.enqueueSourceCompletion(40, 12, 1);
            driver.pollSourceImport();
            tryVerify(function () {
                return !testCase.presenter.sourceImportActive;
            });
            verify(presenter.dismissSourceImportStatus());
        }
    }
}
