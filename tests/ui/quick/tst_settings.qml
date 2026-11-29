import QtQuick
import QtTest
import MusicPlayer.M0

// The Settings page: one content at a time, the Aurora one for the local
// presenter and the frozen fixture dialog for the fixture presenter.
TestCase {
    id: testCase
    name: "AuroraSettings"
    when: windowShown
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    readonly property PlayerPresenter localPresenter: testLocalPlayerPresenter // qmllint disable unqualified
    property var shell

    Component {
        id: localShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testCase.localPresenter
        }
    }
    Component {
        id: fixtureShellComponent
        Main {
            uiContract: testShellUiContract // qmllint disable unqualified
            presenter: testPlayerPresenter // qmllint disable unqualified
        }
    }

    // Counts every item of the window's visual tree with this objectName, from the root item, so the overlay that holds the popups counts too.
    function countInWindow(name) {
        let root = shell.contentItem;
        while (root.parent)
            root = root.parent;
        return countNamed(root, name);
    }
    function countNamed(item, name) {
        if (!item)
            return 0;
        let count = item.objectName === name ? 1 : 0;
        const children = item.children;
        if (children !== undefined) {
            for (let index = 0; index < children.length; ++index)
                count += countNamed(children[index], name);
        }
        return count;
    }
    function openSettings(component) {
        driver.resetLocalScenario();
        shell = createTemporaryObject(component, null);
        verify(shell);
        shell.requestActivate();
        tryCompare(shell, "active", true);
        mouseClick(findChild(shell, "preferences"));
        const panel = findChild(shell, "preferences-panel");
        verify(panel);
        tryCompare(panel, "opened", true);
        return panel;
    }

    function test_onlyOneSettingsContentExists_data() {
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
    function test_onlyOneSettingsContentExists(data) {
        const panel = openSettings(data.fixture ? fixtureShellComponent : localShellComponent);
        compare(panel.embedded, !data.fixture);
        const content = findChild(shell, "preferences-content");
        verify(content, "the page loads its content through preferences-content");
        verify(content.item !== null, "preferences-content has loaded its item");
        compare(panel.content, content.item);
        compare(countInWindow("preferences-general"), 1);
        if (data.fixture)
            verify(findChild(shell, "preferences-close"));
    }
}
