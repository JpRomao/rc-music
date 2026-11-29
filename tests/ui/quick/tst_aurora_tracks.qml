import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0

TestCase {
    id: testCase
    name: "AuroraTracks"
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
    function near(actual, expected, context) {
        verify(Math.abs(actual - expected) <= 0.5, context + ": " + actual + " != " + expected);
    }
    function xIn(row, item) {
        return item.mapToItem(row, 0, 0).x;
    }

    Component {
        id: spyComponent
        SignalSpy {}
    }
    Component {
        id: rowHost
        Window {
            id: window
            property var props: ({})
            property alias row: hosted
            property alias holder: focusHolder
            width: 900
            height: 200
            visible: true
            color: testCase.contract.canvasColor
            Item {
                id: focusHolder
                objectName: "focus-holder"
                focus: true
            }
            AuroraTrackRow {
                id: hosted
                contract: testCase.contract
                width: 900
                y: 20
                number: 3
                title: "Faixa de teste"
                subtitle: "Artista"
                album: "Álbum"
                durationText: "3:45"
                accessibleName: "Faixa de teste, Artista"
                Component.onCompleted: {
                    for (const key in window.props)
                        hosted[key] = window.props[key];
                }
            }
        }
    }
    Component {
        id: cardHost
        Window {
            id: window
            property var props: ({})
            property alias card: hosted
            property alias holder: focusHolder
            width: 300
            height: 300
            visible: true
            color: testCase.contract.canvasColor
            Item {
                id: focusHolder
                objectName: "focus-holder"
                focus: true
            }
            AuroraTrackCard {
                id: hosted
                contract: testCase.contract
                x: 20
                y: 20
                title: "Faixa de teste"
                subtitle: "Artista"
                Component.onCompleted: {
                    for (const key in window.props)
                        hosted[key] = window.props[key];
                }
            }
        }
    }
    Component {
        id: entryHost
        Window {
            id: window
            property var props: ({})
            property alias row: hosted
            property alias holder: focusHolder
            width: 900
            height: 200
            visible: true
            color: testCase.contract.canvasColor
            Item {
                id: focusHolder
                objectName: "focus-holder"
                focus: true
            }
            PlaylistEntryRow {
                id: hosted
                contract: testCase.contract
                width: 900
                y: 20
                number: 2
                title: "Faixa"
                artist: "Artista"
                path: "C:/x.mp3"
                Component.onCompleted: {
                    for (const key in window.props)
                        hosted[key] = window.props[key];
                }
            }
        }
    }
    Component {
        id: mosaicHost
        Window {
            id: window
            property var sources: []
            property real mosaicSize: 44
            property alias mosaic: hosted
            width: 200
            height: 200
            visible: true
            color: testCase.contract.canvasColor
            PlaylistMosaic {
                id: hosted
                contract: testCase.contract
                artworkSources: window.sources
                size: window.mosaicSize
                x: 10
                y: 10
            }
        }
    }
    function makeEntry(props) {
        const h = createTemporaryObject(entryHost, testCase, {
            props: props || {}
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        return h.row;
    }
    function makeMosaic(sources, size) {
        const h = createTemporaryObject(mosaicHost, testCase, {
            sources: sources,
            mosaicSize: size
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        return h.mosaic;
    }
    function makeRow(props) {
        const h = createTemporaryObject(rowHost, testCase, {
            props: props || {}
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        return h.row;
    }
    function makeCard(props) {
        const h = createTemporaryObject(cardHost, testCase, {
            props: props || {}
        });
        verify(h);
        verify(waitForRendering(h.contentItem));
        return h.card;
    }
    function spy(target, signalName) {
        return createTemporaryObject(spyComponent, testCase, {
            target: target,
            signalName: signalName
        });
    }
    function center(item) {
        return item.mapToItem(null, item.width / 2, item.height / 2);
    }

    function test_rowMatchesTheMockup() {
        const row = makeRow();
        compare(row.height, 56);
        compare(child(row, "track-row-artwork").height, 40);
        compare(child(row, "track-row-artwork").width, 40);
        // 900 - 20 de padding - 4 espaços de 12 - 44 - 56 - 96 = 636 para as colunas flexíveis.
        const flex = 900 - 20 - 48 - 44 - 56 - 96;
        const titleWidth = flex * 1.4 / 2.4;
        const albumWidth = flex / 2.4;
        near(xIn(row, child(row, "track-row-artwork")), 10 + 44 + 12, "capa");
        const album = child(row, "track-row-album");
        near(xIn(row, album), 66 + titleWidth + 12, "álbum");
        near(album.width, albumWidth, "largura do álbum");
        const duration = child(row, "track-row-duration");
        near(xIn(row, duration), 66 + titleWidth + 12 + albumWidth + 12, "duração");
        near(duration.width, 56, "largura da duração");
        near(xIn(row, duration) + 56 + 12 + 96 + 10, 900, "coluna de ações");
    }
    function test_compactRowDropsTheAlbum() {
        const row = makeRow({
            compact: true
        });
        compare(row.height, 52);
        compare(child(row, "track-row-artwork").height, 36);
        verify(!child(row, "track-row-album").visible);
        const duration = child(row, "track-row-duration");
        near(xIn(row, duration) + 56 + 12 + 96 + 10, 900, "coluna de ações");
    }
    function test_rowShowsActionsOnHoverOrHighlight() {
        const row = makeRow();
        verify(child(row, "track-row-number").visible);
        verify(!child(row, "track-row-play").visible);
        verify(!child(row, "track-row-enqueue").visible);
        verify(!child(row, "track-row-more").visible);
        sameColor(child(row, "track-row-subtitle").color, contract.textSecondaryColor, "subtítulo em repouso");
        mouseMove(row, 300, 28);
        tryVerify(() => child(row, "track-row-play").visible);
        verify(child(row, "track-row-enqueue").visible);
        verify(child(row, "track-row-more").visible);
        verify(!child(row, "track-row-number").visible);
        sameColor(child(row, "track-row-subtitle").color, contract.textPrimaryColor, "subtítulo no hover");
        sameColor(child(row, "track-row-duration").color, contract.textPrimaryColor, "duração no hover");
        mouseMove(row.Window.window.contentItem, 1, 1);
        tryVerify(() => !child(row, "track-row-play").visible);
        row.highlighted = true;
        verify(child(row, "track-row-play").visible);
        verify(child(row, "track-row-more").visible);
        sameColor(child(row, "track-row-album").color, contract.textPrimaryColor, "álbum destacado");
    }
    function test_playingRowShowsTheWave() {
        const row = makeRow({
            current: true,
            playing: true
        });
        verify(child(row, "track-row-wave").visible);
        verify(!child(row, "track-row-number").visible);
        sameColor(child(row, "track-row-title").color, contract.accentColor, "título tocando");
        row.playing = false;
        verify(!child(row, "track-row-wave").visible);
        verify(child(row, "track-row-number").visible);
        sameColor(child(row, "track-row-title").color, contract.accentColor, "título atual");
    }
    function test_unavailableRowOffersLocate() {
        const row = makeRow({
            available: false
        });
        const unavailable = child(row, "track-row-unavailable");
        verify(unavailable.visible);
        compare(unavailable.text, "Indisponível");
        sameColor(unavailable.color, contract.warningColor, "aviso");
        mouseMove(row, 300, 28);
        tryVerify(() => child(row, "track-row-play").visible);
        verify(!child(row, "track-row-play").enabled);
        verify(child(row, "track-row-locate").visible);
        verify(!child(row, "track-row-enqueue").visible);
        verify(!child(row, "track-row-more").visible);
        const duration = child(row, "track-row-duration");
        verify(xIn(row, child(row, "track-row-locate")) >= xIn(row, duration) + duration.width, "Localizar invade a duração");
        for (const name of ["track-row-title", "track-row-subtitle", "track-row-unavailable", "track-row-album", "track-row-duration", "track-row-number"])
            compare(child(row, name).opacity, 1, name);
        compare(row.opacity, 1);
        mouseMove(row.Window.window.contentItem, 1, 1);
        tryVerify(() => !child(row, "track-row-play").visible);
        verify(child(row, "track-row-locate").visible);
        sameColor(child(row, "track-row-title").color, contract.textSecondaryColor, "título indisponível");
    }
    function test_rowSignals() {
        const row = makeRow();
        const activated = spy(row, "activated");
        const play = spy(row, "playRequested");
        const enqueue = spy(row, "enqueueRequested");
        const more = spy(row, "moreRequested");
        const menu = spy(row, "contextMenuRequested");
        mouseMove(row, 300, 28);
        tryVerify(() => child(row, "track-row-play").visible);
        mouseDoubleClickSequence(row, 300, 28);
        compare(activated.count, 1);
        for (const name of ["track-row-play", "track-row-enqueue", "track-row-more"])
            verify(!child(row, name).activeFocusOnTab, name);
        const root = row.Window.window.contentItem;
        let p = center(child(row, "track-row-play"));
        mouseClick(root, p.x, p.y);
        compare(play.count, 1);
        p = center(child(row, "track-row-enqueue"));
        mouseClick(root, p.x, p.y);
        compare(enqueue.count, 1);
        p = center(child(row, "track-row-more"));
        mouseClick(root, p.x, p.y);
        compare(more.count, 1);
        compare(more.signalArguments[0][0].objectName, "track-row-more");
        compare(activated.count, 1);
        mouseClick(row, 300, 28, Qt.RightButton);
        compare(menu.count, 1);
        compare(menu.signalArguments[0][0], row);
    }
    function test_unavailableLocateSignal() {
        const row = makeRow({
            available: false
        });
        const locate = spy(row, "locateRequested");
        verify(!child(row, "track-row-locate").activeFocusOnTab);
        const p = center(child(row, "track-row-locate"));
        mouseClick(row.Window.window.contentItem, p.x, p.y);
        compare(locate.count, 1);
        row.locateEnabled = false;
        verify(!child(row, "track-row-locate").enabled);
    }
    function test_cardOverlays() {
        const card = makeCard({
            actionsShown: true
        });
        const art = child(card, "shelf-card-artwork");
        const play = child(card, "shelf-card-play");
        const enqueue = child(card, "shelf-card-enqueue");
        const more = child(card, "shelf-card-more");
        verify(play.visible && enqueue.visible && more.visible);
        function rect(item) {
            const b = child(item, "icon-button-background");
            const o = b.mapToItem(art, 0, 0);
            return {
                x: o.x,
                y: o.y,
                w: b.width,
                h: b.height
            };
        }
        const pr = rect(play);
        near(pr.w, 40, "play");
        near(art.width - (pr.x + pr.w), 8, "play à direita");
        near(art.height - (pr.y + pr.h), 8, "play embaixo");
        const er = rect(enqueue);
        near(er.w, 40, "enqueue");
        near(art.width - (er.x + er.w), 54, "enqueue à direita");
        near(art.height - (er.y + er.h), 8, "enqueue embaixo");
        const mr = rect(more);
        near(mr.w, 32, "more");
        near(art.width - (mr.x + mr.w), 8, "more à direita");
        near(mr.y, 8, "more em cima");
        card.actionsShown = false;
        verify(!play.visible && !enqueue.visible && !more.visible);
        verify(!child(card, "shelf-card-unavailable").visible);
        card.unavailableBadge = true;
        const badge = child(card, "shelf-card-unavailable");
        verify(badge.visible);
        compare(child(badge, "chip-label").text, "Indisponível");
        sameColor(child(badge, "chip-label").color, contract.warningColor, "selo");
    }
    function test_cardClickSelectsAndDoubleClickActivates() {
        const card = makeCard({
            activateOnClick: false
        });
        const selected = spy(card, "selected");
        const activated = spy(card, "activated");
        mouseClick(card, 75, 75);
        compare(selected.count, 1);
        compare(activated.count, 0);
        mouseDoubleClickSequence(card, 75, 75);
        compare(activated.count, 1);
        const immediate = makeCard();
        const quick = spy(immediate, "activated");
        mouseClick(immediate, 75, 75);
        compare(quick.count, 1);
    }
    function test_cardActionSignals() {
        const card = makeCard({
            actionsShown: true
        });
        const play = spy(card, "playRequested");
        const enqueue = spy(card, "enqueueRequested");
        const more = spy(card, "moreRequested");
        const activated = spy(card, "activated");
        const root = card.Window.window.contentItem;
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"]) {
            verify(!child(card, name).activeFocusOnTab, name);
            const p = center(child(card, name));
            mouseClick(root, p.x, p.y);
        }
        compare(play.count, 1);
        compare(enqueue.count, 1);
        compare(more.count, 1);
        compare(more.signalArguments[0][0].objectName, "shelf-card-more");
        compare(activated.count, 0);
    }
    function test_iconButtonVariants() {
        for (const dark of [false, true]) {
            driver.setSystemAppearance(dark, false);
            const card = makeCard({
                actionsShown: true
            });
            const play = child(card, "shelf-card-play");
            sameColor(child(play, "icon-button-background").color, contract.accentColor, "acento");
            sameColor(play.foregroundColor, contract.accentTextColor, "ícone do acento");
            const enqueue = child(card, "shelf-card-enqueue");
            sameColor(child(enqueue, "icon-button-background").color, contract.surfaceRaisedColor, "elevado");
        }
        const card = makeCard({
            actionsShown: true
        });
        const more = child(card, "shelf-card-more");
        compare(child(more, "icon-button-background").width, 32);
        compare(more.width, 40);
        compare(more.height, 40);
        compare(child(more, "icon-button-background").radius, 16);
        compare(child(child(card, "shelf-card-play"), "icon-button-background").width, 40);
    }
    function test_iconButtonVariantsInHighContrast() {
        driver.setHighContrast(true, false);
        const card = makeCard({
            actionsShown: true
        });
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"]) {
            const bg = child(child(card, name), "icon-button-background");
            compare(bg.border.width, 2, name);
        }
        verify(!child(child(card, "shelf-card-enqueue"), "surface-shadow").visible);
    }
    function test_rowButtonsKeepTheListFocus() {
        const row = makeRow({
            available: true
        });
        const holder = row.Window.window.contentItem.children.find(c => c.objectName === "focus-holder");
        verify(holder);
        mouseMove(row, 300, 28);
        tryVerify(() => child(row, "track-row-play").visible);
        const root = row.Window.window.contentItem;
        for (const name of ["track-row-play", "track-row-enqueue", "track-row-more"]) {
            holder.forceActiveFocus();
            verify(holder.activeFocus, "holder sem foco antes de " + name);
            const p = center(child(row, name));
            mouseClick(root, p.x, p.y);
            verify(holder.activeFocus, name + " roubou o foco");
        }
        row.available = false;
        holder.forceActiveFocus();
        const p = center(child(row, "track-row-locate"));
        mouseClick(root, p.x, p.y);
        verify(holder.activeFocus, "track-row-locate roubou o foco");
    }
    function test_cardButtonsKeepTheListFocus() {
        const card = makeCard({
            actionsShown: true
        });
        const root = card.Window.window.contentItem;
        const holder = root.children.find(c => c.objectName === "focus-holder");
        verify(holder);
        for (const name of ["shelf-card-play", "shelf-card-enqueue", "shelf-card-more"]) {
            holder.forceActiveFocus();
            verify(holder.activeFocus, "holder sem foco antes de " + name);
            const p = center(child(card, name));
            mouseClick(root, p.x, p.y);
            verify(holder.activeFocus, name + " roubou o foco");
        }
    }
    function test_cardShowsItsOwnActionsOnHover() {
        const card = makeCard();
        const play = child(card, "shelf-card-play");
        verify(!play.visible);
        mouseMove(card, 75, 75);
        tryVerify(() => play.visible);
        verify(child(card, "shelf-card-enqueue").visible);
        verify(child(card, "shelf-card-more").visible);
        mouseMove(card.Window.window.contentItem, 290, 290);
        tryVerify(() => !play.visible);
        card.highlighted = true;
        verify(play.visible);
    }
    function test_unavailableCardKeepsMore() {
        const card = makeCard({
            actionsShown: true
        });
        verify(child(card, "shelf-card-enqueue").visible);
        verify(child(card, "shelf-card-play").enabled);
        card.unavailableBadge = true;
        verify(child(card, "shelf-card-unavailable").visible);
        verify(child(card, "shelf-card-play").visible);
        verify(!child(card, "shelf-card-play").enabled);
        verify(!child(card, "shelf-card-enqueue").visible);
        const more = child(card, "shelf-card-more");
        verify(more.visible);
        verify(more.enabled);
        const requested = spy(card, "moreRequested");
        const root = card.Window.window.contentItem;
        const p = center(more);
        mouseClick(root, p.x, p.y);
        compare(requested.count, 1);
    }
    function test_cardMenuKeysAndRightClick() {
        const card = makeCard();
        const requested = spy(card, "contextMenuRequested");
        card.forceActiveFocus(Qt.TabFocusReason);
        verify(card.activeFocus);
        keyClick(Qt.Key_Menu);
        compare(requested.count, 1);
        keyClick(Qt.Key_F10, Qt.ShiftModifier);
        compare(requested.count, 2);
        const root = card.Window.window.contentItem;
        const p = center(card);
        mouseClick(root, p.x, p.y, Qt.RightButton);
        compare(requested.count, 3);
        compare(requested.signalArguments[0][0], card);
        compare(requested.signalArguments[2][0], card);
    }
    function test_focusedCardShowsItsActions() {
        const card = makeCard({
            playing: true
        });
        verify(child(card, "shelf-card-playing").visible);
        verify(!child(card, "shelf-card-play").visible);
        card.forceActiveFocus(Qt.TabFocusReason);
        tryVerify(() => child(card, "shelf-card-play").visible);
        verify(child(card, "shelf-card-more").visible);
        verify(!child(card, "shelf-card-playing").visible);
    }
    function test_cardWithoutEnqueue() {
        const card = makeCard({
            actionsShown: true,
            enqueueShown: false
        });
        verify(!child(card, "shelf-card-enqueue").visible);
        verify(child(card, "shelf-card-play").visible);
        verify(child(card, "shelf-card-more").visible);
    }
    function test_mosaicUsesFourCoversOrTheFirst_data() {
        const covers = ["qrc:/rc_music/avatars/avatar-01.svg", "qrc:/rc_music/avatars/avatar-02.svg", "qrc:/rc_music/avatars/avatar-03.svg", "qrc:/rc_music/avatars/avatar-04.svg"];
        return [
            {
                tag: "sem capas",
                sources: [],
                size: 44,
                tiles: 1,
                radius: 8
            },
            {
                tag: "uma capa",
                sources: covers.slice(0, 1),
                size: 72,
                tiles: 1,
                radius: 12
            },
            {
                tag: "três capas usam só a primeira",
                sources: covers.slice(0, 3),
                size: 112,
                tiles: 1,
                radius: 12
            },
            {
                tag: "quatro capas",
                sources: covers,
                size: 112,
                tiles: 4,
                radius: 12
            },
            {
                tag: "mais de quatro usam as quatro primeiras",
                sources: covers.concat(covers),
                size: 44,
                tiles: 4,
                radius: 8
            }
        ];
    }
    function test_mosaicUsesFourCoversOrTheFirst(data) {
        const m = makeMosaic(data.sources, data.size);
        compare(m.width, data.size);
        compare(m.height, data.size);
        compare(m.radius, data.radius);
        compare(m.tileCount, data.tiles);
        verify(m.Accessible.ignored);
        for (let i = 0; i < data.tiles; ++i) {
            const image = child(m, "playlist-mosaic-image-" + i);
            const expected = data.sources.length > 0 ? data.sources[i] : contract.trackSource;
            compare(image.source.toString(), expected.toString());
        }
        verify(!findChild(m, "playlist-mosaic-image-" + data.tiles), "imagem a mais");
        const first = child(m, "playlist-mosaic-tile-0");
        if (data.tiles === 1) {
            compare(first.width, data.size);
            compare(first.height, data.size);
            compare(first.radius, data.radius);
        } else {
            const half = (data.size - m.gap) / 2;
            near(first.width, half, "largura do quadro");
            near(first.height, half, "altura do quadro");
            const last = child(m, "playlist-mosaic-tile-3");
            near(last.x + last.width, data.size, "borda direita");
            near(last.y + last.height, data.size, "borda de baixo");
        }
    }
    function test_entryRowShowsTheMissingFileInWarning() {
        const row = makeEntry({
            available: false
        });
        const detail = child(row, "playlist-entry-detail");
        compare(detail.text, "Arquivo não encontrado · C:/x.mp3");
        sameColor(detail.color, contract.warningColor, "aviso");
        const icon = child(row, "playlist-entry-detail-icon");
        verify(icon.visible);
        compare(icon.iconName, "warning");
        sameColor(icon.color, contract.warningColor, "ícone do aviso");
        const locate = child(row, "playlist-entry-locate");
        verify(locate.visible);
        compare(locate.Accessible.name, "Localizar Faixa");
        verify(!locate.activeFocusOnTab);
        const asked = spy(row, "locateRequested");
        const p = center(locate);
        mouseClick(row.Window.window.contentItem, p.x, p.y);
        compare(asked.count, 1);
        row.available = true;
        compare(detail.text, "C:/x.mp3");
        sameColor(detail.color, contract.textSecondaryColor, "caminho");
        verify(!icon.visible);
        verify(!locate.visible);
        compare(child(row, "playlist-entry-number").text, "2");
        sameColor(child(row, "playlist-entry-number").color, contract.textSecondaryColor, "número");
    }
    function test_entryRowShowsMoveAndMoreOnHoverOrCursor() {
        const row = makeEntry();
        const names = ["playlist-entry-up", "playlist-entry-down", "playlist-entry-more"];
        for (const name of names) {
            verify(!child(row, name).visible, name);
            verify(!child(row, name).activeFocusOnTab, name);
            compare(child(row, name).focusPolicy, Qt.NoFocus);
        }
        compare(row.height, 52);
        mouseMove(row, 300, 26);
        tryVerify(() => child(row, "playlist-entry-up").visible);
        for (const name of names)
            verify(child(row, name).visible, name);
        sameColor(child(row, "playlist-entry-detail").color, contract.textPrimaryColor, "caminho no hover");
        sameColor(child(row, "playlist-entry-number").color, contract.textPrimaryColor, "número no hover");
        sameColor(child(row, "playlist-entry-background").color, contract.hoverColor, "fundo no hover");
        mouseMove(row.Window.window.contentItem, 1, 1);
        tryVerify(() => !child(row, "playlist-entry-up").visible);
        row.cursorFocused = true;
        for (const name of names)
            verify(child(row, name).visible, name);
        compare(row.Accessible.focused, true);
        compare(child(row, "playlist-entry-up").Accessible.name, "Mover faixa para cima");
        compare(child(row, "playlist-entry-down").Accessible.name, "Mover faixa para baixo");
        compare(child(row, "playlist-entry-more").Accessible.name, "Mais ações para Faixa");
        verify(child(row, "playlist-entry-up").enabled);
        row.canMoveUp = false;
        row.canMoveDown = false;
        verify(!child(row, "playlist-entry-up").enabled);
        verify(!child(row, "playlist-entry-down").enabled);
        row.canMoveUp = true;
        row.canMoveDown = true;
        verify(waitForPolish(row.Window.window));
        const up = spy(row, "moveUpRequested");
        const down = spy(row, "moveDownRequested");
        const more = spy(row, "moreRequested");
        const menu = spy(row, "contextMenuRequested");
        const activated = spy(row, "activated");
        const root = row.Window.window.contentItem;
        let p = center(child(row, "playlist-entry-up"));
        mouseClick(root, p.x, p.y);
        compare(up.count, 1);
        p = center(child(row, "playlist-entry-down"));
        mouseClick(root, p.x, p.y);
        compare(down.count, 1);
        p = center(child(row, "playlist-entry-more"));
        mouseClick(root, p.x, p.y);
        compare(more.count, 1);
        compare(more.signalArguments[0][0].objectName, "playlist-entry-more");
        compare(activated.count, 0);
        mouseDoubleClickSequence(row, 300, 26);
        compare(activated.count, 1);
        mouseClick(row, 300, 26, Qt.RightButton);
        compare(menu.count, 1);
        compare(menu.signalArguments[0][0], row);
    }
    function test_entryRowButtonsKeepTheListFocus() {
        const row = makeEntry({
            available: true,
            cursorFocused: true
        });
        const holder = row.Window.window.contentItem.children.find(c => c.objectName === "focus-holder");
        verify(holder);
        const root = row.Window.window.contentItem;
        for (const name of ["playlist-entry-up", "playlist-entry-down", "playlist-entry-more"]) {
            holder.forceActiveFocus();
            verify(holder.activeFocus, "holder sem foco antes de " + name);
            const p = center(child(row, name));
            mouseClick(root, p.x, p.y);
            verify(holder.activeFocus, name + " roubou o foco");
        }
    }
    function test_entryRowTextsStayLiteral() {
        const row = makeEntry({
            title: "%2 日本",
            path: "C:/%1/a.mp3"
        });
        compare(child(row, "playlist-entry-title").text, "%2 日本");
        compare(child(row, "playlist-entry-detail").text, "C:/%1/a.mp3");
        compare(row.Accessible.name, "%2 日本, Artista");
        verify(row.Accessible.description.indexOf("C:/%1/a.mp3") >= 0, row.Accessible.description);
        row.available = false;
        compare(child(row, "playlist-entry-detail").text, "Arquivo não encontrado · C:/%1/a.mp3");
        compare(row.Accessible.name, "%2 日本, Artista, Indisponível");
        compare(child(row, "playlist-entry-locate").Accessible.name, "Localizar %2 日本");
        verify(row.Accessible.description.indexOf("C:/%1/a.mp3") >= 0, row.Accessible.description);
    }
    function test_entryRowHighContrast() {
        driver.setHighContrast(true, true);
        const row = makeEntry({
            cursorFocused: false
        });
        const background = child(row, "playlist-entry-background");
        compare(background.border.width, 0);
        mouseMove(row, 300, 26);
        tryVerify(() => child(row, "playlist-entry-up").visible);
        compare(background.border.width, 2);
        sameColor(background.border.color, contract.textPrimaryColor, "contorno");
        const shadow = findChild(row, "surface-shadow");
        verify(!shadow || !shadow.visible, "sombra em alto contraste");
        mouseMove(row.Window.window.contentItem, 1, 1);
        row.cursorFocused = true;
        sameColor(background.color, contract.selectionColor, "seleção do sistema");
        sameColor(child(row, "playlist-entry-title").color, contract.accentTextColor, "tinta da seleção");
    }
}
