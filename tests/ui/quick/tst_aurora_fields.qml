import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraFields"
    when: windowShown
    readonly property var contract: testProductUiContract // qmllint disable unqualified
    readonly property var driver: testScenarioDriver // qmllint disable unqualified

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
        id: fieldHostComponent
        Window {
            property var props: ({})
            property alias field: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraTextField {
                id: hosted
                contract: testCase.contract
                controlId: "nickname"
                label: "Apelido"
                x: 20
                y: 20
                width: 300
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: selectHostComponent
        Window {
            property var props: ({})
            property alias select: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraSelect {
                id: hosted
                contract: testCase.contract
                controlId: "output"
                label: "Saída de áudio"
                x: 20
                y: 20
                width: 300
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }

    Component {
        id: fieldAfterButtonHostComponent
        Window {
            property alias before: beforeButton
            property alias field: hosted
            width: 480
            height: 320
            visible: true
            color: testCase.contract.canvasColor
            AuroraButton {
                id: beforeButton
                contract: testCase.contract
                controlId: "before"
                text: "Antes"
                x: 20
                y: 20
            }
            AuroraTextField {
                id: hosted
                contract: testCase.contract
                controlId: "nickname"
                label: "Apelido"
                x: 20
                y: 100
                width: 300
            }
        }
    }

    Component {
        id: areaHostComponent
        Window {
            property var props: ({})
            property alias area: hosted
            width: 480
            height: 420
            visible: true
            color: testCase.contract.canvasColor
            AuroraTextArea {
                id: hosted
                contract: testCase.contract
                controlId: "notes"
                label: "Links"
                x: 20
                y: 20
                width: 300
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    Component {
        id: areaBetweenButtonsHostComponent
        Window {
            property alias before: beforeButton
            property alias area: hosted
            property alias after: afterButton
            width: 480
            height: 420
            visible: true
            color: testCase.contract.canvasColor
            AuroraButton {
                id: beforeButton
                contract: testCase.contract
                controlId: "before"
                text: "Antes"
                x: 20
                y: 20
            }
            AuroraTextArea {
                id: hosted
                contract: testCase.contract
                controlId: "notes"
                label: "Links"
                x: 20
                y: 100
                width: 300
            }
            AuroraButton {
                id: afterButton
                contract: testCase.contract
                controlId: "after"
                text: "Depois"
                x: 20
                y: 300
            }
        }
    }

    function hostArea(props) {
        const window = createTemporaryObject(areaHostComponent, testCase, {
            props: props || {}
        });
        verify(window);
        verify(waitForRendering(window.contentItem));
        return window.area;
    }

    function hostField(props) {
        const window = createTemporaryObject(fieldHostComponent, testCase, {
            props: props || {}
        });
        verify(window);
        verify(waitForRendering(window.contentItem));
        return window.field;
    }
    function hostSelect(props) {
        const window = createTemporaryObject(selectHostComponent, testCase, {
            props: props || {}
        });
        verify(window);
        verify(waitForRendering(window.contentItem));
        return window.select;
    }

    function test_fieldHasLineNotBorder_data() {
        return themes();
    }
    function test_fieldHasLineNotBorder(data) {
        driver.setSystemAppearance(data.dark, false);
        const f = hostField({
            label: "Apelido"
        });
        compare(f.input.background.border.width, 0);
        const line = child(f, "field-line");
        compare(line.height, 1);
        sameColor(line.color, contract.textSecondaryColor, "linha");
        f.input.forceActiveFocus(Qt.TabFocusReason);
        compare(line.height, 2);
        sameColor(line.color, contract.focusColor, "linha com foco");
    }
    function test_errorShowsBelowAndColorsLine() {
        const f = hostField({
            label: "Apelido",
            errorText: "Use de 1 a 32 caracteres."
        });
        const error = child(f, "nickname-error");
        verify(error.visible);
        sameColor(error.color, contract.errorColor, "erro");
        sameColor(child(f, "field-line").color, contract.errorColor, "linha");
        compare(f.input.Accessible.description, "Use de 1 a 32 caracteres.");
    }
    function test_leadingIconMakesRoom() {
        const f = hostField({
            label: "Filtrar",
            leadingIconName: "search"
        });
        verify(child(f, "field-icon").visible);
        compare(f.input.leftPadding, 40);
    }
    function test_fieldInHighContrastHasOutline() {
        driver.setHighContrast(true, true);
        const f = hostField({
            label: "Apelido"
        });
        verify(!child(f, "field-line").visible);
        compare(f.input.background.border.width, 2);
    }
    function test_selectOpensAndChoosesWithKeyboard() {
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["Padrão do sistema", "Fones"]
        });
        s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryVerify(() => s.popup.opened);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(s.currentIndex, 1);
        // O menu sai em fade; a linha normal vale com ele fechado.
        tryVerify(() => !s.popup.visible);
        // O foco de teclado continua no campo e mantém a linha de foco; a linha normal vale sem foco.
        s.focus = false;
        verify(!s.activeFocus);
        sameColor(child(s, "field-line").color, contract.textSecondaryColor, "linha");
    }
    function test_selectMarksCurrentOptionAndFocusLine() {
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["Padrão do sistema", "Fones"],
            currentIndex: 1
        });
        compare(child(s, "select-indicator").iconName, "caret-down");
        s.forceActiveFocus(Qt.TabFocusReason);
        compare(child(s, "field-line").height, 2);
        sameColor(child(s, "field-line").color, contract.focusColor, "linha com foco");
        keyClick(Qt.Key_Space);
        tryVerify(() => s.popup.opened);
        const mark = findChild(s.popup.contentItem, "select-current-mark");
        verify(mark, "missing current mark");
        verify(mark.visible);
        sameColor(mark.color, contract.accentColor, "marca da opção atual");
    }
    // Os nomes vêm de fora (uma saída de áudio, um cargo digitado): valor e opções aparecem como estão, nunca como marcação.
    function test_selectShowsNamesAsPlainText() {
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["<b>x</b>", "y"],
            currentIndex: 0
        });
        compare(s.contentItem.text, "<b>x</b>");
        compare(s.contentItem.textFormat, Text.PlainText);
        s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryVerify(() => s.popup.opened);
        const list = s.popup.contentItem;
        tryVerify(() => list.itemAtIndex(0) !== null);
        const label = findChild(list.itemAtIndex(0), "select-option-label");
        verify(label, "a opção tem um texto");
        compare(label.text, "<b>x</b>");
        compare(label.textFormat, Text.PlainText);
        keyClick(Qt.Key_Escape);
        tryVerify(() => !s.popup.visible);
    }

    function test_fieldInputCarriesControlId() {
        const h = createTemporaryObject(fieldHostComponent, testCase);
        verify(h);
        const input = child(h, "nickname");
        compare(input, h.field.input);
        compare(input.Accessible.id, "nickname");
    }
    function test_fieldShowsFocusRing() {
        const f = hostField({
            label: "Apelido"
        });
        const ring = child(f, "focus-ring");
        verify(!ring.visible);
        f.input.forceActiveFocus(Qt.MouseFocusReason);
        verify(ring.visible);
        compare(ring.border.width, contract.focusRingWidth);
        sameColor(ring.border.color, contract.focusColor, "anel");
        const bg = f.input.background;
        const box = ring.mapToItem(bg, 0, 0);
        compare(box.x, -5);
        compare(box.y, -5);
        compare(ring.width, bg.width + 10);
        compare(ring.height, bg.height + 10);
        compare(ring.radius, contract.radiusControl + 5);
        // A linha continua como marca de estado.
        compare(child(f, "field-line").height, 2);
    }
    function test_tabLandsInTextField() {
        const w = createTemporaryObject(fieldAfterButtonHostComponent, testCase);
        verify(w);
        verify(waitForRendering(w.contentItem));
        w.before.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        verify(w.field.input.activeFocus);
        verify(child(w.field, "focus-ring").visible);
    }
    function test_selectShowsFocusRingWithAnyFocus() {
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["Padrão do sistema", "Fones"]
        });
        const ring = child(s, "focus-ring");
        verify(!ring.visible);
        // O mesmo sinal do campo: foco ativo, venha do teclado ou do mouse.
        s.forceActiveFocus(Qt.MouseFocusReason);
        verify(ring.visible);
        compare(child(s, "field-line").height, 2);
        sameColor(child(s, "field-line").color, contract.focusColor, "linha com foco");
        compare(ring.x, -5);
        compare(ring.width, s.width + 10);
        compare(ring.radius, contract.radiusControl + 5);
    }
    function test_selectKeyboardOptionShowsInnerRing() {
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["Padrão do sistema", "Fones", "Caixa"]
        });
        s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        tryVerify(() => s.popup.opened);
        keyClick(Qt.Key_Down);
        compare(s.highlightedIndex, 1);
        const list = s.popup.contentItem;
        tryVerify(() => list.itemAtIndex(1) !== null, 1000, "opção 1 de " + list.count + " em " + list);
        const option = list.itemAtIndex(1);
        const ring = findChild(option, "focus-ring");
        verify(ring, "missing focus-ring");
        verify(ring.visible);
        compare(ring.x, 0);
        compare(ring.width, option.width);
        sameColor(option.background.color, "transparent", "fundo da opção do teclado");
        // Com o mouse, a opção ganha o hoverColor e o anel some.
        const other = list.itemAtIndex(2);
        mouseMove(other, other.width / 2, other.height / 2);
        tryCompare(s, "highlightedIndex", 2);
        sameColor(other.background.color, contract.hoverColor, "fundo com o mouse");
        verify(!findChild(other, "focus-ring").visible);
    }
    function test_selectPopupFadesLikeMenu_data() {
        return [
            {
                tag: "normal",
                reduced: false
            },
            {
                tag: "movimento-reduzido",
                reduced: true
            }
        ];
    }
    function test_selectPopupFadesLikeMenu(data) {
        driver.setSystemAppearance(false, data.reduced);
        const s = hostSelect({
            label: "Saída de áudio",
            model: ["Padrão do sistema", "Fones"]
        });
        s.popup.open();
        tryVerify(() => s.popup.opened);
        verify(s.popup.enter !== null, "sem transição de entrada");
        // As transições do Popup são adiadas: a de saída só existe depois de fechar.
        const fadeIn = s.popup.enter.animations;
        compare(fadeIn[0].property, "opacity");
        compare(fadeIn[0].duration, data.reduced ? 0 : contract.panelTransitionMs);
        s.popup.close();
        tryVerify(() => !s.popup.visible);
        const fadeOut = s.popup.exit.animations;
        compare(fadeOut[0].duration, data.reduced ? 0 : contract.panelTransitionMs);
    }
    function test_selectDescriptionIsAccessible() {
        const s = hostSelect({
            label: "Saída de áudio",
            description: "Vale para a próxima faixa",
            model: ["Padrão do sistema", "Fones"]
        });
        compare(s.Accessible.description, "Vale para a próxima faixa");
        compare(s.Accessible.name, "Saída de áudio");
    }
    function test_largeSearchField() {
        const normal = hostField({
            label: "Buscar"
        });
        compare(normal.input.height, 40);
        compare(normal.input.background.radius, contract.radiusControl);
        const big = hostField({
            label: "Buscar",
            large: true
        });
        compare(big.input.height, 44);
        compare(big.input.height, contract.controlTargetPreferred);
        compare(big.input.background.radius, contract.radiusMedium);
        compare(child(big, "focus-ring").radius, contract.radiusMedium + 5);
    }
    function test_maximumLengthCutsTyping() {
        const f = hostField({
            label: "Buscar",
            maximumLength: 5
        });
        compare(f.maximumLength, 5);
        f.input.forceActiveFocus(Qt.TabFocusReason);
        for (let i = 0; i < 8; ++i)
            keyClick(Qt.Key_A + i);
        compare(f.text, "abcde");
    }
    function test_textAreaIsFilledWithALine_data() {
        return themes();
    }
    function test_textAreaIsFilledWithALine(data) {
        driver.setSystemAppearance(data.dark, false);
        const a = hostArea({
            label: "Links"
        });
        const bg = child(a, "field-background");
        sameColor(bg.color, contract.surfaceColor, "fundo");
        compare(bg.border.width, 0);
        const line = child(a, "field-line");
        compare(line.height, 1);
        sameColor(line.color, contract.textSecondaryColor, "linha");
        const ring = child(a, "focus-ring");
        verify(!ring.visible);
        a.input.forceActiveFocus(Qt.TabFocusReason);
        compare(line.height, 2);
        sameColor(line.color, contract.focusColor, "linha com foco");
        verify(ring.visible);
        compare(ring.border.width, contract.focusRingWidth);
        sameColor(ring.border.color, contract.focusColor, "anel");
    }
    function test_textAreaControlIdAndName() {
        const a = hostArea({
            label: "Links",
            placeholderText: "Um link por linha"
        });
        const input = child(a, "notes");
        compare(input, a.input);
        compare(input.Accessible.id, "notes");
        // The frame draws the field, so high contrast cannot add a second border from the Basic background.
        compare(input.background, null);
        compare(input.Accessible.name, "Links");
        compare(input.placeholderText, "Um link por linha");
        sameColor(input.placeholderTextColor, contract.textSecondaryColor, "placeholder");
    }
    function test_textAreaScrollsLongContent() {
        const a = hostArea({
            label: "Links"
        });
        const before = a.height;
        const frame = child(a, "textarea-frame");
        const frameHeight = frame.height;
        verify(frameHeight > 0);
        const lines = [];
        for (let i = 0; i < 20; ++i)
            lines.push("linha " + i);
        a.input.forceActiveFocus(Qt.TabFocusReason);
        a.text = lines.join("\n");
        a.input.cursorPosition = a.text.length;
        verify(waitForPolish(a));
        compare(a.height, before);
        compare(frame.height, frameHeight);
        verify(a.input.contentHeight > frameHeight);
        verify(frame.contentItem.contentHeight > frame.height, "o conteudo e maior que o quadro");
        tryVerify(() => frame.contentItem.contentY > 0);
        // The ring marks the visible frame, not the height of the text.
        const ring = child(a, "focus-ring");
        verify(ring.visible);
        const box = ring.mapToItem(frame, 0, 0);
        compare(box.x, -5);
        compare(box.y, -5);
        compare(ring.width, frame.width + 10);
        compare(ring.height, frame.height + 10);
        compare(ring.radius, contract.radiusControl + 5);
    }
    function test_textAreaShowsVisibleLines() {
        const a = hostArea({
            label: "Links",
            visibleLines: 6
        });
        const six = child(a, "textarea-frame").height;
        const b = hostArea({
            label: "Links"
        });
        verify(six > child(b, "textarea-frame").height);
    }
    TextEdit {
        id: clipboardSource
        visible: false
    }
    // Puts a known string on the system clipboard through a throwaway editor.
    function putOnClipboard(value) {
        clipboardSource.text = value;
        clipboardSource.selectAll();
        clipboardSource.copy();
    }
    // The same keys on any area: typing, Backspace and Delete mid-text, cut a selected range, then paste.
    function typeEditKeys(a) {
        a.input.forceActiveFocus(Qt.TabFocusReason);
        a.input.cursorPosition = 3;
        keyClick("x");
        keyClick(Qt.Key_Backspace);
        keyClick(Qt.Key_Backspace);
        keyClick(Qt.Key_Delete);
        a.input.select(1, 4);
        keyClick(Qt.Key_X, Qt.ControlModifier);
        putOnClipboard("COLADO");
        keyClick(Qt.Key_V, Qt.ControlModifier);
    }
    function test_readOnlyTextAreaSelectsAndCopiesButNeverEdits() {
        const original = "https://exemplo.test/a";
        const a = hostArea({
            label: "Informações",
            text: original,
            readOnly: true
        });
        compare(a.readOnly, true);
        compare(a.input.readOnly, true);
        verify(a.input.activeFocusOnTab);
        typeEditKeys(a);
        compare(a.text, original);
        // Cut did not even take the selection out of the clipboard.
        a.input.select(0, original.length);
        compare(a.input.selectedText, original);
        putOnClipboard("antes");
        keyClick(Qt.Key_C, Qt.ControlModifier);
        compare(driver.clipboardText(), original);
        compare(a.text, original);
        a.input.cursorPosition = 0;
        keyClick(Qt.Key_A, Qt.ControlModifier);
        compare(a.input.selectedText, original);
        // The same keys change a writable area, so the read-only result above is not a no-op.
        const writable = hostArea({
            label: "Links",
            text: original
        });
        compare(writable.readOnly, false);
        typeEditKeys(writable);
        verify(writable.text !== original, "a área editável muda: " + writable.text);
        verify(writable.text.indexOf("COLADO") >= 0, "colou: " + writable.text);
    }
    function test_textAreaCanWrap() {
        const long = "uma linha muito mais larga do que o campo de trezentos pixels, que só cabe se quebrar";
        const plain = hostArea({
            label: "Links",
            text: long
        });
        compare(plain.wraps, false);
        compare(plain.input.wrapMode, TextEdit.NoWrap);
        compare(plain.input.lineCount, 1);
        const wrapped = hostArea({
            label: "Links",
            text: long,
            wraps: true
        });
        compare(wrapped.input.wrapMode, TextEdit.Wrap);
        tryVerify(() => wrapped.input.lineCount > 1);
        const bar = child(wrapped, "textarea-frame").ScrollBar.horizontal;
        tryVerify(() => !bar.visible || bar.size >= 1);
        verify(wrapped.input.contentWidth <= child(wrapped, "textarea-frame").width);
    }
    function test_tabLeavesTheTextArea() {
        const w = createTemporaryObject(areaBetweenButtonsHostComponent, testCase);
        verify(w);
        verify(waitForRendering(w.contentItem));
        w.area.input.forceActiveFocus(Qt.MouseFocusReason);
        w.area.text = "abc";
        keyClick(Qt.Key_Tab);
        verify(w.after.activeFocus, "Tab goes to the next button");
        compare(w.area.text, "abc");
        w.area.input.forceActiveFocus(Qt.MouseFocusReason);
        keyClick(Qt.Key_Backtab, Qt.ShiftModifier);
        verify(w.before.activeFocus, "Shift+Tab goes to the previous button");
        compare(w.area.text, "abc");
    }
    function test_textAreaHighContrast() {
        driver.setHighContrast(true, true);
        const a = hostArea({
            label: "Links"
        });
        verify(!child(a, "field-line").visible);
        const bg = child(a, "field-background");
        compare(bg.border.width, 2);
        sameColor(bg.border.color, contract.textPrimaryColor, "contorno");
        a.input.forceActiveFocus(Qt.TabFocusReason);
        sameColor(bg.border.color, contract.accentColor, "contorno com foco");
    }
    function test_textAreaFocusRingIsNotClipped() {
        const a = hostArea({
            label: "Links"
        });
        a.input.forceActiveFocus(Qt.TabFocusReason);
        const ring = child(a, "focus-ring");
        verify(ring.visible);
        const content = a.Window.window.contentItem;
        verify(waitForRendering(content));
        // The ring sits outside the frame: its left edge must be painted.
        const p = ring.mapToItem(content, 1.5, ring.height / 2);
        const image = grabImage(content);
        const px = image.pixel(Math.round(p.x), Math.round(p.y));
        sameColor(px, contract.focusColor, "pixel do anel fora do quadro");
    }
    function test_longTextStaysInsideTheFrame_data() {
        return [
            {
                tag: "no-topo",
                toEnd: false
            },
            {
                tag: "no-fim",
                toEnd: true
            }
        ];
    }
    function test_longTextStaysInsideTheFrame(data) {
        const a = hostArea({
            label: "Links"
        });
        const frame = child(a, "textarea-frame");
        const lines = [];
        for (let i = 0; i < 20; ++i)
            lines.push("MMMMMMMMMMMMMMMMMMMM");
        a.text = lines.join("\n");
        a.input.focus = false;
        verify(!a.input.activeFocus);
        const flick = frame.contentItem;
        verify(flick.contentHeight > frame.height);
        flick.contentY = data.toEnd ? flick.contentHeight - flick.height : 0;
        const content = a.Window.window.contentItem;
        verify(waitForRendering(content));
        const image = grabImage(content);
        // The text is really painted inside the frame (guards against a vacuous test).
        let painted = false;
        for (let dx = 12; dx < 120 && !painted; ++dx) {
            for (let dy = 10; dy < frame.height - 10 && !painted; ++dy) {
                const q = frame.mapToItem(content, dx, dy);
                painted = !Qt.colorEqual(image.pixel(Math.round(q.x), Math.round(q.y)), contract.surfaceColor);
            }
        }
        verify(painted, "texto pintado dentro do quadro");
        // At top scroll, overflowing text would appear below the frame, beyond the ring outset.
        if (!data.toEnd) {
            for (const dy of [8, 14, 22]) {
                for (let dx = 14; dx < 120; dx += 6) {
                    const p = frame.mapToItem(content, dx, frame.height + dy);
                    sameColor(image.pixel(Math.round(p.x), Math.round(p.y)), contract.canvasColor, "abaixo do quadro dx=" + dx + " dy=" + dy);
                }
            }
        }
        // At end scroll, overflowing text would appear above the frame.
        for (const dy of [-8, -12, -16]) {
            for (let dx = 14; dx < 120; dx += 6) {
                const p = frame.mapToItem(content, dx, dy);
                sameColor(image.pixel(Math.round(p.x), Math.round(p.y)), contract.canvasColor, "acima do quadro dx=" + dx + " dy=" + dy);
            }
        }
    }
    Component {
        id: fieldLabelHostComponent
        Window {
            property var props: ({})
            property alias label: hosted
            width: 480
            height: 120
            visible: true
            color: testCase.contract.canvasColor
            ColumnLayout {
                width: 300
                AuroraFieldLabel {
                    id: hosted
                    contract: testCase.contract
                    text: "Título"
                }
            }
            Component.onCompleted: {
                for (const key in props)
                    hosted[key] = props[key];
            }
        }
    }
    function hostLabel(props) {
        const window = createTemporaryObject(fieldLabelHostComponent, testCase, {
            props: props || {}
        });
        verify(window);
        verify(waitForRendering(window.contentItem));
        return window.label;
    }
    function test_fieldLabelStyles() {
        const primary = hostLabel({
            secondary: false
        });
        compare(primary.font.pixelSize, contract.typeCaption);
        compare(primary.font.weight, Font.DemiBold);
        sameColor(primary.color, contract.textPrimaryColor, "primário");
        compare(primary.wrapMode, Text.Wrap);
        compare(primary.Accessible.ignored, true);
        const secondary = hostLabel({
            secondary: true
        });
        compare(secondary.font.pixelSize, contract.typeBody);
        compare(secondary.font.weight, Font.Normal);
        sameColor(secondary.color, contract.textSecondaryColor, "secundário");
        compare(secondary.wrapMode, Text.WordWrap);
        compare(secondary.Accessible.ignored, true);
    }
    function test_fieldLabelFollowsHighContrast() {
        driver.setHighContrast(true, true);
        sameColor(hostLabel({
            secondary: false
        }).color, contract.textPrimaryColor, "primário");
        sameColor(hostLabel({
            secondary: true
        }).color, contract.textSecondaryColor, "secundário");
    }
}
