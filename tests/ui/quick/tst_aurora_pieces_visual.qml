import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraPiecesVisual"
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
    function luminance(color) {
        function linear(value) {
            return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }
    function verifyContrast(foreground, background, minimum, context) {
        const first = luminance(foreground);
        const second = luminance(background);
        const ratio = (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05);
        verify(ratio >= minimum, context + ": " + ratio + " < " + minimum);
    }

    function test_piecePairsInBothThemes_data() {
        return themes();
    }
    function test_piecePairsInBothThemes(data) {
        driver.setSystemAppearance(data.dark, false);
        const pairs = [["accentTextColor", "accentColor", 4.5], ["textPrimaryColor", "selectionColor", 4.5], ["errorColor", "selectionColor", 4.5], ["accentTextColor", "errorColor", 4.5], ["accentColor", "selectionColor", 4.5], ["accentColor", "surfaceColor", 4.5], ["textPrimaryColor", "hoverColor", 4.5], ["textPrimaryColor", "surfaceRaisedColor", 4.5], ["textSecondaryColor", "surfaceRaisedColor", 4.5], ["textSecondaryColor", "surfaceColor", 4.5], ["warningColor", "selectionColor", 4.5], ["successColor", "selectionColor", 4.5], ["errorColor", "surfaceRaisedColor", 4.5], ["accentColor", "surfaceRaisedColor", 4.5], ["textSecondaryColor", "canvasColor", 4.5], ["accentColor", "canvasColor", 3], ["focusColor", "selectionColor", 3], ["focusColor", "canvasColor", 3], ["errorColor", "hoverColor", 4.5], ["accentColor", "hoverColor", 4.5], ["successColor", "canvasColor", 4.5], ["successColor", "surfaceColor", 4.5], ["successColor", "surfaceRaisedColor", 4.5], ["warningColor", "canvasColor", 4.5], ["warningColor", "surfaceColor", 4.5], ["warningColor", "surfaceRaisedColor", 4.5], ["errorColor", "canvasColor", 4.5], ["errorColor", "surfaceColor", 4.5], ["focusColor", "surfaceColor", 3], ["focusColor", "surfaceRaisedColor", 3]];
        for (const p of pairs)
            verifyContrast(Qt.color(contract[p[0]]), Qt.color(contract[p[1]]), p[2], data.tag + " " + p[0] + " sobre " + p[1]);
    }

    Component {
        id: galleryHost
        Window {
            id: win
            width: 1100
            height: 1500
            visible: true
            color: testCase.contract.canvasColor
            property alias gallery: gallery
            property alias focusFrame: focusFrame
            property alias focusPrimary: focusPrimary
            property alias focusSnapshot: focusSnapshot
            property alias focusField: focused
            property alias focusSegmented: focusedSegmented

            Flow {
                id: gallery
                objectName: "gallery"
                width: win.width
                spacing: 24

                ColumnLayout {
                    spacing: 12
                    RowLayout {
                        spacing: 8
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-primary"
                            kind: AuroraButton.Primary
                            text: "Principal"
                        }
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-tonal"
                            kind: AuroraButton.Tonal
                            text: "Tonal"
                        }
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-quiet"
                            kind: AuroraButton.Quiet
                            text: "Discreto"
                        }
                        // Só um controle por janela tem o foco: o Principal focado entra
                        // na imagem por uma cópia tirada enquanto ele tinha o foco.
                        Item {
                            id: focusFrame
                            implicitWidth: focusPrimary.implicitWidth + 16
                            implicitHeight: focusPrimary.implicitHeight + 16
                            AuroraButton {
                                id: focusPrimary
                                contract: testCase.contract
                                controlId: "g-primary-focus"
                                kind: AuroraButton.Primary
                                text: "Focado"
                                x: 8
                                y: 8
                            }
                            Image {
                                id: focusSnapshot
                                anchors.fill: parent
                                z: 1
                            }
                        }
                    }
                    RowLayout {
                        spacing: 8
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-danger"
                            kind: AuroraButton.Danger
                            text: "Perigo"
                        }
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-danger-filled"
                            kind: AuroraButton.DangerFilled
                            text: "Excluir"
                        }
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-disabled"
                            enabled: false
                            text: "Desabilitado"
                        }
                        AuroraButton {
                            contract: testCase.contract
                            controlId: "g-compact"
                            compact: true
                            kind: AuroraButton.Tonal
                            text: "Compacto"
                        }
                    }
                    RowLayout {
                        spacing: 8
                        AuroraIconButton {
                            contract: testCase.contract
                            controlId: "g-icon-on"
                            iconName: "shuffle"
                            checkable: true
                            checked: true
                        }
                        AuroraIconButton {
                            contract: testCase.contract
                            controlId: "g-icon-off"
                            iconName: "shuffle"
                            checkable: true
                        }
                    }
                }
                ColumnLayout {
                    spacing: 12
                    AuroraTextField {
                        contract: testCase.contract
                        controlId: "g-field-empty"
                        label: "Apelido"
                        placeholderText: "Nome"
                        Layout.preferredWidth: 260
                    }
                    AuroraTextField {
                        id: focused
                        contract: testCase.contract
                        controlId: "g-field-focus"
                        label: "Sala"
                        text: "Sala da casa"
                        Layout.preferredWidth: 260
                        Component.onCompleted: input.forceActiveFocus(Qt.TabFocusReason)
                    }
                    AuroraTextField {
                        contract: testCase.contract
                        controlId: "g-field-error"
                        label: "Código"
                        text: "abc"
                        errorText: "Código inválido"
                        Layout.preferredWidth: 260
                    }
                    AuroraTextField {
                        contract: testCase.contract
                        controlId: "g-field-large"
                        label: "Buscar"
                        large: true
                        leadingIconName: "search"
                        placeholderText: "Buscar"
                        Layout.preferredWidth: 260
                    }
                    AuroraTextArea {
                        contract: testCase.contract
                        controlId: "g-textarea"
                        label: "Links"
                        placeholderText: "Links"
                        Layout.preferredWidth: 260
                    }
                    AuroraTextArea {
                        contract: testCase.contract
                        controlId: "g-textarea-readonly"
                        label: "Informações"
                        text: "Fonte: exemplo.test"
                        readOnly: true
                        wraps: true
                        Layout.preferredWidth: 260
                    }
                    AuroraIconCircle {
                        objectName: "g-icon-circle-small"
                        contract: testCase.contract
                        iconName: "hourglass"
                        diameter: 40
                        iconSize: 20
                    }
                    AuroraSelect {
                        contract: testCase.contract
                        controlId: "g-select"
                        label: "Saída de áudio"
                        model: ["Alto-falantes", "Fones"]
                        Layout.preferredWidth: 260
                    }
                }
                ColumnLayout {
                    spacing: 12
                    AuroraSegmented {
                        contract: testCase.contract
                        controlId: "g-segmented"
                        label: "Exibição"
                        options: ["Lista", "Capas", "Álbuns"]
                    }
                    AuroraSegmented {
                        id: focusedSegmented
                        contract: testCase.contract
                        controlId: "g-segmented-focus"
                        label: "Exibição"
                        options: ["Lista", "Capas", "Álbuns"]
                        currentIndex: 1
                    }
                    AuroraSegmented {
                        contract: testCase.contract
                        controlId: "g-segmented-wrap"
                        label: "Duração"
                        options: ["Até você fechar o RC Music", "Até você cancelar o convite"]
                        maximumWidth: 260
                    }
                    RowLayout {
                        spacing: 12
                        AuroraSwitch {
                            contract: testCase.contract
                            controlId: "g-switch-on"
                            label: "Ligado"
                            checked: true
                        }
                        AuroraSwitch {
                            contract: testCase.contract
                            controlId: "g-switch-off"
                            label: "Desligado"
                        }
                        AuroraCheckBox {
                            contract: testCase.contract
                            controlId: "g-check"
                            checked: true
                            text: "Marcada"
                        }
                        AuroraCheckBox {
                            contract: testCase.contract
                            controlId: "g-check-off"
                            text: "Livre"
                        }
                    }
                    AuroraStepper {
                        contract: testCase.contract
                        controlId: "g-stepper"
                        label: "Valor"
                    }
                    AuroraStepper {
                        contract: testCase.contract
                        controlId: "g-stepper-signed"
                        label: "Ajuste"
                        description: "Adianta ou atrasa o som"
                        from: -500
                        to: 500
                        stepSize: 10
                        value: -40
                        formatValue: v => v > 0 ? "+" + v + " ms" : v < 0 ? "−" + (-v) + " ms" : v + " ms"
                    }
                    RowLayout {
                        spacing: 8
                        AuroraChip {
                            contract: testCase.contract
                            text: "Neutro"
                            tone: AuroraChip.Neutral
                        }
                        AuroraChip {
                            contract: testCase.contract
                            text: "Destaque"
                            tone: AuroraChip.Accent
                        }
                        AuroraChip {
                            contract: testCase.contract
                            text: "Aviso"
                            tone: AuroraChip.Warning
                        }
                        AuroraChip {
                            contract: testCase.contract
                            text: "Pronto"
                            tone: AuroraChip.Success
                        }
                        AuroraChip {
                            contract: testCase.contract
                            text: "Erro"
                            tone: AuroraChip.Error
                        }
                    }
                    RowLayout {
                        spacing: 12
                        AuroraAvatar {
                            contract: testCase.contract
                            source: "qrc:/rc_music/avatars/avatar-01.svg"
                            backgroundColor: testCase.contract.canvasColor
                        }
                        AuroraAvatar {
                            contract: testCase.contract
                            source: "qrc:/rc_music/avatars/avatar-02.svg"
                            backgroundColor: testCase.contract.canvasColor
                            selected: true
                        }
                        AuroraAvatar {
                            contract: testCase.contract
                            backgroundColor: testCase.contract.canvasColor
                        }
                    }
                }
                ColumnLayout {
                    spacing: 12
                    AuroraNotice {
                        contract: testCase.contract
                        controlId: "g-notice-warning"
                        tone: AuroraNotice.Warning
                        title: "Atenção"
                        text: "Aviso de exemplo."
                        primaryActionText: "Entendi"
                        Layout.preferredWidth: 380
                    }
                    AuroraNotice {
                        contract: testCase.contract
                        controlId: "g-notice-error"
                        tone: AuroraNotice.Error
                        title: "Falha"
                        text: "Erro de exemplo."
                        primaryActionText: "Tentar de novo"
                        secondaryActionText: "Fechar"
                        Layout.preferredWidth: 380
                    }
                    AuroraNotice {
                        contract: testCase.contract
                        controlId: "g-notice-more"
                        tone: AuroraNotice.Error
                        title: "Playlists"
                        text: "Aviso com mais ações."
                        primaryActionText: "Tentar salvar novamente"
                        moreShown: true
                        Layout.preferredWidth: 380
                    }
                    AuroraNotice {
                        contract: testCase.contract
                        controlId: "g-notice-info"
                        tone: AuroraNotice.Info
                        title: "Informação"
                        text: "Informação de exemplo."
                        Layout.preferredWidth: 380
                    }
                    AuroraFeedback {
                        contract: testCase.contract
                        text: "Tudo certo"
                        tone: AuroraFeedback.Success
                    }
                }
                ColumnLayout {
                    spacing: 12
                    AuroraEmptyState {
                        contract: testCase.contract
                        controlId: "g-empty"
                        iconName: "shuffle"
                        title: "Nada por aqui"
                        hint: "Adicione músicas para começar."
                        primaryActionText: "Adicionar"
                        Layout.preferredWidth: 380
                    }
                    AuroraDrawerHeader {
                        contract: testCase.contract
                        controlId: "g-drawer"
                        closeText: "Fechar"
                        eyebrow: "Fila"
                        title: "Próximas"
                        subtitle: "12 faixas"
                        Layout.preferredWidth: 380
                    }
                    PlaylistEntryRow {
                        objectName: "g-entry-missing"
                        contract: testCase.contract
                        number: 3
                        title: "Faixa ausente"
                        artist: "Artista"
                        path: "C:/Musicas/ausente.mp3"
                        available: false
                        Layout.preferredWidth: 380
                    }
                    PlaylistMosaic {
                        objectName: "g-mosaic"
                        contract: testCase.contract
                        artworkSources: ["qrc:/rc_music/avatars/avatar-01.svg", "qrc:/rc_music/avatars/avatar-02.svg", "qrc:/rc_music/avatars/avatar-03.svg", "qrc:/rc_music/avatars/avatar-04.svg"]
                        size: 72
                    }
                    AuroraFloatingCard {
                        contract: testCase.contract
                        Layout.preferredWidth: 380
                        Layout.preferredHeight: 80
                        Label {
                            text: "Cartão flutuante"
                            color: testCase.contract.textPrimaryColor
                        }
                    }
                }
            }
        }
    }

    function test_galleryRenders_data() {
        return [
            {
                tag: "claro",
                dark: false,
                high: false
            },
            {
                tag: "escuro",
                dark: true,
                high: false
            },
            {
                tag: "alto-contraste",
                dark: false,
                high: true
            }
        ];
    }
    function test_galleryRenders(data) {
        driver.setSystemAppearance(data.dark, false);
        if (data.high)
            driver.setHighContrast(true, true);
        const win = createTemporaryObject(galleryHost, testCase);
        verify(win);
        waitForRendering(win.contentItem);
        const gallery = win.gallery;
        verify(gallery.height > 0);
        verify(gallery.childrenRect.height > 0);
        const more = findChild(gallery, "g-notice-more-more");
        verify(more && more.visible);
        const missing = findChild(gallery, "g-entry-missing");
        verify(missing);
        verify(findChild(missing, "playlist-entry-locate").visible);
        verify(findChild(findChild(gallery, "g-mosaic"), "playlist-mosaic-tile-3").width > 0);
        const smallCircle = findChild(gallery, "g-icon-circle-small");
        verify(smallCircle);
        compare(smallCircle.width, 40);
        verify(findChild(gallery, "g-textarea-readonly").readOnly);
        const wrapped = findChild(gallery, "g-segmented-wrap");
        verify(wrapped && wrapped.width <= 260, "segmentado estreito");
        verify(findChild(findChild(wrapped, "g-segmented-wrap-0"), "segment-label").lineCount > 1);
        compare(findChild(gallery, "g-stepper-signed").displayText, "−40 ms");
        // Principal focado: copia o anel enquanto ele tem o foco e devolve o foco ao campo.
        win.focusPrimary.forceActiveFocus(Qt.TabFocusReason);
        verify(findChild(win.focusPrimary, "focus-ring").visible);
        waitForRendering(win.contentItem);
        let snapshot = null;
        verify(win.focusFrame.grabToImage(result => snapshot = result));
        tryVerify(() => snapshot !== null);
        win.focusSnapshot.source = snapshot.url;
        tryVerify(() => win.focusSnapshot.status === Image.Ready);
        win.focusField.input.forceActiveFocus(Qt.TabFocusReason);
        verify(findChild(win.focusField, "focus-ring").visible);
        // Segundo segmento com foco de teclado: o anel fica dentro da chave.
        const focusedSegment = findChild(win.focusSegmented, "g-segmented-focus-1");
        verify(focusedSegment);
        focusedSegment.forceActiveFocus(Qt.TabFocusReason);
        verify(findChild(focusedSegment, "focus-ring").visible);
        waitForRendering(win.contentItem);
        const segmentedPath = driver.artifactPath("aurora-pecas-segmentada-foco-" + data.tag + ".png");
        if (segmentedPath.length > 0 && !data.high) {
            let segmentedSnapshot = null;
            verify(win.focusSegmented.grabToImage(result => segmentedSnapshot = result));
            tryVerify(() => segmentedSnapshot !== null);
            verify(segmentedSnapshot.saveToFile(segmentedPath));
        }
        win.focusField.input.forceActiveFocus(Qt.TabFocusReason);
        const path = driver.artifactPath("aurora-pecas-" + data.tag + ".png");
        if (path.length > 0) {
            const image = grabImage(win.contentItem);
            image.save(path);
        }
    }
}
