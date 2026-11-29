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
