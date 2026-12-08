import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraDialogs"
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
    // QtTest nao desce em um Popup: a busca parte do item visual do popup.
    function child(item, name) {
        const isPopup = item && item.contentItem && item.contentItem.parent && item.open !== undefined;
        const root = isPopup ? item.contentItem.parent : item;
        const found = findChild(root, name);
        verify(found, "missing child " + name);
        return found;
    }
    // The same search as child(), for a name that must not exist.
    function noChild(item, name) {
        const isPopup = item && item.contentItem && item.contentItem.parent && item.open !== undefined;
        const root = isPopup ? item.contentItem.parent : item;
        verify(!findChild(root, name), "unexpected child " + name);
    }

    Component {
        id: spyComponent
        SignalSpy {}
    }
    Component {
        id: hostComponent
        Window {
            id: host
            property alias dialog: hosted
            property alias opener: button
            // Holds focus outside the dialog, as another modal would.
            property alias elsewhere: elsewhereItem
            property string controlId: "dialog"
            property int preferredWidth: 480
            property bool tallContent: false
            width: 960
            height: 640
            visible: true
            color: testCase.contract.canvasColor
            AuroraButton {
                id: button
                contract: testCase.contract
                controlId: "open-dialog"
                text: "Abrir"
                x: 20
                y: 20
                onClicked: hosted.open()
            }
            Item {
                id: elsewhereItem
            }
            AuroraDialog {
                id: hosted
                contract: testCase.contract
                controlId: host.controlId
                title: "Detalhes"
                preferredWidth: host.preferredWidth
                Rectangle {
                    objectName: "body-block"
                    implicitWidth: 100
                    implicitHeight: host.tallContent ? 2000 : 40
                    color: testCase.contract.surfaceColor
                }
                actions: [
                    AuroraButton {
                        contract: testCase.contract
                        controlId: "ok"
                        text: "Ok"
                        onClicked: hosted.close()
                    }
                ]
            }
        }
    }
    // A dialog over another, each over a tap area: the window's and the lower dialog's count their taps.
    Component {
        id: pressHostComponent
        Window {
            id: pressHost
            property alias lower: lowerDialog
            property alias upper: upperDialog
            property alias choice: upperChoice
            property alias label: upperLabel
            property alias field: upperField
            property int windowTaps: 0
            property int lowerTaps: 0
            property int lowerHeldTaps: 0
            width: 960
            height: 640
            visible: true
            color: testCase.contract.canvasColor
            Item {
                anchors.fill: parent
                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onTapped: ++pressHost.windowTaps
                }
            }
            AuroraDialog {
                id: lowerDialog
                contract: testCase.contract
                controlId: "lower"
                title: "Embaixo"
                preferredWidth: 800
                // One tap area that waits for the drag threshold and one that holds the press, as a row does.
                Item {
                    objectName: "lower-taps"
                    implicitWidth: 700
                    implicitHeight: 360
                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onTapped: ++pressHost.lowerTaps
                    }
                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: ++pressHost.lowerHeldTaps
                    }
                }
            }
            AuroraDialog {
                id: upperDialog
                contract: testCase.contract
                controlId: "upper"
                title: "Em cima"
                preferredWidth: 400
                Text {
                    id: upperLabel
                    objectName: "upper-label"
                    text: "Formato"
                }
                AuroraTextField {
                    id: upperField
                    contract: testCase.contract
                    controlId: "upper-field"
                    label: "Nome"
                    text: "Texto para selecionar"
                }
                AuroraSegmented {
                    id: upperChoice
                    contract: testCase.contract
                    controlId: "upper-choice"
                    label: "Formato"
                    options: ["Um", "Dois"]
                    currentIndex: -1
                    onActivated: index => currentIndex = index
                }
            }
        }
    }
    // Two dialogs, the inner one opened from a control of the outer, and two controls outside both.
    Component {
        id: stackedHostComponent
        Window {
            property alias outer: outerDialog
            property alias inner: innerDialog
            property alias innerOpener: innerOpenerButton
            property alias first: firstButton
            property alias second: secondButton
            width: 960
            height: 640
            visible: true
            color: testCase.contract.canvasColor
            Row {
                x: 20
                y: 20
                spacing: 10
                AuroraButton {
                    id: firstButton
                    contract: testCase.contract
                    controlId: "first"
                    text: "A"
                }
                AuroraButton {
                    id: secondButton
                    contract: testCase.contract
                    controlId: "second"
                    text: "B"
                }
            }
            AuroraDialog {
                id: outerDialog
                contract: testCase.contract
                controlId: "outer"
                title: "Fora"
                AuroraButton {
                    id: innerOpenerButton
                    contract: testCase.contract
                    controlId: "open-inner"
                    text: "Abrir dentro"
                    onClicked: innerDialog.open()
                }
            }
            AuroraDialog {
                id: innerDialog
                contract: testCase.contract
                controlId: "inner"
                title: "Dentro"
                AuroraButton {
                    contract: testCase.contract
                    controlId: "inner-body"
                    text: "Corpo"
                }
            }
        }
    }
    // A picture or avatar that a dialog shows beside its title.
    Component {
        id: leadingComponent
        Rectangle {
            objectName: "leading-art"
            implicitWidth: 96
            implicitHeight: 96
            color: testCase.contract.accentColor
        }
    }
    Component {
        id: invisibleLeadingComponent
        Item {
            visible: false
            implicitWidth: 96
            implicitHeight: 96
        }
    }
    Component {
        id: confirmHostComponent
        Window {
            id: host
            property alias dialog: hosted
            property string controlId: "confirm"
            property string question: "Pergunta?"
            property string consequence: "Consequencia."
            property string confirmText: "Sim"
            property bool destructive: false
            property bool confirmEnabled: true
            property bool closesOnConfirm: true
            property string errorText: ""
            property string cancelText: ""
            width: 960
            height: 640
            visible: true
            color: testCase.contract.canvasColor
            AuroraConfirmDialog {
                id: hosted
                contract: testCase.contract
                controlId: host.controlId
                question: host.question
                consequence: host.consequence
                confirmText: host.confirmText
                destructive: host.destructive
                confirmEnabled: host.confirmEnabled
                closesOnConfirm: host.closesOnConfirm
                errorText: host.errorText
                Component.onCompleted: {
                    if (host.cancelText.length > 0)
                        cancelText = host.cancelText;
                }
            }
        }
    }

    Component {
        id: formHostComponent
        Window {
            id: formHost
            property alias dialog: formDialog
            property alias first: firstControl
            property alias last: lastControl
            property bool tallContent: false
            width: 720
            height: 520
            visible: true
            color: testCase.contract.canvasColor
            AuroraDialog {
                id: formDialog
                contract: testCase.contract
                controlId: "form"
                title: "Formulário"
                AuroraButton {
                    id: firstControl
                    contract: testCase.contract
                    controlId: "form-first"
                    kind: AuroraButton.Primary
                    text: "Primeiro"
                }
                Rectangle {
                    implicitWidth: 100
                    implicitHeight: formHost.tallContent ? 1200 : 40
                    color: testCase.contract.surfaceColor
                }
                AuroraButton {
                    id: lastControl
                    contract: testCase.contract
                    controlId: "form-last"
                    kind: AuroraButton.Tonal
                    text: "Último"
                }
                actions: [
                    AuroraButton {
                        contract: testCase.contract
                        controlId: "form-ok"
                        text: "Ok"
                        onClicked: formDialog.close()
                    }
                ]
            }
        }
    }
    Component {
        id: nameHostComponent
        Window {
            id: nameHost
            property alias dialog: named
            property alias opener: nameButton
            property bool closesOnAccept: true
            property bool confirmEnabled: true
            property string errorText: ""
            width: 960
            height: 640
            visible: true
            color: testCase.contract.canvasColor
            AuroraButton {
                id: nameButton
                contract: testCase.contract
                controlId: "open-name"
                text: "Abrir"
                x: 20
                y: 20
                onClicked: named.open()
            }
            PlaylistNameDialog {
                id: named
                contract: testCase.contract
                controlId: "named"
                heading: "Nova playlist"
                label: "Nome da playlist"
                advice: "Entra na playlist nova."
                confirmText: "Criar playlist"
                closesOnAccept: nameHost.closesOnAccept
                confirmEnabled: nameHost.confirmEnabled
                errorText: nameHost.errorText
            }
        }
    }
    function openForm(options) {
        const h = createTemporaryObject(formHostComponent, testCase, options || {});
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        return h;
    }

    function openDialog(options) {
        const h = createTemporaryObject(hostComponent, testCase, options || {});
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        return h;
    }
    function openDialogFromButton() {
        const h = createTemporaryObject(hostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.opener.forceActiveFocus();
        verify(h.opener.activeFocus);
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        return h;
    }
    function openConfirm(options) {
        const h = createTemporaryObject(confirmHostComponent, testCase, options || {});
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        return h;
    }

    function openPressHost(stacked) {
        const h = createTemporaryObject(pressHostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        if (stacked) {
            h.lower.open();
            tryVerify(() => h.lower.opened);
        }
        h.upper.open();
        tryVerify(() => h.upper.opened);
        verify(waitForPolish(h.contentItem));
        return h;
    }
    // Left and right clicks on an option, a label and the padding of the upper dialog, each over the tap areas below.
    function clickTheUpperDialog(h, stacked) {
        const option = findChild(h.choice, "upper-choice-1");
        const spots = [[option, option.width / 2, option.height / 2, "an option"], [h.label, 2, h.label.height / 2, "a label"], [h.label, h.label.width + 24, h.label.height / 2, "the padding"]];
        const lowerArea = child(h.lower, "lower-taps");
        for (const [item, x, y, what] of spots) {
            if (stacked)
                verify(lowerArea.contains(item.mapToItem(lowerArea, x, y)), what + " lies over the dialog below");
            mouseClick(item, x, y);
            mouseClick(item, x, y, Qt.RightButton);
            compare(h.lowerTaps, 0, what + ": the dialog below is not tapped");
            compare(h.lowerHeldTaps, 0, what + ": the dialog below does not take the press");
            compare(h.windowTaps, 0, what + ": the window is not tapped");
            verify(h.upper.opened, what + ": the dialog stays open");
        }
        compare(h.choice.currentIndex, 1);
    }
    function test_stackedDialogKeepsItsClicks() {
        clickTheUpperDialog(openPressHost(true), true);
    }
    function test_dialogKeepsItsClicksFromTheWindow() {
        clickTheUpperDialog(openPressHost(false), false);
    }
    // The guard leaves the dialog its own pointer: a drag selects text in a field; the wheel and the bar scroll a tall
    // body.
    function test_dialogKeepsTextSelectionAndScrolling() {
        const h = openPressHost(true);
        const input = h.field.input;
        mouseDrag(input, 4, input.height / 2, input.width - 8, 0);
        verify(input.selectedText.length > 0, "a drag selects the field's text");
        compare(h.lowerHeldTaps + h.lowerTaps + h.windowTaps, 0);
        const tall = openDialog({
            tallContent: true
        });
        const view = child(tall.dialog, "dialog-scroll").contentItem;
        const block = child(tall.dialog, "body-block");
        compare(view.contentY, 0);
        mouseWheel(block, block.width / 2, 200, 0, -120);
        tryVerify(() => view.contentY > 0, 2000, "the wheel over the body scrolls it");
        view.contentY = 0;
        const bar = child(tall.dialog, "dialog-scrollbar");
        mouseDrag(bar, bar.width / 2, 8, 0, 120);
        tryVerify(() => view.contentY > 0, 2000, "dragging the bar scrolls the body");
    }
    function test_controlIdNamesTheDialog() {
        const h = openForm();
        compare(h.dialog.objectName, "form");
    }
    function test_scrimCoversWholeWindow() {
        const h = openDialog();
        const scrim = child(h.Overlay.overlay, "dialog-scrim");
        compare(scrim.width, h.width);
        compare(scrim.height, h.height);
        sameColor(scrim.color, contract.scrimColor, "veu");
    }
    function test_escClosesAndRestoresFocus() {
        const h = openDialogFromButton();
        keyClick(Qt.Key_Escape);
        tryVerify(() => !h.dialog.visible);
        verify(h.opener.activeFocus);
    }
    function test_closeButtonIsNamed() {
        const h = openDialog({
            controlId: "track-details"
        });
        compare(child(h.dialog, "track-details-close").Accessible.name, "Fechar");
    }
    // Today's header: one title line beside the close button, nothing above or below it.
    function verifyPlainHeader(h, context) {
        verify(!child(h.dialog, "dialog-eyebrow").visible, context + ": sobretítulo oculto");
        verify(!child(h.dialog, "dialog-subtitle").visible, context + ": subtítulo oculto");
        const title = child(h.dialog, "dialog-title");
        const close = child(h.dialog, "dialog-close");
        compare(title.font.pixelSize, contract.typeSection);
        compare(child(h.dialog, "dialog-header").height, Math.max(20 + title.height + 8, 12 + close.height), context + ": altura do cabeçalho");
        compare(title.mapToItem(h.dialog.contentItem, 0, 0).x, h.dialog.margin, context + ": título na margem");
    }
    function test_dialogWithoutLeadingReservesNoSpace() {
        const plain = openDialog();
        const plainTitle = child(plain.dialog, "dialog-title");
        const edge = plainTitle.mapToItem(plain.dialog.contentItem, 0, 0).x;
        compare(edge, plain.dialog.margin, "title on the padding edge");
        plain.dialog.close();
        tryVerify(() => !plain.dialog.visible);

        const h = createTemporaryObject(hostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        const ghost = createTemporaryObject(invisibleLeadingComponent, testCase);
        verify(ghost);
        h.dialog.headerLeading = [ghost];
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        const title = child(h.dialog, "dialog-title");
        compare(title.mapToItem(h.dialog.contentItem, 0, 0).x, edge, "an invisible leading item reserves nothing");
    }
    function test_dialogHeaderCarriesEyebrowSubtitleAndLeadingItem() {
        const plain = openDialog();
        compare(plain.dialog.titleSize, contract.typeSection);
        verifyPlainHeader(plain, "sem cabeçalho novo");
        plain.dialog.close();
        tryVerify(() => !plain.dialog.visible);

        const h = createTemporaryObject(hostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        const art = createTemporaryObject(leadingComponent, testCase);
        verify(art);
        h.dialog.eyebrow = "Primeiro uso";
        h.dialog.subtitle = "Escolha como os outros veem você na sala de escuta e nas filas.";
        h.dialog.titleSize = contract.typeHeading;
        h.dialog.headerLeading = [art];
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        const eyebrow = child(h.dialog, "dialog-eyebrow");
        const title = child(h.dialog, "dialog-title");
        const subtitle = child(h.dialog, "dialog-subtitle");
        verify(eyebrow.visible);
        compare(eyebrow.text, "Primeiro uso");
        compare(eyebrow.font.pixelSize, contract.typeEyebrow);
        sameColor(eyebrow.color, contract.accentColor, "sobretítulo");
        verify(subtitle.visible);
        compare(subtitle.text, "Escolha como os outros veem você na sala de escuta e nas filas.");
        compare(subtitle.font.pixelSize, contract.typeBody);
        compare(subtitle.font.family, contract.bodyFontFamily);
        compare(subtitle.wrapMode, Text.Wrap);
        sameColor(subtitle.color, contract.textSecondaryColor, "subtítulo");
        compare(title.font.pixelSize, contract.typeHeading);
        compare(title.font.family, contract.headingFontFamily);
        // Eyebrow, title and subtitle stack in reading order.
        verify(eyebrow.mapToItem(title, 0, 0).y + eyebrow.height <= 0, "sobretítulo acima do título");
        verify(subtitle.mapToItem(title, 0, 0).y >= title.height, "subtítulo abaixo do título");
        // The leading item sits left of the text block, top-aligned with it, and above the body.
        compare(art.width, 96);
        compare(art.height, 96);
        verify(art.mapToItem(title, art.width, 0).x <= 0, "item à esquerda do título");
        compare(art.mapToItem(eyebrow, 0, 0).y, 0, "item alinhado ao topo do bloco de título");
        verify(art.mapToItem(h.dialog.contentItem, 0, 0).x >= h.dialog.margin, "item dentro da margem");
        const body = child(h.dialog, "body-block");
        verify(body.mapToItem(art, 0, 0).y >= art.height, "item acima do corpo");
        verify(body.mapToItem(subtitle, 0, 0).y >= subtitle.height, "subtítulo acima do corpo");

        // Cleared again, the header is today's.
        h.dialog.eyebrow = "";
        h.dialog.subtitle = "";
        h.dialog.titleSize = contract.typeSection;
        h.dialog.headerLeading = [];
        waitForPolish(h.dialog.contentItem);
        verifyPlainHeader(h, "limpo de novo");
    }
    function test_dialogNamesItsCloseAndScrollAndCapsItsHeight() {
        // The close and scroll names differ from what the controlId would give, as in the track details.
        const h = createTemporaryObject(hostComponent, testCase, {
            controlId: "x-panel",
            tallContent: true
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.closeObjectName = "x-close";
        h.dialog.closeText = "Fechar os detalhes";
        h.dialog.scrollObjectName = "x-scroll";
        h.dialog.maximumHeight = 300;
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        const close = child(h.dialog, "x-close");
        compare(close.Accessible.id, "x-close");
        compare(close.Accessible.name, "Fechar os detalhes");
        verify(h.dialog.closeItem === close, "o × é alcançável por closeItem");
        noChild(h.dialog, "x-panel-close");
        const scroll = child(h.dialog, "x-scroll");
        noChild(h.dialog, "dialog-scroll");
        compare(h.dialog.height, 300);
        verify(scroll.contentHeight > scroll.availableHeight, "corpo alto rola");
        const bar = child(h.dialog, "dialog-scrollbar");
        verify(bar === scroll.ScrollBar.vertical, "barra vertical da rolagem do corpo");
        compare(bar.contract, contract);
        compare(bar.activeFocusOnTab, false);
        compare(scroll.ScrollBar.horizontal.policy, ScrollBar.AlwaysOff);
        verify(bar.size < 1);
        const view = scroll.contentItem;
        compare(view.contentY, 0);
        bar.increase();
        tryVerify(() => view.contentY > 0, 1000, "a barra rola o corpo");
        // Without a cap, the dialog grows to the window as today.
        const tall = createTemporaryObject(hostComponent, testCase, {
            tallContent: true
        });
        verify(tall);
        verify(waitForRendering(tall.contentItem));
        tall.dialog.open();
        tryVerify(() => tall.dialog.opened);
        compare(tall.dialog.maximumHeight, Infinity);
        compare(tall.dialog.height, 640 - 48);
        verify(child(tall.dialog, "dialog-scroll"));
        compare(child(tall.dialog, "dialog-close").Accessible.name, "Fechar");
    }
    // The close button is reachable from a derived dialog, which may also restore focus on its own.
    function test_dialogCanLeaveFocusRestorationToItsOwner() {
        const h = openDialogFromButton();
        verify(h.dialog.restoresFocus);
        verify(h.dialog.closeItem === child(h.dialog, "dialog-close"));
        h.dialog.close();
        tryVerify(() => !h.dialog.visible);
        verify(h.opener.activeFocus, "o padrão devolve o foco a quem abriu");

        // Focus has already left the dialog when it closes, as when another modal takes it: Qt gives nothing
        // back then, so only the dialog's own restoration moves it.
        function closeWithFocusElsewhere() {
            h.opener.forceActiveFocus();
            verify(h.opener.activeFocus);
            h.dialog.open();
            tryVerify(() => h.dialog.opened);
            tryVerify(() => h.dialog.closeItem.activeFocus);
            h.elsewhere.forceActiveFocus();
            verify(h.elsewhere.activeFocus);
            h.dialog.close();
            tryVerify(() => !h.dialog.visible);
        }
        closeWithFocusElsewhere();
        verify(h.opener.activeFocus, "com o padrão, o diálogo devolve o foco");
        h.dialog.restoresFocus = false;
        closeWithFocusElsewhere();
        verify(!h.opener.activeFocus, "sem restoresFocus, fechar não devolve o foco");
        verify(h.elsewhere.activeFocus, "o foco fica onde estava");
    }
    // A dialog gives the focus back once: after its focus went home and moved on, closing it again, or closing a
    // dialog that was stacked on it, leaves the focus where the user put it.
    function test_restoredFocusIsNotRestoredTwice() {
        const h = createTemporaryObject(stackedHostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));

        h.first.forceActiveFocus();
        h.outer.open();
        tryVerify(() => h.outer.opened);
        h.outer.close();
        tryVerify(() => !h.outer.visible);
        verify(h.first.activeFocus, "o foco volta a quem abriu");
        compare(h.outer.previousFocus, null);
        h.second.forceActiveFocus();
        h.outer.close();
        verify(h.second.activeFocus, "fechar de novo não devolve o foco outra vez");

        h.first.forceActiveFocus();
        h.outer.open();
        tryVerify(() => h.outer.opened);
        h.innerOpener.forceActiveFocus();
        h.inner.open();
        tryVerify(() => h.inner.opened);
        h.inner.close();
        tryVerify(() => !h.inner.visible);
        verify(h.innerOpener.activeFocus, "o diálogo de dentro devolve o foco ao de fora");
        h.outer.close();
        tryVerify(() => !h.outer.visible);
        verify(h.first.activeFocus, "o de fora devolve o foco a quem o abriu");
        compare(h.inner.previousFocus, null);
        compare(h.outer.previousFocus, null);
        h.second.forceActiveFocus();
        h.inner.close();
        h.outer.close();
        verify(h.second.activeFocus, "fechar os empilhados de novo deixa o foco onde está");
    }
    function test_confirmOpensOnCancelAndConfirms() {
        const h = openConfirm({
            controlId: "kick",
            question: "Expulsar Ana?",
            consequence: "Ana sai da sala agora.",
            confirmText: "Expulsar",
            destructive: true
        });
        tryVerify(() => child(h.dialog, "kick-cancel").activeFocus);
        compare(child(h.dialog, "kick-confirm").kind, AuroraButton.DangerFilled);
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "confirmed"
        });
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        tryVerify(() => !h.dialog.visible);
    }
    function test_titleUsesHeadingFont() {
        const h = openDialog();
        compare(child(h.dialog, "dialog-title").font.family, contract.headingFontFamily);
    }
    function test_themeChangeWhileOpen() {
        const h = openDialog();
        driver.setSystemAppearance(true, false);
        sameColor(h.dialog.background.color, contract.surfaceRaisedColor, "fundo depois da troca");
    }
    function test_dialogMotionFollowsContract() {
        driver.setSystemAppearance(false, true);
        const h = openDialog();
        compare(h.dialog.enter.animations[0].duration, 0);
    }
    function test_dialogFitsMinimumWindow() {
        const h = createTemporaryObject(hostComponent, testCase, {
            width: 720,
            height: 520,
            preferredWidth: 800,
            tallContent: true
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        verify(h.dialog.width <= 720 - 48);
        verify(h.dialog.height <= 520 - 48);
    }

    function test_shortDialogDoesNotScroll() {
        const h = openDialog();
        const sv = child(h.dialog, "dialog-scroll");
        verify(sv.contentHeight <= sv.availableHeight, "conteudo " + sv.contentHeight + " > area " + sv.availableHeight);
    }
    function test_tallDialogScrollsInsideBounds() {
        const h = openForm({
            tallContent: true
        });
        const sv = child(h.dialog, "dialog-scroll");
        verify(sv.contentHeight > sv.availableHeight);
        verify(sv.availableHeight > 0);
        verify(h.dialog.height <= 520 - 48);
        // O Tab leva o controle de baixo, com o anel, para dentro da vista.
        tryVerify(() => h.first.activeFocus);
        verifyInView(sv, h.first, "primeiro ao abrir");
        keyClick(Qt.Key_Tab);
        verify(h.last.activeFocus);
        verifyInView(sv, h.last, "último depois do Tab");
        keyClick(Qt.Key_Backtab);
        verify(h.first.activeFocus);
        verifyInView(sv, h.first, "primeiro de volta");
    }
    function verifyInView(scrollView, control, context) {
        const view = scrollView.contentItem;
        const top = control.mapToItem(view, 0, 0).y;
        const room = contract.focusRingWidth + 2;
        verify(top - room >= 0, context + ": topo " + top + " fora da vista");
        verify(top + control.height + room <= view.height, context + ": base " + (top + control.height) + " além de " + view.height);
    }
    function test_highContrastSurface() {
        driver.setHighContrast(true, true);
        const h = openDialog();
        sameColor(h.dialog.background.color, contract.canvasColor, "fundo em alto contraste");
        compare(h.dialog.background.border.width, 2);
        sameColor(h.dialog.background.border.color, contract.textPrimaryColor, "contorno");
        verify(!child(h.dialog.background, "surface-shadow").visible);
    }

    function test_bodyFocusRingIsNotClipped() {
        const h = openForm();
        h.first.forceActiveFocus(Qt.TabFocusReason);
        verify(h.first.activeFocus);
        const box = h.first.mapToItem(h.contentItem, 0, 0);
        const image = grabImage(h.contentItem);
        const middleX = Math.round(box.x + h.first.width / 2);
        const middleY = Math.round(box.y + h.first.height / 2);
        sameColor(image.pixel(middleX, box.y - 4), contract.focusColor, "anel acima");
        sameColor(image.pixel(box.x - 4, middleY), contract.focusColor, "anel à esquerda");
        sameColor(image.pixel(box.x + h.first.width + 3, middleY), contract.focusColor, "anel à direita");
    }
    function test_openFocusesFirstBodyControl() {
        const h = openForm();
        tryVerify(() => h.first.activeFocus);
    }
    function test_openWithoutBodyControlFocusesClose() {
        const h = openDialog();
        tryVerify(() => child(h.dialog, "dialog-close").activeFocus);
    }
    function test_openingFocusDoesNotPopTheCloseToolTip() {
        const h = openDialog();
        const close = child(h.dialog, "dialog-close");
        tryVerify(() => close.activeFocus);
        verify(!close.visualFocus, "abrir não deve marcar foco visual no fechar");
        wait(700);
        verify(!close.toolTip.visible, "a dica não aparece sozinha ao abrir");
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Backtab);
        verify(close.activeFocus);
        verify(close.visualFocus, "Tab mostra o foco visual");
        tryVerify(() => close.toolTip.visible, 2000);
    }
    function test_tabOrderFollowsHeaderBodyFooter() {
        const h = openForm();
        tryVerify(() => h.first.activeFocus);
        const order = ["form-last", "form-ok", "form-close", "form-first"];
        for (const name of order) {
            keyClick(Qt.Key_Tab);
            verify(child(h.dialog, name).activeFocus, "Tab devia chegar em " + name);
        }
        keyClick(Qt.Key_Backtab);
        verify(child(h.dialog, "form-close").activeFocus, "Shift+Tab devia voltar ao fechar");
    }
    function test_longConfirmQuestionWraps() {
        const question = "Excluir a playlist “Músicas para estudar de madrugada no inverno”?";
        const h = openConfirm({
            question: question,
            consequence: "A playlist sai da biblioteca.",
            confirmText: "Excluir",
            destructive: true
        });
        const title = child(h.dialog, "dialog-title");
        verify(!title.truncated, "pergunta cortada");
        verify(title.lineCount >= 2, "linhas: " + title.lineCount);
        compare(title.Accessible.name, question);
        // O corpo começa abaixo da última linha da pergunta.
        const consequence = child(h.dialog, "confirm-consequence");
        verify(consequence.mapToItem(title, 0, 0).y >= title.height, "consequência sob o título");
    }
    function test_longTitleWrapsBesideClose() {
        const h = openDialog();
        h.dialog.title = "Detalhes da faixa Músicas para estudar de madrugada no inverno e na primavera";
        const title = child(h.dialog, "dialog-title");
        tryVerify(() => title.lineCount >= 2);
        verify(!title.truncated);
        // O fechar continua no alto, alinhado com a primeira linha.
        const close = child(h.dialog, "dialog-close");
        verify(close.mapToItem(title, 0, 0).y < title.font.pixelSize, "fechar fora do alto");
        verify(title.width + close.width <= h.dialog.width, "título invade o fechar");
    }
    function test_confirmConsequenceIsReadWithBodyFont() {
        const h = openConfirm({
            controlId: "kick",
            question: "Expulsar Ana?",
            consequence: "Ana sai da sala agora.",
            confirmText: "Expulsar",
            destructive: true
        });
        compare(child(h.dialog, "confirm-consequence").font.family, contract.bodyFontFamily);
        // O Popup não carrega Accessible: a consequência vai para os dois botões.
        compare(child(h.dialog, "kick-cancel").Accessible.description, "Ana sai da sala agora.");
        compare(child(h.dialog, "kick-confirm").Accessible.description, "Ana sai da sala agora.");
    }
    function test_confirmCanNameItsCancel() {
        const h = openConfirm({
            controlId: "back",
            cancelText: "Voltar"
        });
        const cancel = child(h.dialog, "back-cancel");
        compare(cancel.text, "Voltar");
        compare(cancel.Accessible.name, "Voltar");
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "confirmed"
        });
        keyClick(Qt.Key_Escape);
        tryVerify(() => !h.dialog.visible);
        compare(spy.count, 0);
        const d = openConfirm({
            controlId: "plain"
        });
        compare(child(d.dialog, "plain-cancel").text, "Cancelar");
        compare(child(d.dialog, "plain-cancel").Accessible.name, "Cancelar");
    }
    function test_confirmConsequenceShowsMarkupLiterally() {
        const h = openConfirm({
            controlId: "literal",
            consequence: "<b>x</b>"
        });
        const text = child(h.dialog, "confirm-consequence");
        compare(text.textFormat, Text.PlainText);
        compare(text.text, "<b>x</b>");
    }
    function test_cancelAndEscDoNotConfirm_data() {
        return [
            {
                tag: "Cancelar",
                key: Qt.Key_Return
            },
            {
                tag: "Esc",
                key: Qt.Key_Escape
            }
        ];
    }
    function test_cancelAndEscDoNotConfirm(data) {
        const h = openConfirm({
            controlId: "kick",
            question: "Expulsar Ana?",
            consequence: "Ana sai da sala agora.",
            confirmText: "Expulsar",
            destructive: true
        });
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "confirmed"
        });
        tryVerify(() => child(h.dialog, "kick-cancel").activeFocus);
        keyClick(data.key);
        tryVerify(() => !h.dialog.visible);
        compare(spy.count, 0);
    }
    // Types one character at a time, as a person does; QtTest has no key code for letters outside ASCII, which go in
    // through the field's own input method path.
    function typeText(field, text) {
        for (const letter of text) {
            if (letter.charCodeAt(0) < 128) {
                keyClick(letter);
            } else {
                field.insert(field.cursorPosition, letter);
            }
        }
    }
    function test_playlistNameDialog() {
        const h = createTemporaryObject(nameHostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.opener.forceActiveFocus();
        verify(h.opener.activeFocus);
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        compare(h.dialog.header, null);
        compare(child(h.dialog, "dialog-title").text, "Nova playlist");
        const field = child(h.dialog, "named-name");
        const confirm = child(h.dialog, "named-confirm");
        tryVerify(() => field.activeFocus);
        compare(field.Accessible.name, "Nome da playlist");
        compare(confirm.text, "Criar playlist");
        compare(confirm.kind, AuroraButton.Primary);
        compare(child(h.dialog, "named-cancel").text, "Cancelar");
        // A blank name, or one of spaces only, cannot be created.
        verify(!confirm.enabled);
        typeText(child(h.dialog, "named-name"), "   ");
        verify(!confirm.enabled);
        keyClick(Qt.Key_Return);
        compare(h.dialog.opened, true);
        typeText(child(h.dialog, "named-name"), "Manhãs");
        verify(confirm.enabled);
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "nameAccepted"
        });
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0].trim(), "Manhãs");
        tryVerify(() => !h.dialog.visible);
        verify(h.opener.activeFocus);
    }
    function test_playlistNameDialogEscapeClosesWithoutAnswering() {
        const h = createTemporaryObject(nameHostComponent, testCase);
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.opener.forceActiveFocus();
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        tryVerify(() => child(h.dialog, "named-name").activeFocus);
        typeText(child(h.dialog, "named-name"), "Rock");
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "nameAccepted"
        });
        keyClick(Qt.Key_Escape);
        tryVerify(() => !h.dialog.visible);
        compare(spy.count, 0);
        verify(h.opener.activeFocus);
    }
    function test_confirmCanWaitForTheOwner() {
        const h = openConfirm({
            controlId: "kick",
            closesOnConfirm: false,
            consequence: "Ana sai da sala agora."
        });
        const confirm = child(h.dialog, "kick-confirm");
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "confirmed"
        });
        verify(confirm.enabled);
        verify(!child(h.dialog, "kick-error").visible);
        compare(confirm.Accessible.description, "Ana sai da sala agora.");
        mouseClick(confirm);
        compare(spy.count, 1);
        verify(h.dialog.opened);
        h.errorText = "Não deu.";
        const error = child(h.dialog, "kick-error");
        verify(error.visible);
        compare(child(error, "feedback-text").text, "Não deu.");
        sameColor(child(error, "feedback-text").color, contract.errorColor, "erro");
        compare(child(error, "feedback-icon").iconName, "warning-circle");
        compare(confirm.Accessible.description, "Não deu. Ana sai da sala agora.");
        h.confirmEnabled = false;
        verify(!confirm.enabled);
        mouseClick(confirm);
        compare(spy.count, 1);
        h.dialog.close();
        tryVerify(() => !h.dialog.visible);
    }
    function test_confirmStillClosesByDefault() {
        const h = openConfirm({
            controlId: "kick"
        });
        verify(h.dialog.closesOnConfirm);
        verify(h.dialog.confirmEnabled);
        mouseClick(child(h.dialog, "kick-confirm"));
        tryVerify(() => !h.dialog.visible);
    }
    function test_nameDialogCanWaitAndShowAnError() {
        const h = createTemporaryObject(nameHostComponent, testCase, {
            closesOnAccept: false
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        h.dialog.open();
        tryVerify(() => h.dialog.opened);
        const field = child(h.dialog, "named-name");
        const confirm = child(h.dialog, "named-confirm");
        tryVerify(() => field.activeFocus);
        typeText(field, "Manhãs");
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: h.dialog,
            signalName: "nameAccepted"
        });
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        verify(h.dialog.opened);
        h.errorText = "Nome recusado.";
        const error = child(h.dialog, "named-name-error");
        verify(error.visible);
        compare(error.text, "Nome recusado.");
        sameColor(error.color, contract.errorColor, "erro");
        verify(confirm.enabled);
        h.confirmEnabled = false;
        verify(!confirm.enabled);
        keyClick(Qt.Key_Return);
        compare(spy.count, 1);
        h.dialog.close();
        tryVerify(() => !h.dialog.visible);
    }
}
