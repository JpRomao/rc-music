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
        id: floatingCardHost
        Window {
            property alias piece: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraFloatingCard {
                id: hosted
                contract: testCase.contract
                x: 40
                y: 40
                width: 240
                height: 120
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
    function test_floatingCardShadowFollowsContrast() {
        const c = open(floatingCardHost, {});
        verify(child(c, "surface-shadow").visible);
        driver.setHighContrast(true, true);
        verify(!child(c, "surface-shadow").visible);
        sameColor(c.background.color, contract.canvasColor, "fundo");
        compare(c.background.border.width, 2);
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
    function xIn(item, target) {
        return target.mapToItem(item, 0, 0).x;
    }
}
