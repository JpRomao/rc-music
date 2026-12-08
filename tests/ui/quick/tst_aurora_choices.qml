import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraChoices"
    when: windowShown
    readonly property var contract: testProductUiContract // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified
    // A window being closed by a test; it reads null once the window is gone.
    property var closingWindow: null

    function cleanup() {
        driver.setHighContrast(false, false);
        driver.setSystemAppearance(false, false);
    }
    function themes() {
        return [
            {
                tag: "claro",
                dark: false
            },
            {
                tag: "escuro",
                dark: true
            }
        ];
    }
    function sameColor(actual, expected, context) {
        verify(Qt.colorEqual(actual, expected), context + ": " + actual + " != " + expected);
    }
    function child(item, name) {
        const found = findChild(item, name);
        verify(found, "missing child " + name);
        return found;
    }

    Component {
        id: spyComponent
        SignalSpy {}
    }
    Component {
        id: segmentedHostComponent
        Window {
            property var props: ({})
            property alias segmented: hosted
            property alias before: beforeButton
            property alias after: afterButton
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            Row {
                x: 20
                y: 20
                spacing: 10
                AuroraButton {
                    id: beforeButton
                    contract: testCase.contract
                    controlId: "before"
                    text: "Antes"
                }
                AuroraSegmented {
                    id: hosted
                    contract: testCase.contract
                    controlId: "view"
                    label: "Exibição"
                    options: []
                }
                AuroraButton {
                    id: afterButton
                    contract: testCase.contract
                    controlId: "after"
                    text: "Depois"
                }
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: bindingHostComponent
        Window {
            property var props: ({})
            property int external: 0
            property alias segmented: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraSegmented {
                id: hosted
                contract: testCase.contract
                controlId: "view"
                label: "Exibição"
                options: ["Lista", "Capas"]
                onActivated: index => external = index
            }
            Binding {
                target: hosted
                property: "currentIndex"
                value: external
            }
        }
    }
    Component {
        id: switchHostComponent
        Window {
            property var props: ({})
            property alias control: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraSwitch {
                id: hosted
                contract: testCase.contract
                controlId: "minimized"
                label: "Opção"
                x: 20
                y: 20
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: stepperHostComponent
        Window {
            property var props: ({})
            property alias control: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraStepper {
                id: hosted
                contract: testCase.contract
                controlId: "seek-step"
                label: "Valor"
                x: 20
                y: 20
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: stepperRowComponent
        Window {
            property var props: ({})
            property alias control: hosted
            property alias before: beforeButton
            property alias after: afterButton
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            Row {
                x: 20
                y: 20
                spacing: 10
                AuroraButton {
                    id: beforeButton
                    contract: testCase.contract
                    controlId: "before"
                    text: "Antes"
                }
                AuroraStepper {
                    id: hosted
                    contract: testCase.contract
                    controlId: "offset-step"
                    label: "Ajuste"
                    from: -500
                    to: 500
                    stepSize: 10
                }
                AuroraButton {
                    id: afterButton
                    contract: testCase.contract
                    controlId: "after"
                    text: "Depois"
                }
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: checkHostComponent
        Window {
            property var props: ({})
            property alias control: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraCheckBox {
                id: hosted
                contract: testCase.contract
                controlId: "tray-notice"
                x: 20
                y: 20
                width: 240
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }

    Component {
        id: choiceListHostComponent
        Window {
            property var props: ({})
            property alias list: hosted
            property alias before: beforeChoice
            property alias after: afterChoice
            width: 560
            height: 520
            visible: true
            color: testCase.contract.surfaceRaisedColor
            Column {
                x: 20
                y: 20
                width: 480
                spacing: 10
                AuroraButton {
                    id: beforeChoice
                    contract: testCase.contract
                    controlId: "before"
                    text: "Antes"
                }
                AuroraChoiceList {
                    id: hosted
                    contract: testCase.contract
                    controlId: "versions"
                    label: "Versões da letra"
                    width: parent.width
                }
                AuroraButton {
                    id: afterChoice
                    contract: testCase.contract
                    controlId: "after"
                    text: "Depois"
                }
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }

    Component {
        id: plainWindowComponent
        Window {
            width: 560
            height: 400
            visible: true
            color: testCase.contract.surfaceRaisedColor
        }
    }
    Component {
        id: choiceListComponent
        AuroraChoiceList {
            contract: testCase.contract
            controlId: "versions"
            label: "Versões da letra"
            width: 480
        }
    }

    function hostWindow(component, props) {
        const window = createTemporaryObject(component, testCase, {
            props: props || {}
        });
        verify(window);
        verify(waitForRendering(window.contentItem));
        return window;
    }
    function hostSegmented(props) {
        const w = hostWindow(segmentedHostComponent, props);
        return {
            segmented: w.segmented,
            before: w.before,
            after: w.after
        };
    }
    // Eight rows: the first and the third have a menu, the second is the chosen one, with a detail, two chips and a
    // time on the right.
    function choiceRows() {
        const rows = [];
        for (let i = 0; i < 8; ++i) {
            rows.push({
                key: "k" + i,
                title: "Versão " + i,
                detail: "",
                chips: [],
                trailingText: "",
                hasMore: i === 0 || i === 2
            });
        }
        rows[1].title = "Japonês original";
        rows[1].detail = "Original · ja";
        rows[1].trailingText = "3:37";
        rows[1].chips = [
            {
                text: "Sincronizada",
                tone: AuroraChip.Neutral
            },
            {
                text: "duração diferente",
                tone: AuroraChip.Warning
            }
        ];
        return rows;
    }
    function hostChoiceList(props) {
        const all = Object.assign({
            rows: choiceRows(),
            selectedKey: "k1",
            maximumVisibleRows: 5
        }, props || {});
        const w = hostWindow(choiceListHostComponent, all);
        return {
            list: w.list,
            before: w.before,
            after: w.after
        };
    }
    function choiceSpies(list) {
        return {
            chosen: createTemporaryObject(spyComponent, testCase, {
                target: list,
                signalName: "chosen"
            }),
            more: createTemporaryObject(spyComponent, testCase, {
                target: list,
                signalName: "moreRequested"
            })
        };
    }
    function moreOf(row) {
        return findChild(row, "versions-more");
    }

    function test_choiceListIsOneTabStopWithItsRows() {
        const h = hostChoiceList();
        const list = h.list;
        compare(list.objectName, "versions");
        compare(list.Accessible.role, Accessible.List);
        compare(list.Accessible.name, "Versões da letra");
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(list.activeFocus, "Tab entra na lista");
        compare(list.currentIndex, 1, "o cursor começa na marcada");
        keyClick(Qt.Key_Tab);
        verify(h.after.activeFocus, "o próximo Tab sai da lista");
        keyClick(Qt.Key_Backtab);
        verify(list.activeFocus, "Shift+Tab volta à lista");

        const chosenRow = list.rowAt(1);
        verify(chosenRow);
        compare(chosenRow.Accessible.role, Accessible.ListItem);
        verify(chosenRow.Accessible.selectable);
        verify(chosenRow.Accessible.selected, "a marcada é selecionada");
        verify(!list.rowAt(0).Accessible.selected, "a outra não");
        compare(chosenRow.Accessible.name, "Japonês original · Original · ja · 3:37");
        compare(chosenRow.Accessible.description, "Sincronizada · duração diferente");
        compare(list.rowAt(0).Accessible.name, "Versão 0", "as partes vazias somem");
        compare(list.rowAt(0).Accessible.description, "");
        compare(child(chosenRow, "versions-title").text, "Japonês original");
        compare(child(chosenRow, "versions-title").font.family, contract.bodyFontFamily);
        compare(child(chosenRow, "versions-title").font.weight, Font.DemiBold);

        list.enabled = false;
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(h.after.activeFocus, "desabilitada, a lista sai da ordem de Tab");
        list.enabled = true;
        list.rows = [];
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(h.after.activeFocus, "vazia, a lista sai da ordem de Tab");
    }
    function test_choiceListMovesWithoutChoosing() {
        const h = hostChoiceList();
        const list = h.list;
        const spies = choiceSpies(list);
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        compare(list.currentIndex, 1);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 2);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Up);
        compare(list.currentIndex, 0);
        keyClick(Qt.Key_Up);
        compare(list.currentIndex, 0, "o cursor para na primeira");
        keyClick(Qt.Key_End);
        compare(list.currentIndex, 7);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 7, "o cursor para na última");
        keyClick(Qt.Key_Home);
        compare(list.currentIndex, 0);
        compare(spies.chosen.count, 0, "mover não escolhe");
        compare(list.selectedKey, "k1");

        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(spies.chosen.count, 1);
        compare(spies.chosen.signalArguments[0][0], 2);
        compare(spies.chosen.signalArguments[0][1], "k2");
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Enter);
        compare(spies.chosen.count, 2);
        compare(spies.chosen.signalArguments[1][1], "k3");
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Space);
        compare(spies.chosen.count, 3);
        compare(spies.chosen.signalArguments[2][0], 2);
        compare(list.selectedKey, "k1", "a lista não grava a escolha; quem a usa grava");

        h.after.forceActiveFocus(Qt.TabFocusReason);
        mouseClick(list.rowAt(3));
        compare(spies.chosen.count, 4);
        compare(spies.chosen.signalArguments[3][0], 3);
        compare(spies.chosen.signalArguments[3][1], "k3");
        verify(list.activeFocus, "o clique leva o foco à lista");
        compare(list.currentIndex, 3, "o clique leva o cursor à linha");

        list.restoreCursor("k4");
        compare(list.currentIndex, 4);
        list.restoreCursor("sumiu");
        compare(list.currentIndex, 1, "uma chave que não existe leva o cursor à marcada");
        compare(spies.chosen.count, 4);
        compare(spies.more.count, 0);
    }
    function test_choiceListKeepsItsCursorWhenTheRowsChange() {
        const h = hostChoiceList();
        const list = h.list;
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 3);
        const rows = choiceRows();
        rows.unshift({
            key: "new",
            title: "Nova",
            detail: "",
            chips: [],
            trailingText: "",
            hasMore: false
        });
        list.rows = rows;
        compare(list.currentIndex, 4, "o cursor segue a chave da linha");
    }
    // The lyrics binding has one changed signal, sent at every lyric line: the rows arrive again in a new array, equal
    // or with one row changed. The rows update in place and keep the cursor, the ⋯ of the open menu and the scroll
    // position; only a change in the number of rows makes new rows.
    function test_choiceListUpdatesItsRowsInPlace() {
        const h = hostChoiceList();
        const list = h.list;
        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        compare(list.currentIndex, 2);
        keyClick(Qt.Key_Menu);
        list.moreMenuOpen = true;
        const row = list.rowAt(2);
        const more = moreOf(row);
        verify(more && more.visible);
        list.rows = choiceRows();
        verify(list.rowAt(2) === row, "linhas iguais: a linha continua a mesma");
        verify(moreOf(list.rowAt(2)) === more, "linhas iguais: o ⋯ do menu aberto continua o mesmo");
        const renamed = choiceRows();
        renamed[0].title = "Versão renomeada";
        renamed[0].detail = "Tradução · pt";
        list.rows = renamed;
        verify(list.rowAt(2) === row, "outra linha mudou: a linha continua a mesma");
        verify(moreOf(list.rowAt(2)) === more, "outra linha mudou: o ⋯ do menu aberto continua o mesmo");
        verify(more.visible, "o ⋯ do menu aberto continua à vista");
        compare(list.currentIndex, 2, "o cursor fica na linha");
        compare(child(list.rowAt(0), "versions-title").text, "Versão renomeada", "a linha que mudou mostra o texto novo");
        compare(list.rowAt(0).Accessible.name, "Versão renomeada · Tradução · pt");

        // Without the focus and scrolled to the end, the list stays where it is.
        list.moreMenuOpen = false;
        h.after.forceActiveFocus(Qt.TabFocusReason);
        list.contentY = list.contentHeight - list.height;
        const scrolled = list.contentY;
        verify(scrolled > 0);
        const retitled = choiceRows();
        retitled[7].title = "Última renomeada";
        list.rows = retitled;
        compare(list.contentY, scrolled, "a lista não volta ao começo");
        compare(list.currentIndex, 2);
        compare(child(list.rowAt(7), "versions-title").text, "Última renomeada");
        // A new number of rows makes new rows, and the cursor still follows its key.
        list.rows = choiceRows().slice(1);
        compare(list.count, 7);
        compare(list.currentIndex, 1, "o cursor segue a chave depois de uma troca do número de linhas");
        compare(child(list.rowAt(0), "versions-title").text, "Japonês original");
    }
    // The scroll bar shows only when the list scrolls, and then the rows end where it begins: the ⋯ and the text on
    // the right never sit under it.
    function test_choiceListBarShowsOnlyWhenItScrollsAndRowsClearIt() {
        for (const highContrast of [false, true]) {
            driver.setHighContrast(highContrast, false);
            tryCompare(contract, "highContrast", highContrast);
            const short = hostChoiceList({
                rows: choiceRows().slice(0, 3)
            }).list;
            const shortBar = child(short, "versions-scrollbar");
            verify(!shortBar.visible, "sem rolagem, sem barra (alto contraste: " + highContrast + ")");
            compare(short.rowAt(0).width, short.width, "sem barra, a linha ocupa a lista");

            const rows = choiceRows();
            rows[0].trailingText = "3:37";
            const list = hostChoiceList({
                rows: rows
            }).list;
            const bar = child(list, "versions-scrollbar");
            verify(bar.visible, "a lista rola e mostra a barra (alto contraste: " + highContrast + ")");
            const barLeft = bar.mapToItem(list, 0, 0).x;
            verify(barLeft > 0);
            const row = list.rowAt(0);
            const more = moreOf(row);
            verify(more);
            const trailing = child(row, "choice-row-trailing");
            verify(trailing.visible);
            verify(row.mapToItem(list, row.width, 0).x <= barLeft, "a linha acaba antes da barra");
            verify(more.mapToItem(list, more.width, 0).x <= barLeft, "o ⋯ fica à esquerda da barra");
            verify(trailing.mapToItem(list, trailing.width, 0).x <= barLeft, "o texto à direita fica à esquerda da barra");
        }
    }
    function test_rowMoreAndContextMenuDoNotChoose() {
        const h = hostChoiceList();
        const list = h.list;
        const spies = choiceSpies(list);
        verify(!moreOf(list.rowAt(1)), "sem hasMore, a linha não tem ⋯");
        verify(!moreOf(list.rowAt(3)), "sem hasMore, a linha não tem ⋯");
        const thirdMore = moreOf(list.rowAt(2));
        verify(thirdMore, "com hasMore, a linha tem ⋯");
        verify(!thirdMore.visible, "o ⋯ fica oculto fora do hover e do cursor");
        compare(thirdMore.activeFocusOnTab, false);
        compare(thirdMore.iconName, "more");
        compare(thirdMore.text, "Mais ações para Versão 2");
        mouseMove(list.rowAt(2), 20, list.rowAt(2).height / 2);
        tryVerify(() => thirdMore.visible, 1000, "o hover mostra o ⋯");

        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Home);
        const firstMore = moreOf(list.rowAt(0));
        verify(firstMore.visible, "o ⋯ aparece na linha do cursor com foco");
        mouseClick(firstMore);
        compare(spies.more.count, 1);
        compare(spies.more.signalArguments[0][0], 0);
        compare(spies.more.signalArguments[0][1], "k0");
        verify(spies.more.signalArguments[0][2] === firstMore, "o ⋯ é quem abre");
        compare(spies.more.signalArguments[0][3], false);
        compare(spies.chosen.count, 0, "o ⋯ não escolhe");
        verify(list.activeFocus, "o ⋯ não tira o foco da lista");

        list.moreMenuOpen = true;
        list.forceActiveFocus(Qt.TabFocusReason);
        h.after.forceActiveFocus(Qt.TabFocusReason);
        mouseMove(h.after, 5, 5);
        verify(firstMore.visible, "com o menu aberto, o ⋯ dele continua à vista");
        verify(!thirdMore.visible, "o ⋯ das outras linhas some");
        list.moreMenuOpen = false;
        verify(!firstMore.visible);

        mouseClick(list.rowAt(2), 20, list.rowAt(2).height / 2, Qt.RightButton);
        compare(spies.more.count, 2);
        compare(spies.more.signalArguments[1][0], 2);
        compare(spies.more.signalArguments[1][1], "k2");
        verify(spies.more.signalArguments[1][2] === thirdMore);
        compare(spies.more.signalArguments[1][3], false);
        mouseClick(list.rowAt(1), 20, list.rowAt(1).height / 2, Qt.RightButton);
        compare(spies.more.count, 2, "o botão direito numa linha sem hasMore não pede nada");
        compare(spies.chosen.count, 0, "o botão direito não escolhe");

        list.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Home);
        keyClick(Qt.Key_Menu);
        compare(spies.more.count, 3);
        compare(spies.more.signalArguments[2][0], 0);
        compare(spies.more.signalArguments[2][1], "k0");
        verify(spies.more.signalArguments[2][2] === firstMore);
        compare(spies.more.signalArguments[2][3], true);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        compare(spies.more.count, 4);
        compare(spies.more.signalArguments[3][3], true);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Menu);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        compare(spies.more.count, 4, "numa linha sem hasMore, o teclado não pede menu");
        compare(spies.chosen.count, 0);
    }
    // The list goes before its rows when the window it was put in closes; the hover and the focus that leave must not
    // read it.
    function test_choiceListClosesWithItsWindowWhileHoveredAndFocused() {
        const w = createTemporaryObject(plainWindowComponent, testCase);
        verify(w);
        verify(waitForRendering(w.contentItem));
        const list = choiceListComponent.createObject(w.contentItem, {
            rows: choiceRows(),
            selectedKey: "k1"
        });
        verify(list);
        tryVerify(() => list.rowAt(2) !== null);
        list.forceActiveFocus(Qt.TabFocusReason);
        mouseMove(list.rowAt(0), 20, list.rowAt(0).height / 2);
        tryVerify(() => moreOf(list.rowAt(0)).visible);
        closingWindow = w;
        w.destroy();
        tryVerify(() => closingWindow === null, 5000, "a janela fecha sem erro nos bindings das linhas");
    }
    function test_choiceListShowsAtMostItsVisibleRowsAndScrolls() {
        const h = hostChoiceList();
        const list = h.list;
        compare(list.rowAt(0).height, 58);
        compare(list.implicitHeight, 5 * 58 + 4 * list.spacing, "cinco linhas e os espaços");
        compare(list.height, list.implicitHeight);
        compare(list.cacheBuffer, 0);
        verify(findChild(list, "versions-scrollbar"), "a lista rola com a barra acessível");
        const marked = child(list.rowAt(1), "choice-row-background");
        sameColor(marked.color, contract.selectionColor, "fundo da marcada");
        compare(marked.radius, 10);
        const markedRadio = child(list.rowAt(1), "choice-radio");
        compare(markedRadio.width, 18);
        compare(markedRadio.border.width, 2);
        sameColor(markedRadio.border.color, contract.accentColor, "anel da marcada");
        const dot = child(list.rowAt(1), "choice-radio-dot");
        verify(dot.visible);
        compare(dot.width, 8);
        sameColor(dot.color, contract.accentColor, "miolo da marcada");
        verify(!child(list.rowAt(0), "choice-radio-dot").visible, "a outra não tem miolo");
        verify(!Qt.colorEqual(child(list.rowAt(0), "choice-row-background").color, contract.selectionColor), "a outra não tem o fundo da marcada");

        list.forceActiveFocus(Qt.TabFocusReason);
        const ring = findChild(list.rowAt(1), "focus-ring");
        verify(ring && ring.visible, "a linha do cursor tem o anel com a lista focada");
        verify(ring.x >= 0 && ring.y >= 0 && ring.x + ring.width <= list.rowAt(1).width && ring.y + ring.height <= list.rowAt(1).height, "o anel fica dentro da linha");
        verify(!findChild(list.rowAt(0), "focus-ring").visible);
        keyClick(Qt.Key_End);
        const last = list.rowAt(7);
        verify(last, "a última linha existe depois do End");
        verify(last.y >= list.contentY - 0.5 && last.y + last.height <= list.contentY + list.height + 0.5, "a última linha fica à vista");

        const compact = hostChoiceList({
            compact: true
        }).list;
        compare(compact.rowAt(0).height, 46);
        compare(compact.implicitHeight, 5 * 46 + 4 * compact.spacing);
        const short = hostChoiceList({
            rows: choiceRows().slice(0, 2)
        }).list;
        compare(short.implicitHeight, 2 * 58 + short.spacing, "menos linhas que o máximo");
    }
    function hostSwitch(props) {
        return hostWindow(switchHostComponent, props).control;
    }
    function hostStepper(props) {
        return hostWindow(stepperHostComponent, props).control;
    }
    function hostCheck(props) {
        return hostWindow(checkHostComponent, props).control;
    }

    function test_segmentedIsOneTabStop() {
        const h = hostSegmented({
            options: ["Lista", "Capas"],
            currentIndex: 1
        });
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(child(h.segmented, "view-1").activeFocus);
        keyClick(Qt.Key_Tab);
        verify(h.after.activeFocus);
    }
    function test_segmentedWithoutChoiceMarksNothing() {
        const h = hostSegmented({
            options: ["Sincronizada", "Simples"],
            currentIndex: -1
        });
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.segmented,
            signalName: "activated"
        });
        for (let i = 0; i < 2; ++i) {
            const option = child(h.segmented, "view-" + i);
            verify(!option.Accessible.checked, "opção " + i + " sem marca");
            verify(!child(option, "state-mark").visible, "opção " + i + " sem traço");
        }
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(child(h.segmented, "view-0").activeFocus, "Tab entra na primeira opção");
        compare(spy.count, 0);
        compare(h.segmented.currentIndex, -1);
        keyClick(Qt.Key_Space);
        compare(h.segmented.currentIndex, 0);
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0], 0);
        verify(child(h.segmented, "view-0").Accessible.checked);
        keyClick(Qt.Key_Tab);
        verify(h.after.activeFocus, "a chave continua uma parada só");
    }
    function test_segmentedWrapsWithinItsMaximumWidth() {
        const options = ["Até você fechar o aplicativo X", "Até você cancelar este convite"];
        compare(options[0].length, 30);
        compare(options[1].length, 30);
        const h = hostSegmented({
            options: options,
            currentIndex: 0,
            maximumWidth: 240
        });
        const seg = h.segmented;
        verify(seg.width <= 240, "largura " + seg.width);
        const first = child(seg, "view-0");
        const second = child(seg, "view-1");
        compare(first.width, 120);
        compare(second.width, 120);
        compare(first.height, second.height);
        verify(first.height >= contract.controlTargetMinimum, "altura " + first.height);
        for (let i = 0; i < 2; ++i) {
            const option = child(seg, "view-" + i);
            const label = child(option, "segment-label");
            verify(label.lineCount > 1, "linhas " + label.lineCount);
            verify(!label.truncated, "sem elipse");
            verify(label.y >= 0 && label.y + label.height <= option.height, "o texto cabe na opção");
            compare(option.Accessible.name, options[i]);
        }
        const mark = child(first, "state-mark");
        const label = child(first, "segment-label");
        verify(mark.y >= label.y + label.height, "a marca fica abaixo da última linha");
        verify(mark.y + mark.height <= first.height, "a marca cabe na opção");
    }
    // A decisão de quebrar não pode depender da largura que ela mesma produz: trocar o máximo em execução, de
    // estreito para largo e de volta, não pode criar laço de binding nem deixar a opção com outra largura.
    function test_segmentedSwitchesWrappingAtRuntimeWithoutABindingLoop() {
        failOnWarning(/Binding loop/);
        const options = ["Até você fechar o aplicativo X", "Até você cancelar este convite"];
        const natural = hostSegmented({
            options: options,
            currentIndex: 0
        }).segmented;
        const seg = hostSegmented({
            options: options,
            currentIndex: 0,
            maximumWidth: 240
        }).segmented;
        verify(seg.wraps);
        for (const limit of [10000, 240, Infinity, 240]) {
            seg.maximumWidth = limit;
            const wraps = limit < natural.width;
            compare(seg.wraps, wraps, "quebra com máximo " + limit);
            tryCompare(seg, "width", wraps ? 240 : natural.width, 1000, "largura com máximo " + limit);
            for (let i = 0; i < options.length; ++i) {
                const label = child(child(seg, "view-" + i), "segment-label");
                const naturalLabel = child(child(natural, "view-" + i), "segment-label");
                if (wraps)
                    verify(label.lineCount > 1, "linhas com máximo " + limit);
                else
                    compare(label.width, naturalLabel.width, "rótulo com máximo " + limit);
            }
        }
    }
    // The wrap decision may not depend on which option is chosen: the chosen label is bolder, so measuring it as drawn
    // would move the natural width, and the wrap, with the selection.
    function test_segmentedWrapsByWidestOption() {
        const options = ["Até você fechar o aplicativo", "Até você cancelar", "Nunca"];
        const seg = hostSegmented({
            options: options,
            currentIndex: -1
        }).segmented;
        const widths = [];
        for (const index of [-1, 0, 1, 2]) {
            seg.currentIndex = index;
            widths.push(seg.naturalWidth);
        }
        for (const width of widths)
            compare(width, widths[0], "natural width with the choice moved");
        // A limit just under the natural width wraps for every choice, and one just over wraps for none.
        for (const index of [-1, 0, 1, 2]) {
            seg.currentIndex = index;
            seg.maximumWidth = widths[0] - 0.5;
            verify(seg.wraps, "wraps below the natural width, choice " + index);
            seg.maximumWidth = widths[0] + 0.5;
            verify(!seg.wraps, "fits above the natural width, choice " + index);
        }
    }
    function test_segmentedNeverGetsANegativeOrOverflowingWidth() {
        failOnWarning(/Binding loop/);
        const seg = hostSegmented({
            options: ["Extraordinariamente", "Curto"],
            currentIndex: 0,
            maximumWidth: 400
        }).segmented;
        for (const limit of [-20, 0, 10, 60]) {
            seg.maximumWidth = limit;
            verify(waitForPolish(seg));
            verify(seg.width >= 0, "width " + seg.width + " with maximum " + limit);
            for (let i = 0; i < 2; ++i) {
                const option = child(seg, "view-" + i);
                const label = child(option, "segment-label");
                verify(option.width > 0, "option " + i + " width " + option.width + " with maximum " + limit);
                verify(label.width >= 0, "label " + i + " width " + label.width + " with maximum " + limit);
                verify(label.contentWidth <= label.width + 0.5, "a word wider than the option breaks inside it: " + label.contentWidth + " > " + label.width + " with maximum " + limit);
                verify(label.x >= 0 && label.x + label.width <= option.width + 0.5, "the label stays inside option " + i);
            }
        }
    }
    function test_segmentedKeepsItsNaturalWidthBelowTheMaximum() {
        const natural = hostSegmented({
            options: ["Lista", "Capas"],
            currentIndex: 0
        }).segmented;
        const limited = hostSegmented({
            options: ["Lista", "Capas"],
            currentIndex: 0,
            maximumWidth: 400
        }).segmented;
        compare(limited.width, natural.width);
        compare(limited.height, contract.controlTargetMinimum);
        compare(child(child(limited, "view-0"), "segment-label").lineCount, 1);
    }
    function test_segmentFocusRingStaysInsideTheTrack() {
        const h = hostSegmented({
            options: ["Sistema", "Claro", "Escuro"],
            currentIndex: 0
        });
        h.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Right);
        const segment = child(h.segmented, "view-1");
        verify(segment.activeFocus);
        const ring = findChild(segment, "focus-ring");
        verify(ring && ring.visible, "anel visível");
        verify(ring.x >= 0, "x " + ring.x);
        verify(ring.y >= 0, "y " + ring.y);
        verify(ring.x + ring.width <= segment.width, "direita " + (ring.x + ring.width) + " > " + segment.width);
        verify(ring.y + ring.height <= segment.height, "base " + (ring.y + ring.height) + " > " + segment.height);
    }
    function test_segmentedArrowsSelect() {
        const h = hostSegmented({
            options: ["Sistema", "Claro", "Escuro"],
            currentIndex: 0
        });
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.segmented,
            signalName: "activated"
        });
        child(h.segmented, "view-0").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right);
        compare(h.segmented.currentIndex, 1);
        compare(spy.count, 1);
        verify(child(h.segmented, "view-1").activeFocus);
        keyClick(Qt.Key_End);
        compare(h.segmented.currentIndex, 2);
        keyClick(Qt.Key_Right);
        compare(h.segmented.currentIndex, 2);
        keyClick(Qt.Key_Home);
        compare(h.segmented.currentIndex, 0);
    }
    function test_segmentedMarksTheChoice_data() {
        return themes();
    }
    function test_segmentedMarksTheChoice(data) {
        driver.setSystemAppearance(data.dark, false);
        const h = hostSegmented({
            options: ["Lista", "Capas"],
            currentIndex: 0
        });
        const mark = child(child(h.segmented, "view-0"), "state-mark");
        verify(mark.visible);
        compare(mark.height, 3);
        sameColor(mark.color, contract.accentColor, "traço");
        verify(!child(child(h.segmented, "view-1"), "state-mark").visible);
        sameColor(child(child(h.segmented, "view-1"), "segment-label").color, contract.textPrimaryColor, "não escolhida");
        compare(child(h.segmented, "view-0").height, 40);
        compare(child(h.segmented, "view-0").Accessible.checked, true);
    }
    function test_switchStates_data() {
        return themes();
    }
    function test_switchStates(data) {
        driver.setSystemAppearance(data.dark, false);
        const s = hostSwitch({
            label: "Iniciar minimizado"
        });
        compare(child(s, "switch-track").border.width, 2);
        sameColor(child(s, "switch-track").border.color, contract.textSecondaryColor, "trilho desligado");
        sameColor(child(s, "switch-thumb").color, contract.textSecondaryColor, "polegar desligado");
        s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        verify(s.checked);
        compare(s.Accessible.name, "Iniciar minimizado");
        sameColor(child(s, "switch-track").color, contract.accentColor, "trilho ligado");
        sameColor(child(s, "switch-thumb").color, contract.accentTextColor, "polegar ligado");
        verify(s.height >= 40);
    }
    function test_switchDescriptionIsAccessible() {
        const s = hostSwitch({
            label: "Iniciar com o sistema",
            description: "Indisponível nesta instalação"
        });
        compare(s.Accessible.description, "Indisponível nesta instalação");
    }
    function test_pressActionIgnoredWhenDisabled() {
        const s = hostSwitch({
            label: "Opção",
            enabled: false
        });
        s.Accessible.pressAction();
        compare(s.checked, false);
        const c = hostCheck({
            text: "Opção",
            enabled: false
        });
        c.Accessible.pressAction();
        compare(c.checked, false);
    }
    function test_enterAndReturnToggle_data() {
        const rows = [];
        for (const kind of ["interruptor", "caixinha"])
            for (const key of [["Enter", Qt.Key_Enter], ["Return", Qt.Key_Return]])
                rows.push({
                    tag: kind + "-" + key[0],
                    kind: kind,
                    key: key[1]
                });
        return rows;
    }
    function test_enterAndReturnToggle(data) {
        const c = data.kind === "interruptor" ? hostSwitch({
            label: "Opção"
        }) : hostCheck({
            text: "Opção"
        });
        const toggled = createTemporaryObject(spyComponent, testCase, {
            target: c,
            signalName: "toggled"
        });
        c.forceActiveFocus(Qt.TabFocusReason);
        keyClick(data.key);
        compare(c.checked, true);
        compare(toggled.count, 1);
        keyClick(data.key);
        compare(c.checked, false);
        compare(toggled.count, 2);
    }
    function test_switchMotionFollowsContract() {
        driver.setSystemAppearance(false, true);
        const s = hostSwitch({
            label: "Restaurar última sessão"
        });
        s.toggle();
        compare(child(s, "switch-thumb").x, child(s, "switch-thumb").checkedX);
    }
    function test_stepperStepsAndEdits() {
        const st = hostStepper({
            label: "Segundos para avançar",
            from: 1,
            to: 60,
            value: 5,
            suffix: "s"
        });
        compare(st.displayText, "5 s");
        st.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Up);
        compare(st.value, 6);
        st.contentItem.selectAll();
        keyClick(Qt.Key_1);
        keyClick(Qt.Key_2);
        keyClick(Qt.Key_Return);
        compare(st.value, 12);
        st.value = 60;
        keyClick(Qt.Key_Up);
        compare(st.value, 60);
        verify(st.up.indicator.width >= 40 && st.down.indicator.height >= 40);
    }
    // The validator takes a sign, digits and the catalog's own text around them (such as "5 s"), so the hint may only
    // prefer numbers: a restricting hint would keep an input method from typing text the field accepts.
    function test_stepperHintMatchesAcceptedText() {
        const st = hostStepper({
            label: "Segundos para avançar",
            from: 1,
            to: 60,
            value: 5,
            suffix: "s"
        });
        const input = st.contentItem;
        verify(input.validator.regularExpression.test(input.text), "the shown text is accepted: " + input.text);
        verify(input.validator.regularExpression.test("−5 ms"), "a signed number with text is accepted");
        const hints = input.inputMethodHints;
        compare(hints & Qt.ImhDigitsOnly, 0, "digits only would refuse the suffix");
        compare(hints & Qt.ImhFormattedNumbersOnly, 0, "formatted numbers only would refuse the suffix");
        compare(hints & Qt.ImhPreferNumbers, Qt.ImhPreferNumbers, "numbers are preferred");
    }
    // Editable or not, the stepper is one Tab stop: a value that is not typed into keeps its text out of the order.
    function test_stepperIsOneTabStop_data() {
        return [
            {
                tag: "editable",
                editable: true
            },
            {
                tag: "steps only",
                editable: false
            }
        ];
    }
    function test_stepperIsOneTabStop(data) {
        const w = hostWindow(stepperRowComponent, {
            editable: data.editable
        });
        const st = w.control;
        compare(st.editable, data.editable);
        w.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(st.fieldFocused, "the stepper after Antes");
        keyClick(Qt.Key_Up);
        compare(st.value, 10);
        keyClick(Qt.Key_Tab);
        verify(w.after.activeFocus, "Depois after the stepper");
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        verify(st.fieldFocused, "back to the stepper");
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        verify(w.before.activeFocus, "back to Antes");
    }
    function test_stepperFormatsItsValueAndReadsSigns() {
        const st = hostStepper({
            label: "Ajuste",
            from: -500,
            to: 500,
            stepSize: 10,
            value: 0,
            description: "Adianta ou atrasa o som",
            formatValue: v => v > 0 ? "+" + v + " ms" : v < 0 ? "−" + (-v) + " ms" : v + " ms"
        });
        compare(st.Accessible.description, "Adianta ou atrasa o som");
        st.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Up);
        compare(st.value, 10);
        compare(st.displayText, "+10 ms");
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        compare(st.value, -10);
        compare(st.displayText, "−10 ms");
        st.contentItem.text = "−30";
        verify(st.contentItem.acceptableInput, "o validador aceita o sinal de menos");
        keyClick(Qt.Key_Return);
        compare(st.value, -30);
        compare(st.displayText, "−30 ms");
        st.contentItem.selectAll();
        keyClick("+");
        keyClick(Qt.Key_4);
        keyClick(Qt.Key_0);
        compare(st.contentItem.text, "+40");
        keyClick(Qt.Key_Return);
        compare(st.value, 40);
        compare(st.displayText, "+40 ms");
        st.contentItem.text = "-20";
        keyClick(Qt.Key_Return);
        compare(st.value, -20);
    }
    // Clears the field, then types one character at a time, as a person does; letters outside ASCII go in through
    // the field's own insert, which the validator checks the same way.
    function typeInto(field, text) {
        field.selectAll();
        keyClick(Qt.Key_Backspace);
        compare(field.text, "");
        for (const letter of text) {
            if (letter.charCodeAt(0) < 128)
                keyClick(letter);
            else
                field.insert(field.cursorPosition, letter);
        }
    }
    // The text a stepper shows can be typed back: free text around one number, as its own catalog writes it.
    function test_editableStepperAcceptsItsOwnFormattedText() {
        const people = hostStepper({
            label: "Pessoas",
            from: 1,
            to: 10,
            value: 3,
            formatValue: n => "Até " + n + " pessoas além de você"
        });
        compare(people.displayText, "Até 3 pessoas além de você");
        const field = child(people, "stepper-input");
        people.forceActiveFocus(Qt.TabFocusReason);
        typeInto(field, "Até 7 pessoas além de você");
        compare(field.text, "Até 7 pessoas além de você");
        verify(field.acceptableInput, "o validador aceita o texto do próprio passo");
        keyClick(Qt.Key_Return);
        compare(people.value, 7);
        compare(people.displayText, "Até 7 pessoas além de você");

        const offset = hostStepper({
            label: "Ajuste",
            from: -500,
            to: 500,
            stepSize: 10,
            value: 20,
            formatValue: v => v > 0 ? "+" + v + " ms" : v < 0 ? "−" + (-v) + " ms" : v + " ms"
        });
        compare(offset.displayText, "+20 ms");
        const offsetField = child(offset, "stepper-input");
        offset.forceActiveFocus(Qt.TabFocusReason);
        typeInto(offsetField, "−30 ms");
        compare(offsetField.text, "−30 ms");
        verify(offsetField.acceptableInput, "o sinal de menos tipográfico com a unidade");
        keyClick(Qt.Key_Return);
        compare(offset.value, -30);

        const plain = hostStepper({
            from: 1,
            to: 60,
            value: 5
        });
        const plainField = child(plain, "stepper-input");
        plain.forceActiveFocus(Qt.TabFocusReason);
        typeInto(plainField, "12");
        compare(plainField.text, "12");
        verify(plainField.acceptableInput);
        keyClick(Qt.Key_Return);
        compare(plain.value, 12);
        // Two numbers are never one value.
        plainField.text = "1a2";
        verify(!plainField.acceptableInput, "dois números separados não são um valor");
    }
    function test_stepperCenterRestsOnSurface_data() {
        return themes();
    }
    function test_stepperCenterRestsOnSurface(data) {
        driver.setSystemAppearance(data.dark, false);
        const st = hostStepper({
            label: "Valor",
            from: 1,
            to: 60,
            value: 5
        });
        sameColor(child(st, "stepper-center").color, contract.surfaceColor, "centro em repouso");
    }
    function test_stepperShowsFocusRingAroundCenter() {
        const st = hostStepper({
            label: "Valor",
            from: 1,
            to: 60,
            value: 5
        });
        const ring = child(st, "focus-ring");
        verify(!ring.visible);
        st.forceActiveFocus(Qt.TabFocusReason);
        verify(ring.visible);
        const center = child(st, "stepper-center");
        const box = ring.mapToItem(center, 0, 0);
        compare(box.x, -5);
        compare(box.y, -5);
        compare(ring.width, center.width + 10);
        compare(ring.height, center.height + 10);
        sameColor(ring.border.color, contract.focusColor, "anel");
    }
    function test_checkBoxStates() {
        const c = hostCheck({
            text: "Avisar ao fechar para a bandeja nesta sessão"
        });
        sameColor(c.indicator.border.color, contract.textSecondaryColor, "desmarcada");
        c.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        verify(c.checked);
        sameColor(c.indicator.color, contract.accentColor, "marcada");
        verify(c.height >= 40);
    }

    function test_focusRingHasGapOnCheckedControls_data() {
        const rows = [];
        for (const theme of themes()) {
            rows.push({
                tag: "interruptor-" + theme.tag,
                dark: theme.dark,
                kind: "switch"
            });
            rows.push({
                tag: "caixinha-" + theme.tag,
                dark: theme.dark,
                kind: "check"
            });
        }
        return rows;
    }
    function test_focusRingHasGapOnCheckedControls(data) {
        driver.setSystemAppearance(data.dark, false);
        const control = data.kind === "switch" ? hostSwitch({
            label: "Opção",
            checked: true
        }) : hostCheck({
            text: "Opção",
            checked: true
        });
        const mark = data.kind === "switch" ? child(control, "switch-track") : control.indicator;
        control.forceActiveFocus(Qt.TabFocusReason);
        const ring = child(control, "focus-ring");
        verify(ring.visible);
        const box = mark.mapToItem(control.Window.contentItem, 0, 0);
        const image = grabImage(control.Window.contentItem);
        const middle = Math.round(box.y + mark.height / 2);
        sameColor(image.pixel(box.x - 1, middle), contract.canvasColor, "1 px fora é o fundo");
        sameColor(image.pixel(box.x - 3, middle), contract.focusColor, "3 px fora é o anel");
        sameColor(image.pixel(box.x - 4, middle), contract.focusColor, "4 px fora é o anel");
    }

    function test_segmentedFollowsExternalStateThroughBinding() {
        const w = hostWindow(bindingHostComponent, {});
        const seg = w.segmented;
        child(seg, "view-0").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right);
        compare(seg.currentIndex, 1);
        compare(w.external, 1);
        w.external = 0;
        compare(seg.currentIndex, 0);
    }
    function test_segmentedDisabledInHighContrastMarksInDisabledColor() {
        driver.setHighContrast(true, true);
        const h = hostSegmented({
            options: ["Lista", "Capas"],
            currentIndex: 0,
            enabled: false
        });
        sameColor(child(child(h.segmented, "view-0"), "state-mark").color, contract.disabledTextColor, "traço desabilitado");
    }
    function test_switchDisabledCheckedInHighContrastHasNoFill() {
        driver.setHighContrast(true, true);
        const s = hostSwitch({
            label: "Opção",
            checked: true,
            enabled: false
        });
        sameColor(child(s, "switch-track").color, "transparent", "trilho sem preenchimento");
        sameColor(child(s, "switch-track").border.color, contract.disabledTextColor, "contorno");
        sameColor(child(s, "switch-thumb").color, contract.disabledTextColor, "polegar");
        compare(s.opacity, 1);
    }
    function test_checkBoxDisabledCheckedInHighContrastHasNoFill() {
        driver.setHighContrast(true, true);
        const c = hostCheck({
            text: "Opção",
            checked: true,
            enabled: false
        });
        sameColor(c.indicator.color, "transparent", "indicador sem preenchimento");
        sameColor(c.indicator.border.color, contract.disabledTextColor, "contorno");
        sameColor(child(c, "check-icon").color, contract.disabledTextColor, "marca");
    }
    function test_stepperIndicatorsClickAndTextIsInset() {
        const st = hostStepper({
            label: "Valor",
            from: 1,
            to: 60,
            value: 5
        });
        mouseClick(st.up.indicator);
        compare(st.value, 6);
        mouseClick(st.down.indicator);
        mouseClick(st.down.indicator);
        compare(st.value, 4);
        const input = st.contentItem;
        verify(input.x >= st.down.indicator.x + st.down.indicator.width);
        verify(input.x + input.width <= st.up.indicator.x);
    }
}
