import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraSurfaces"
    when: windowShown
    readonly property var contract: testProductUiContract // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified

    function cleanup() {
        driver.setHighContrast(false, false);
        driver.setSystemAppearance(false, false);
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
        id: drawerHeaderHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraDrawerHeader {
                id: hosted
                contract: testCase.contract
                controlId: "queue-drawer"
                closeText: "Fechar fila"
                width: 400
            }
        }
    }
    Component {
        id: noticeHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraNotice {
                id: hosted
                contract: testCase.contract
                controlId: "settings-notice"
                width: 440
            }
        }
    }
    Component {
        id: feedbackHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraFeedback {
                id: hosted
                contract: testCase.contract
            }
        }
    }
    Component {
        id: emptyHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraEmptyState {
                id: hosted
                contract: testCase.contract
                controlId: "queue-empty"
                width: 400
            }
        }
    }
    Component {
        id: iconCircleHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraIconCircle {
                id: hosted
                contract: testCase.contract
                iconName: "queue"
            }
        }
    }
    Component {
        id: floatingNoticeHost
        Window {
            property alias piece: hosted
            property alias before: beforeButton
            property alias after: afterButton
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            Column {
                x: 20
                y: 20
                spacing: 12
                AuroraButton {
                    id: beforeButton
                    contract: testCase.contract
                    controlId: "before-notice"
                    text: "Antes"
                }
                AuroraFloatingNotice {
                    id: hosted
                    contract: testCase.contract
                    controlId: "import-notice"
                    title: "Procurando"
                    text: "Adicionados: 1"
                    busy: true
                    AuroraButton {
                        contract: testCase.contract
                        controlId: "import-notice-cancel"
                        kind: AuroraButton.Quiet
                        text: "Cancelar"
                    }
                }
                AuroraButton {
                    id: afterButton
                    contract: testCase.contract
                    controlId: "after-notice"
                    text: "Depois"
                }
            }
        }
    }
    function open(component, props) {
        const w = createTemporaryObject(component, testCase);
        verify(w);
        waitForRendering(w.contentItem);
        for (const key in props)
            w.piece[key] = props[key];
        // Espera o layout da janela assentar com as propriedades novas antes de usar o mouse.
        verify(waitForPolish(w));
        return w.piece;
    }

    function test_drawerHeaderCloses() {
        const d = open(drawerHeaderHost, {
            eyebrow: "Reprodução",
            title: "Fila",
            subtitle: "12 faixas · 48 min"
        });
        d.closeText = "Fechar fila";
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: d,
            signalName: "closeRequested"
        });
        const close = child(d, "queue-drawer-close");
        compare(close.Accessible.name, "Fechar fila");
        mouseClick(close);
        compare(spy.count, 1);
    }
    function test_noticeTones_data() {
        return [["Warning", AuroraNotice.Warning, "warning", "warningColor"], ["Error", AuroraNotice.Error, "warning-circle", "errorColor"], ["Info", AuroraNotice.Info, "info", "accentColor"]].map(r => ({
                    tag: r[0],
                    tone: r[1],
                    icon: r[2],
                    color: r[3]
                }));
    }
    function test_noticeTones(data) {
        const n = open(noticeHost, {
            tone: data.tone,
            title: "Configurações recuperadas",
            text: "Algumas opções voltaram ao padrão.",
            primaryActionText: "Abrir configurações"
        });
        compare(child(n, "notice-icon").iconName, data.icon);
        sameColor(child(n, "notice-icon").color, contract[data.color], "ícone");
        sameColor(n.background.color, contract.selectionColor, "fundo");
        sameColor(child(n, "notice-text").color, contract.textPrimaryColor, "texto");
        compare(n.Accessible.role, Accessible.AlertMessage);
        verify(child(n, "settings-notice-primary").visible);
        verify(!child(n, "settings-notice-secondary").visible);
    }
    function test_noticeHighContrast() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Texto."
        });
        driver.setHighContrast(true, false);
        sameColor(n.background.color, contract.canvasColor, "fundo");
        compare(n.background.border.width, 2);
    }
    function test_noticeExposesSecondaryButton() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Texto.",
            primaryActionText: "Um",
            secondaryActionText: "Dois"
        });
        verify(n.secondaryButton, "secondaryButton exists");
        compare(n.secondaryButton.text, "Dois");
        compare(n.secondaryButton, child(n, "settings-notice-secondary"));
        verify(n.secondaryButton.enabled);
        n.secondaryButton.enabled = false;
        verify(!n.secondaryButton.enabled, "follows enabled");
        n.secondaryActionText = "";
        verify(!n.secondaryButton.visible, "no text, no button");
    }
    function test_floatingNoticeWithoutActionsHasNoEmptyRow() {
        const n = open(floatingNoticeHost, {});
        const actions = findChild(n, "import-notice-cancel").parent;
        verify(actions.visible, "with an action the row shows");
        const withActions = n.implicitHeight;
        findChild(n, "import-notice-cancel").destroy();
        verify(waitForPolish(n));
        tryVerify(() => actions.children.length === 0);
        verify(!actions.visible, "no actions, no row");
        tryVerify(() => n.implicitHeight < withActions, 1000, "the emptied row takes no height: " + n.implicitHeight + " vs " + withActions);
    }
    function test_noticeActionsEmit() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Texto.",
            primaryActionText: "Um",
            secondaryActionText: "Dois"
        });
        const first = createTemporaryObject(spyComponent, testCase, {
            target: n,
            signalName: "primaryTriggered"
        });
        const second = createTemporaryObject(spyComponent, testCase, {
            target: n,
            signalName: "secondaryTriggered"
        });
        mouseClick(child(n, "settings-notice-primary"));
        mouseClick(child(n, "settings-notice-secondary"));
        compare(first.count, 1);
        compare(second.count, 1);
    }
    function test_iconCircleTakesASize() {
        const plain = open(iconCircleHost, {});
        compare(plain.width, 64);
        compare(plain.height, 64);
        compare(plain.radius, 32);
        compare(child(plain, "empty-icon").size, 28);
        const small = open(iconCircleHost, {
            diameter: 40,
            iconSize: 20
        });
        compare(small.width, 40);
        compare(small.height, 40);
        compare(small.radius, 20);
        compare(child(small, "empty-icon").size, 20);
    }
    function test_noticeIconNameCanBeSet() {
        const n = open(noticeHost, {
            tone: AuroraNotice.Info
        });
        compare(n.iconName, "info");
        compare(child(n, "notice-icon").iconName, "info");
        n.iconName = "lyrics";
        compare(child(n, "notice-icon").iconName, "lyrics");
    }
    function test_noticeShowsMarkupLiterally() {
        const n = open(noticeHost, {
            title: "<b>x</b>",
            text: "<img src=\"http://example.invalid/a.png\">"
        });
        compare(child(n, "notice-title").textFormat, Text.PlainText);
        compare(child(n, "notice-text").textFormat, Text.PlainText);
        compare(child(n, "notice-title").text, "<b>x</b>");
    }
    function test_feedbackShowsMarkupLiterally() {
        const f = open(feedbackHost, {
            text: "<b>x</b>"
        });
        compare(child(f, "feedback-text").textFormat, Text.PlainText);
        compare(child(f, "feedback-text").text, "<b>x</b>");
    }
    function test_feedbackHidesWhenEmpty() {
        const f = open(feedbackHost, {
            text: ""
        });
        verify(!f.visible);
        f.text = "Caminho copiado.";
        verify(f.visible);
        sameColor(child(f, "feedback-icon").color, contract.successColor, "ícone");
        compare(child(f, "feedback-icon").iconName, "check-circle");
    }
    function test_emptyStateActions() {
        const e = open(emptyHost, {
            iconName: "queue",
            title: "A fila está vazia",
            hint: "Adicione arquivos para começar.",
            primaryActionText: "Adicionar arquivos"
        });
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: e,
            signalName: "primaryTriggered"
        });
        mouseClick(child(e, "queue-empty-primary"));
        compare(spy.count, 1);
        verify(!child(e, "queue-empty-secondary").visible);
    }
    // O título e a dica se chamam empty-title e empty-hint; um estado vazio que fica sempre criado ao lado de outro
    // troca os nomes, para que a busca por nome na janela ache o que está na tela.
    function test_emptyStateTitleAndHintNamesCanChange() {
        const e = open(emptyHost, {
            title: "A fila está vazia",
            hint: "Adicione arquivos para começar."
        });
        compare(e.titleObjectName, "empty-title");
        compare(e.hintObjectName, "empty-hint");
        compare(child(e, "empty-title").text, "A fila está vazia");
        compare(child(e, "empty-hint").text, "Adicione arquivos para começar.");
        e.titleObjectName = "queue-empty-title";
        e.hintObjectName = "queue-empty-hint";
        compare(child(e, "queue-empty-title").text, "A fila está vazia");
        compare(child(e, "queue-empty-hint").text, "Adicione arquivos para começar.");
        verify(!findChild(e, "empty-title"));
        verify(!findChild(e, "empty-hint"));
    }
    function test_emptyStateHighContrast() {
        const e = open(emptyHost, {
            iconName: "queue",
            title: "A fila está vazia"
        });
        sameColor(child(e, "empty-icon-circle").color, contract.selectionColor, "círculo normal");
        sameColor(child(e, "empty-icon").color, contract.accentColor, "ícone normal");
        driver.setHighContrast(true, true);
        const circle = child(e, "empty-icon-circle");
        sameColor(circle.color, contract.canvasColor, "círculo");
        compare(circle.border.width, 2);
        sameColor(circle.border.color, contract.textPrimaryColor, "contorno");
        sameColor(child(e, "empty-icon").color, contract.textPrimaryColor, "ícone");
    }
    // O controlId dá nome à raiz da peça, para testes e para o leitor de tela.
    function test_controlIdNamesTheRoot_data() {
        return [
            {
                tag: "cabeçalho",
                host: drawerHeaderHost,
                id: "queue-drawer"
            },
            {
                tag: "aviso",
                host: noticeHost,
                id: "settings-notice"
            },
            {
                tag: "vazio",
                host: emptyHost,
                id: "queue-empty"
            }
        ];
    }
    function test_controlIdNamesTheRoot(data) {
        const piece = open(data.host, {});
        compare(piece.objectName, data.id);
        compare(findChild(piece.parent, data.id), piece);
    }
    function test_noticeCarriesAccessibleId() {
        const n = open(noticeHost, {});
        compare(n.Accessible.id, "settings-notice");
    }
    function test_noticeAccessibleName() {
        const n = open(noticeHost, {
            title: "Configurações recuperadas",
            text: "Algumas opções voltaram ao padrão."
        });
        compare(n.Accessible.name, "Configurações recuperadas. Algumas opções voltaram ao padrão.");
        n.text = "";
        compare(n.Accessible.name, "Configurações recuperadas");
        n.title = "";
        n.text = "Algumas opções voltaram ao padrão.";
        compare(n.Accessible.name, "Algumas opções voltaram ao padrão.");
    }
    function test_noticeMoreOpensFromItsButton() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Texto.",
            primaryActionText: "Um",
            secondaryActionText: "Dois"
        });
        const more = child(n, "settings-notice-more");
        verify(!more.visible);
        verify(!more.activeFocusOnTab);
        n.moreShown = true;
        verify(more.visible);
        verify(more.activeFocusOnTab);
        compare(more.Accessible.name, "Mais ações");
        compare(more.drawnSize, 32);
        const secondary = child(n, "settings-notice-secondary");
        tryVerify(() => xIn(n, more) >= xIn(n, secondary) + secondary.width);
        tryVerify(() => xIn(n, secondary) >= xIn(n, child(n, "settings-notice-primary")) + child(n, "settings-notice-primary").width);
        const opened = createTemporaryObject(spyComponent, testCase, {
            target: n,
            signalName: "moreRequested"
        });
        const p = more.mapToItem(null, more.width / 2, more.height / 2);
        mouseClick(n.Window.window.contentItem, p.x, p.y);
        compare(opened.count, 1);
        compare(opened.signalArguments[0][0], more);
    }
    function test_noticeMoreWorksWithoutOtherActions() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Texto.",
            moreShown: true
        });
        verify(child(n, "settings-notice-more").visible);
    }
    function test_noticeMoreFitsTheMinimumWidth() {
        const n = open(noticeHost, {
            title: "Aviso",
            text: "Um texto longo o bastante para quebrar em várias linhas quando o aviso tem só a largura da janela mínima do aplicativo, sem esconder o botão de mais ações.",
            primaryActionText: "Tentar salvar novamente",
            moreShown: true
        });
        const text = child(n, "notice-text");
        verify(text.lineCount > 1, "o texto não quebrou");
        const more = child(n, "settings-notice-more");
        verify(more.visible);
        verify(xIn(n, more) >= 0);
        verify(xIn(n, more) + more.width <= n.width - n.rightPadding + 0.5, "o ⋯ passa da borda");
        verify(more.height >= 32);
    }
    function test_noticeTextCanStopAtTwoLines() {
        const long = "Um texto longo o bastante para quebrar em várias linhas quando o aviso tem só a largura da janela mínima do aplicativo, e que continua por mais uma frase inteira para passar de duas linhas.";
        const n = open(noticeHost, {
            title: "Aviso",
            text: long
        });
        const text = child(n, "notice-text");
        compare(n.maximumTextLines, 0, "no limit by default");
        verify(text.lineCount > 2, "the sample must need more than two lines");
        verify(!text.truncated);
        n.maximumTextLines = 2;
        verify(waitForPolish(n.Window.window));
        compare(text.lineCount, 2);
        verify(text.truncated, "the second line ends in an ellipsis");
        compare(text.elide, Text.ElideRight);
        verify(n.Accessible.name.includes(long), "the whole text stays in the accessible name");
    }
    function test_floatingNoticeShowsTitleTextBarAndActions() {
        const n = open(floatingNoticeHost, {});
        compare(n.objectName, "import-notice");
        compare(n.Accessible.id, "import-notice");
        compare(n.Accessible.role, Accessible.StaticText);
        compare(n.Accessible.name, "Procurando. Adicionados: 1");
        const title = child(n, "floating-notice-title");
        verify(title.visible);
        compare(title.text, "Procurando");
        compare(title.textFormat, Text.PlainText);
        const text = child(n, "floating-notice-text");
        verify(text.visible);
        compare(text.text, "Adicionados: 1");
        sameColor(text.color, contract.textSecondaryColor, "texto");
        verify(child(n, "import-notice-cancel").visible);
        verify(!child(n, "floating-notice-advice").visible, "o conselho vazio some");
        const bar = child(n, "import-notice-bar");
        verify(bar.visible);
        compare(bar.height, 4);
        compare(bar.Accessible.role, Accessible.ProgressBar);
        compare(bar.Accessible.name, "Procurando");
        compare(n.implicitWidth, 380);
        sameColor(n.background.color, contract.surfaceRaisedColor, "fundo");
        compare(n.background.radius, contract.radiusLarge);
        verify(child(n, "surface-shadow").visible);
        n.advice = "Escolha outra pasta.";
        const advice = child(n, "floating-notice-advice");
        verify(advice.visible);
        sameColor(advice.color, contract.textPrimaryColor, "conselho");
        compare(n.Accessible.name, "Procurando. Adicionados: 1. Escolha outra pasta.");
        n.busy = false;
        verify(!bar.visible, "sem busca, a barra some");
        verify(!bar.running);
    }
    function test_floatingNoticeBarCanTakeAnotherName() {
        const n = open(floatingNoticeHost, {
            barObjectName: "source-import-busy-indicator"
        });
        verify(child(n, "source-import-busy-indicator").visible);
        verify(!findChild(n, "import-notice-bar"));
    }
    function test_floatingNoticeTextsCanTakeOtherNames() {
        const n = open(floatingNoticeHost, {
            textObjectName: "source-import-progress",
            adviceObjectName: "source-import-advice",
            advice: "Escolha outra pasta."
        });
        compare(child(n, "source-import-progress").text, "Adicionados: 1");
        compare(child(n, "source-import-advice").text, "Escolha outra pasta.");
        verify(!findChild(n, "floating-notice-text"));
        verify(!findChild(n, "floating-notice-advice"));
    }
    function test_floatingNoticeActionsStayBesideATitleThatFits() {
        const n = open(floatingNoticeHost, {});
        const title = child(n, "floating-notice-title");
        const cancel = child(n, "import-notice-cancel");
        const bar = child(n, "import-notice-bar");
        verify(!title.truncated);
        verify(!child(n, "floating-notice-bottom-actions").visible);
        const c = cancel.mapToItem(n, 0, 0);
        const t = title.mapToItem(n, 0, 0);
        verify(c.x > t.x + title.width, "the action sits right of the title");
        verify(c.y + cancel.height <= bar.mapToItem(n, 0, 0).y, "the action stays on the first row, above the bar");
    }
    function test_floatingNoticeActionsMoveBelowWhenTheTitleDoesNotFit() {
        const n = open(floatingNoticeHost, {
            title: "Importação concluída com itens ignorados",
            advice: "Escolha outra pasta."
        });
        const title = child(n, "floating-notice-title");
        const cancel = child(n, "import-notice-cancel");
        const advice = child(n, "floating-notice-advice");
        const row = child(n, "floating-notice-bottom-actions");
        verify(row.visible);
        verify(!title.truncated, "the title keeps its whole text");
        verify(title.width >= title.implicitWidth);
        verify(cancel.visible);
        const c = cancel.mapToItem(n, 0, 0);
        const a = advice.mapToItem(n, 0, 0);
        verify(c.y >= a.y + advice.height, "the actions come after the advice");
        compare(c.x + cancel.width, n.width - n.rightPadding, "the actions are right-aligned");
        verify(c.y + cancel.height <= n.height - n.bottomPadding, "the actions stay inside the card");
        // With a short title again, the actions go back beside it.
        n.title = "Procurando";
        tryVerify(() => !row.visible);
        const bar = child(n, "import-notice-bar");
        tryVerify(() => cancel.mapToItem(n, 0, 0).y + cancel.height <= bar.mapToItem(n, 0, 0).y, 5000, "the action goes back to the first row");
    }
    function test_floatingNoticeBarRunsOnlyWhenAsked() {
        const n = open(floatingNoticeHost, {
            running: true
        });
        const bar = child(n, "import-notice-bar");
        const segment = child(bar, "floating-notice-bar-segment");
        const sweep = child(bar, "floating-notice-bar-sweep");
        verify(bar.running);
        verify(sweep.running);
        // Animation.Infinite is -2, but loops reads back any negative count as -1: both mean forever.
        verify(sweep.loops < 0, "the sweep loops forever");
        compare(sweep.duration, 1200);
        compare(segment.width, bar.width * 0.3);
        const start = segment.x;
        tryVerify(() => segment.x !== start, 5000, "o trecho corre");
        n.running = false;
        verify(bar.visible, "parada, a barra continua à vista");
        verify(!bar.running);
        verify(!sweep.running);
        compare(segment.x, 0, "parada, o trecho fica no início");
    }
    function test_floatingNoticeTones_data() {
        return [["Warning", AuroraNotice.Warning, "warningColor", true], ["Error", AuroraNotice.Error, "errorColor", true], ["Info", AuroraNotice.Info, "textSecondaryColor", false]].map(r => ({
                    tag: r[0],
                    tone: r[1],
                    color: r[2],
                    stripe: r[3]
                }));
    }
    function test_floatingNoticeTones(data) {
        const n = open(floatingNoticeHost, {
            tone: data.tone
        });
        const icon = child(n, "floating-notice-icon");
        compare(icon.iconName, "folder-open");
        compare(icon.size, 20);
        sameColor(icon.color, contract[data.color], "ícone");
        const stripe = child(n, "floating-notice-stripe");
        compare(stripe.visible, data.stripe);
        if (data.stripe)
            sameColor(stripe.color, contract[data.color], "traço");
    }
    function test_floatingNoticeHighContrast() {
        const n = open(floatingNoticeHost, {});
        const bar = child(n, "import-notice-bar");
        const segment = child(bar, "floating-notice-bar-segment");
        sameColor(bar.color, contract.dividerColor, "trilho");
        sameColor(segment.color, contract.accentColor, "trecho");
        driver.setHighContrast(true, false);
        sameColor(n.background.color, contract.canvasColor, "fundo");
        compare(n.background.border.width, 2);
        sameColor(n.background.border.color, contract.textPrimaryColor, "borda");
        verify(!child(n, "surface-shadow").visible, "sem sombra");
        sameColor(bar.color, contract.canvasColor, "trilho");
        compare(bar.border.width, 1);
        sameColor(bar.border.color, contract.textPrimaryColor, "contorno do trilho");
        sameColor(segment.color, contract.accentColor, "trecho");
        verify(!Qt.colorEqual(segment.color, bar.color), "o trecho se distingue do trilho");
    }
    function test_floatingNoticeIsNotATabFence() {
        const n = open(floatingNoticeHost, {});
        const w = n.Window.window;
        const inside = child(n, "import-notice-cancel");
        w.before.forceActiveFocus(Qt.TabFocusReason);
        verify(w.before.activeFocus);
        keyClick(Qt.Key_Tab);
        verify(inside.activeFocus, "o Tab entra no botão do aviso");
        keyClick(Qt.Key_Tab);
        verify(w.after.activeFocus, "e sai para o botão seguinte");
        keyClick(Qt.Key_Backtab);
        verify(inside.activeFocus, "o Shift+Tab volta ao aviso");
    }
    function xIn(item, target) {
        return target.mapToItem(item, 0, 0).x;
    }
}
