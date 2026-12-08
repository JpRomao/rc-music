import QtQuick
import QtQuick.Controls
import QtTest
import MusicPlayer.M0 as M0
import MusicPlayer.M0 as Shell
import "QuickTestSupport.js" as Support

TestCase {
    id: testCase
    name: "PreferencePersistenceNotice"
    when: windowShown

    Component {
        id: hostComponent
        ApplicationWindow {
            id: host
            width: 720
            height: 520
            visible: true
            property int requestedWarning: M0.PlayerPresenter.NoPreferenceWarning
            property int requestedWarningScope: M0.PlayerPresenter.PreferencePersistence
            property string requestedWarningRevision: "1"
            property bool allowInteraction: true
            property bool preferencesOpened: false
            property int dismissCount: 0
            property int retryCount: 0
            property int replacementCount: 0
            property var replacementRevisions: []
            property bool reenterConfirmationOnSignal: false
            property alias persistenceNotice: notice
            property alias fallbackItem: fallback
            property alias competingItem: competing

            Button {
                id: fallback
                objectName: "preference-notice-fallback"
                text: "Preferências"
            }
            Button {
                id: competing
                objectName: "preference-notice-competing-focus"
                anchors.right: parent.right
                text: "Outro modal"
            }
            Shell.PreferencePersistenceNotice {
                id: notice
                x: 24
                y: 160
                width: parent.width - 48
                contract: testShellUiContract // qmllint disable unqualified
                warning: host.requestedWarning
                warningScope: host.requestedWarningScope
                warningRevision: host.requestedWarningRevision
                fallbackFocusItem: fallback
                interactionAllowed: host.allowInteraction
                onReviewRequested: host.preferencesOpened = true
                onDismissRequested: {
                    ++host.dismissCount;
                    host.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
                }
                onRetryRequested: ++host.retryCount
                onReplacementConfirmed: revision => {
                    ++host.replacementCount;
                    host.replacementRevisions = host.replacementRevisions.concat([revision]);
                    if (host.reenterConfirmationOnSignal) {
                        host.reenterConfirmationOnSignal = false;
                        testCase.findChild(host, "preference-replacement-confirmation-confirm").clicked();
                    }
                }
            }
        }
    }

    // The product wiring for the captures: the local presenter's theme preference drives this contract.
    Component {
        id: productShellComponent
        Shell.Main {
            uiContract: testProductUiContract // qmllint disable unqualified
            presenter: testLocalPlayerPresenter // qmllint disable unqualified
        }
    }

    function createHost(warning, warningScope) {
        const host = createTemporaryObject(hostComponent, null, {
            requestedWarning: warning,
            requestedWarningScope: warningScope === undefined ? M0.PlayerPresenter.PreferencePersistence : warningScope
        });
        verify(host);
        host.requestActivate();
        tryVerify(function () {
            return host.active;
        });
        return host;
    }

    // The root keeps the id; the AuroraNotice inside it carries the same controlId, so it is looked up below the root.
    function band(host) {
        const item = findChild(host.persistenceNotice, "preference-persistence-notice");
        verify(item);
        verify(item !== host.persistenceNotice);
        return item;
    }

    function bandTitle(host) {
        return findChild(band(host), "notice-title");
    }

    function bandMessage(host) {
        return findChild(band(host), "notice-text");
    }

    function primary(host) {
        return findChild(host, "preference-persistence-notice-primary");
    }

    function secondary(host) {
        return findChild(host, "preference-persistence-notice-secondary");
    }

    function confirmationOf(host) {
        return findChild(host, "preference-replacement-confirmation");
    }

    function cancelOf(host) {
        return findChild(host, "preference-replacement-confirmation-cancel");
    }

    function confirmOf(host) {
        return findChild(host, "preference-replacement-confirmation-confirm");
    }

    // The band action showing this text, or null when none shows it.
    function actionWithText(host, text) {
        const first = primary(host);
        const second = secondary(host);
        if (first.visible && first.text === text)
            return first;
        if (second.visible && second.text === text)
            return second;
        return null;
    }

    function replaceAction(host) {
        const action = actionWithText(host, host.persistenceNotice.replacementActionText);
        verify(action);
        return action;
    }

    function verifySafePlainText(item) {
        compare(item.textFormat, Text.PlainText);
        verify(!item.text.includes("C:"));
        verify(!item.text.includes("\\private"));
        verify(!item.text.toLowerCase().includes("parser"));
        verify(!item.text.toLowerCase().includes(".json"));
    }

    function test_recoveryWarningsOfferReviewAndDismiss_data() {
        return [
            {
                tag: "backup",
                warning: M0.PlayerPresenter.RecoveredFromBackup,
                title: "Configurações recuperadas"
            },
            {
                tag: "defaults",
                warning: M0.PlayerPresenter.UsingDefaults,
                title: "Configurações voltaram ao padrão"
            }
        ];
    }

    function test_recoveryWarningsOfferReviewAndDismiss(data) {
        const host = createHost(data.warning);
        const notice = findChild(host, "preference-persistence-notice");
        const title = bandTitle(host);
        const message = bandMessage(host);
        tryVerify(function () {
            return notice.visible;
        });
        compare(notice.Accessible.role, Accessible.AlertMessage);
        compare(title.text, data.title);
        verifySafePlainText(title);
        verifySafePlainText(message);
        verify(notice.Accessible.name.includes(title.text));
        verify(notice.Accessible.name.includes(message.text));

        const review = primary(host);
        const dismiss = secondary(host);
        verify(review.visible && review.enabled);
        verify(dismiss.visible && dismiss.enabled);
        compare(review.Accessible.role, Accessible.Button);
        compare(review.Accessible.name, "Abrir configurações");
        compare(dismiss.text, "Fechar aviso");
        review.Accessible.pressAction();
        compare(host.preferencesOpened, true);
        verify(notice.visible);

        dismiss.forceActiveFocus(Qt.TabFocusReason);
        verify(dismiss.activeFocus);
        keyClick(Qt.Key_Return);
        compare(host.dismissCount, 1);
        tryVerify(function () {
            return !notice.visible && host.fallbackItem.activeFocus;
        });
    }

    function test_sessionRecoveryWarningsAreSpecificAndDismissible_data() {
        return [
            {
                tag: "backup",
                warning: M0.PlayerPresenter.RecoveredFromBackup,
                title: "Sessão recuperada",
                message: "A fila e a posição foram recuperadas de uma cópia de segurança. Confira a fila antes de tocar."
            },
            {
                tag: "defaults",
                warning: M0.PlayerPresenter.UsingDefaults,
                title: "Sessão anterior não restaurada",
                message: "Não foi possível ler a fila e a posição salvas. O RC Music abriu com a fila vazia e sem tocar nada."
            }
        ];
    }

    function test_sessionRecoveryWarningsAreSpecificAndDismissible(data) {
        const host = createHost(data.warning, M0.PlayerPresenter.SessionPersistence);
        const notice = findChild(host, "preference-persistence-notice");
        const title = bandTitle(host);
        const message = bandMessage(host);
        const dismiss = primary(host);

        verify(notice.visible);
        compare(title.text, data.title);
        compare(message.text, data.message);
        verify(!title.text.includes("Configurações"));
        verify(!message.text.includes("configurações"));
        verifySafePlainText(title);
        verifySafePlainText(message);
        // No review action: the only action is the warning's own.
        verify(!secondary(host).visible);
        compare(dismiss.text, "Fechar aviso");
        verify(dismiss.visible && dismiss.enabled);

        dismiss.Accessible.pressAction();
        compare(host.dismissCount, 1);
        compare(host.preferencesOpened, false);
    }

    function test_sessionSaveFailureOffersOnlyTheRelevantRetryAction() {
        const host = createHost(M0.PlayerPresenter.SaveFailed, M0.PlayerPresenter.SessionPersistence);
        compare(bandTitle(host).text, "Não foi possível salvar a sessão");
        verify(!secondary(host).visible);
        const retry = primary(host);
        compare(retry.text, "Tentar salvar novamente");
        verify(retry.visible && retry.enabled);
        retry.Accessible.pressAction();
        compare(host.retryCount, 1);
        compare(host.preferencesOpened, false);
    }

    function test_sessionFutureVersionNamesSessionInReplacementFlow() {
        const host = createHost(M0.PlayerPresenter.FutureVersion, M0.PlayerPresenter.SessionPersistence);
        compare(bandTitle(host).text, "Sessão de uma versão mais nova");
        verify(!secondary(host).visible);
        const replace = primary(host);
        compare(replace.text, "Substituir sessão…");
        replace.Accessible.pressAction();
        const confirmation = confirmationOf(host);
        tryVerify(function () {
            return confirmation.opened;
        });
        compare(confirmation.title, "Substituir a sessão mais nova?");
        compare(findChild(confirmation, "dialog-title").text, "Substituir a sessão mais nova?");
        compare(findChild(confirmation, "confirm-consequence").text, "A fila e a posição salvas pela versão mais nova do RC Music serão trocadas pelas atuais. Isso não pode ser desfeito.");
    }

    function test_combinedFutureVersionConfirmationNamesPreferencesAndSession() {
        const host = createHost(M0.PlayerPresenter.FutureVersion, M0.PlayerPresenter.CombinedPersistence);
        const replace = secondary(host);
        compare(replace.text, "Substituir configurações e sessão…");
        replace.Accessible.pressAction();
        const confirmation = confirmationOf(host);
        tryVerify(function () {
            return confirmation.opened;
        });
        const message = findChild(confirmation, "confirm-consequence");
        compare(message.text, "As configurações, a fila e a posição salvas pela versão mais nova do RC Music serão trocadas pelas atuais. Isso não pode ser desfeito.");
        verify(!message.text.includes(" ou "));
    }

    function test_combinedRecoveryWarningNamesBothDataSets() {
        const host = createHost(M0.PlayerPresenter.RecoveredFromBackup, M0.PlayerPresenter.CombinedPersistence);
        compare(bandTitle(host).text, "Configurações e sessão precisam de atenção");
        compare(bandMessage(host).text, "As configurações e a sessão foram recuperadas de cópias de segurança. Confira as configurações e a fila antes de continuar.");
        const review = primary(host);
        verify(review.visible && review.enabled);
        compare(review.text, "Abrir configurações");
        verify(secondary(host).visible);
        compare(secondary(host).text, "Fechar aviso");
    }

    function test_mixedFutureVersionRevealsTheOtherSourcesDefaults_data() {
        return [
            {
                tag: "future-preferences-invalid-session",
                futureScope: M0.PlayerPresenter.PreferencePersistence,
                replaceText: "Substituir configurações…",
                defaultsScope: M0.PlayerPresenter.SessionPersistence,
                defaultsTitle: "Sessão anterior não restaurada",
                reviewVisible: false
            },
            {
                tag: "invalid-preferences-future-session",
                futureScope: M0.PlayerPresenter.SessionPersistence,
                replaceText: "Substituir sessão…",
                defaultsScope: M0.PlayerPresenter.PreferencePersistence,
                defaultsTitle: "Configurações voltaram ao padrão",
                reviewVisible: true
            }
        ];
    }

    function test_mixedFutureVersionRevealsTheOtherSourcesDefaults(data) {
        const host = createHost(M0.PlayerPresenter.FutureVersion, data.futureScope);
        verify(actionWithText(host, data.replaceText));

        host.requestedWarning = M0.PlayerPresenter.UsingDefaults;
        host.requestedWarningScope = data.defaultsScope;
        compare(bandTitle(host).text, data.defaultsTitle);
        compare(actionWithText(host, "Abrir configurações") !== null, data.reviewVisible);
        verify(actionWithText(host, "Fechar aviso"));
        compare(actionWithText(host, data.replaceText), null);
    }

    function test_asyncWarningResolutionRestoresFocusWithoutStealingIt() {
        const ownedHost = createHost(M0.PlayerPresenter.SaveFailed);
        const ownedRetry = secondary(ownedHost);
        compare(ownedRetry.text, "Tentar salvar novamente");
        ownedRetry.forceActiveFocus(Qt.TabFocusReason);
        verify(ownedRetry.activeFocus);
        ownedHost.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        tryVerify(function () {
            return !ownedHost.persistenceNotice.visible && ownedHost.fallbackItem.activeFocus;
        });

        const competingHost = createHost(M0.PlayerPresenter.SaveFailed);
        const competingRetry = secondary(competingHost);
        competingRetry.forceActiveFocus(Qt.TabFocusReason);
        verify(competingRetry.activeFocus);
        competingHost.competingItem.forceActiveFocus(Qt.TabFocusReason);
        competingHost.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        tryVerify(function () {
            return !competingHost.persistenceNotice.visible && competingHost.competingItem.activeFocus;
        });

        const inactiveHost = createHost(M0.PlayerPresenter.SaveFailed);
        const inactiveRetry = secondary(inactiveHost);
        inactiveRetry.forceActiveFocus(Qt.TabFocusReason);
        verify(inactiveRetry.activeFocus);
        inactiveHost.allowInteraction = false;
        inactiveHost.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        wait(0);
        verify(!inactiveHost.persistenceNotice.visible);
        inactiveHost.allowInteraction = true;
        tryVerify(function () {
            return inactiveHost.fallbackItem.activeFocus;
        });
    }

    function test_saveFailureOffersReviewAndRetryWithoutDismiss() {
        const host = createHost(M0.PlayerPresenter.SaveFailed);
        const notice = findChild(host, "preference-persistence-notice");
        const review = primary(host);
        const retry = secondary(host);
        verify(notice.visible);
        verify(review.visible && review.enabled);
        compare(review.text, "Abrir configurações");
        verify(retry.visible && retry.enabled);
        compare(retry.text, "Tentar salvar novamente");
        compare(actionWithText(host, "Fechar aviso"), null);
        compare(actionWithText(host, "Substituir configurações…"), null);
        verifySafePlainText(bandMessage(host));

        review.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return retry.activeFocus;
        });
        // The band ends at the warning's action: the next Tab leaves it.
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return !review.activeFocus && !retry.activeFocus && host.activeFocusItem !== null;
        });
        verify(!host.persistenceNotice.containsFocusItem(host.activeFocusItem));
        retry.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryVerify(function () {
            return review.activeFocus;
        });

        retry.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(host.retryCount, 1);
        verify(notice.visible);
        review.Accessible.pressAction();
        compare(host.preferencesOpened, true);
    }

    function test_futureVersionRequiresExplicitReplacementConfirmation() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const replace = secondary(host);
        verify(replace.visible && replace.enabled);
        compare(replace.text, "Substituir configurações…");
        compare(actionWithText(host, "Fechar aviso"), null);
        compare(actionWithText(host, "Tentar salvar novamente"), null);

        replace.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        const confirmation = confirmationOf(host);
        const cancel = cancelOf(host);
        const confirm = confirmOf(host);
        tryVerify(function () {
            return confirmation.opened && cancel.activeFocus;
        });
        compare(confirmation.modal, true);
        compare(confirmation.title, "Substituir as configurações mais novas?");
        compare(findChild(confirmation, "dialog-title").Accessible.role, Accessible.Heading);
        verifySafePlainText(findChild(confirmation, "confirm-consequence"));
        compare(host.replacementCount, 0);

        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return confirm.activeFocus;
        });
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryVerify(function () {
            return confirm.activeFocus;
        });

        keyClick(Qt.Key_Escape);
        tryVerify(function () {
            return !confirmation.visible && replace.activeFocus;
        });
        compare(host.replacementCount, 0);

        replace.Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened && cancel.activeFocus;
        });
        confirm.Accessible.pressAction();
        compare(host.replacementCount, 1);
        compare(host.replacementRevisions, ["1"]);
        tryVerify(function () {
            return !confirmation.visible;
        });
    }

    function test_changedWarningIdentityRequiresNewConsent_data() {
        return [
            {
                tag: "expanded-scope",
                nextScope: M0.PlayerPresenter.CombinedPersistence,
                nextRevision: "1"
            },
            {
                tag: "other-scope",
                nextScope: M0.PlayerPresenter.SessionPersistence,
                nextRevision: "1"
            },
            {
                tag: "new-revision-same-projection",
                nextScope: M0.PlayerPresenter.PreferencePersistence,
                nextRevision: "2"
            }
        ];
    }

    function test_changedWarningIdentityRequiresNewConsent(data) {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);
        const confirm = confirmOf(host);
        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened;
        });
        confirm.forceActiveFocus(Qt.TabFocusReason);
        host.requestedWarningScope = data.nextScope;
        host.requestedWarningRevision = data.nextRevision;
        tryVerify(function () {
            return !confirmation.visible;
        });
        compare(host.replacementCount, 0);
        confirm.clicked();
        compare(host.replacementCount, 0);
        verify(!confirm.activeFocus);

        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened;
        });
        confirm.Accessible.pressAction();
        compare(host.replacementCount, 1);
        compare(host.replacementRevisions, [data.nextRevision]);
    }

    function test_confirmationConsumesConsentBeforeReentrantActivation() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);
        const confirm = confirmOf(host);
        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened;
        });
        host.reenterConfirmationOnSignal = true;
        confirm.Accessible.pressAction();
        compare(host.replacementCount, 1);
        compare(host.replacementRevisions, ["1"]);
        confirm.clicked();
        compare(host.replacementCount, 1);
    }

    function test_cancelledOpeningCannotStealFocusFromCompetingModal() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);
        const confirm = confirmOf(host);
        // Invalidate in the same turn, before the dialog finishes opening and moves the focus.
        replaceAction(host).Accessible.pressAction();
        host.allowInteraction = false;
        host.competingItem.forceActiveFocus(Qt.TabFocusReason);
        wait(0);
        verify(!confirmation.opened);
        verify(host.competingItem.activeFocus);
        // Its closing transition ends with the competing item still holding the focus.
        tryVerify(function () {
            return !confirmation.visible;
        });
        verify(host.competingItem.activeFocus);
        verify(!confirmation.opened);
        confirm.clicked();
        compare(host.replacementCount, 0);
    }

    function test_confirmationNeverStealsFocusAcrossStateOrModalChanges() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);

        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened;
        });
        host.competingItem.forceActiveFocus(Qt.TabFocusReason);
        host.allowInteraction = false;
        tryVerify(function () {
            return !confirmation.visible && host.competingItem.activeFocus;
        });
        compare(host.replacementCount, 0);

        host.allowInteraction = true;
        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened;
        });
        host.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        tryVerify(function () {
            return !confirmation.visible && host.fallbackItem.activeFocus;
        });
        compare(host.replacementCount, 0);
    }

    function test_warningIsAnnouncedWithoutLeakingDiagnostics() {
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        const host = createHost(M0.PlayerPresenter.NoPreferenceWarning);
        host.requestedWarning = M0.PlayerPresenter.SaveFailed;
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() === 1; // qmllint disable unqualified
        });
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Assertive); // qmllint disable unqualified
        const announcement = testScenarioDriver.lastAccessibleAnnouncement(); // qmllint disable unqualified
        verify(announcement.includes("configurações"));
        verify(!announcement.includes("C:"));
        verify(!announcement.toLowerCase().includes("parser"));
        verify(!announcement.toLowerCase().includes(".json"));
    }

    function test_initialRecoveryWarningIsAnnouncedOnceAndPolitely() {
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        createHost(M0.PlayerPresenter.RecoveredFromBackup);
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() === 1; // qmllint disable unqualified
        });
        compare(testScenarioDriver.lastAccessibleAnnouncementPoliteness(), Accessible.Polite); // qmllint disable unqualified
    }

    function test_warningIsAnnouncedAgainAfterSynchronousClearAndFailure() {
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        const host = createHost(M0.PlayerPresenter.NoPreferenceWarning);
        host.requestedWarning = M0.PlayerPresenter.SaveFailed;
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() === 1; // qmllint disable unqualified
        });

        host.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        host.requestedWarning = M0.PlayerPresenter.SaveFailed;
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() === 2; // qmllint disable unqualified
        });
    }

    function test_warningIsAnnouncedAgainWhenItsPersistenceScopeChanges() {
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified
        const host = createHost(M0.PlayerPresenter.SaveFailed, M0.PlayerPresenter.PreferencePersistence);
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() > 0; // qmllint disable unqualified
        });
        testScenarioDriver.clearAccessibleAnnouncements(); // qmllint disable unqualified

        host.requestedWarningScope = M0.PlayerPresenter.SessionPersistence;
        tryVerify(function () {
            return testScenarioDriver.accessibleAnnouncementCount() === 1; // qmllint disable unqualified
        });
        const announcement = testScenarioDriver.lastAccessibleAnnouncement(); // qmllint disable unqualified
        verify(announcement.includes("sessão"));
        verify(!announcement.includes("configurações"));
    }

    function test_highContrastSurfacesRemainOpaque() {
        testScenarioDriver.setHighContrast(true, false); // qmllint disable unqualified
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const contract = host.persistenceNotice.contract;
        const background = band(host).background;
        compare(background.color.a, 1);
        verify(Qt.colorEqual(background.color, contract.canvasColor));
        compare(background.border.width, 2);

        replaceAction(host).Accessible.pressAction();
        const confirmation = confirmationOf(host);
        tryVerify(function () {
            return confirmation.opened;
        });
        const confirmationBackground = confirmation.background;
        verify(confirmationBackground.visible);
        compare(confirmationBackground.color.a, 1);
        verify(Qt.colorEqual(confirmationBackground.color, contract.canvasColor));
        compare(confirmationBackground.border.width, 2);
        testScenarioDriver.setHighContrast(false, false); // qmllint disable unqualified
    }

    function test_minimumWindowKeepsEveryBannerActionVisible_data() {
        return [
            {
                tag: "preferences",
                scope: M0.PlayerPresenter.PreferencePersistence
            },
            {
                tag: "combined",
                scope: M0.PlayerPresenter.CombinedPersistence
            }
        ];
    }

    function test_minimumWindowKeepsEveryBannerActionVisible(data) {
        const host = createHost(M0.PlayerPresenter.FutureVersion, data.scope);
        const notice = findChild(host, "preference-persistence-notice");
        const review = primary(host);
        const replace = secondary(host);
        verify(review.visible && replace.visible);
        verify(notice.width > 0 && notice.height > 0);
        verify(review.width > 0 && review.height > 0);
        verify(replace.width > 0 && replace.height > 0);
        const noticePosition = notice.mapToItem(host.contentItem, 0, 0);
        const reviewPosition = review.mapToItem(host.contentItem, 0, 0);
        const replacePosition = replace.mapToItem(host.contentItem, 0, 0);
        verify(noticePosition.x >= 0 && noticePosition.y >= 0);
        verify(noticePosition.x + notice.width <= host.contentItem.width);
        verify(noticePosition.y + notice.height <= host.contentItem.height);
        verify(reviewPosition.x >= noticePosition.x && reviewPosition.y >= noticePosition.y);
        verify(replacePosition.x + replace.width <= noticePosition.x + notice.width);
        verify(replacePosition.y + replace.height <= noticePosition.y + notice.height);
        // The texts wrap inside the band instead of running past it.
        const message = bandMessage(host);
        const messagePosition = message.mapToItem(host.contentItem, 0, 0);
        verify(messagePosition.x + message.width <= noticePosition.x + notice.width);
        verify(message.lineCount > 1);
    }

    // One row per (warning, scope): the tone, both action texts, what each action emits and the whole texts.
    function test_bandMapsEachWarningToItsToneAndActions_data() {
        const preferences = M0.PlayerPresenter.PreferencePersistence;
        const session = M0.PlayerPresenter.SessionPersistence;
        const combined = M0.PlayerPresenter.CombinedPersistence;
        const recovered = M0.PlayerPresenter.RecoveredFromBackup;
        const defaults = M0.PlayerPresenter.UsingDefaults;
        const future = M0.PlayerPresenter.FutureVersion;
        const failed = M0.PlayerPresenter.SaveFailed;
        const review = "Abrir configurações";
        const dismiss = "Fechar aviso";
        const retry = "Tentar salvar novamente";
        const combinedTitle = "Configurações e sessão precisam de atenção";
        return [
            {
                tag: "preferences-recovered",
                warning: recovered,
                scope: preferences,
                tone: Shell.AuroraNotice.Info,
                title: "Configurações recuperadas",
                text: "As configurações foram recuperadas de uma cópia de segurança. Se quiser, confira se está tudo certo.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: dismiss,
                secondaryEmits: "dismiss"
            },
            {
                tag: "preferences-defaults",
                warning: defaults,
                scope: preferences,
                tone: Shell.AuroraNotice.Warning,
                title: "Configurações voltaram ao padrão",
                text: "Não foi possível ler as configurações salvas. O RC Music está usando os valores padrão.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: dismiss,
                secondaryEmits: "dismiss"
            },
            {
                tag: "preferences-future",
                warning: future,
                scope: preferences,
                tone: Shell.AuroraNotice.Warning,
                title: "Configurações de uma versão mais nova",
                text: "Estas configurações foram salvas por uma versão mais nova do RC Music. Para salvar as suas mudanças, é preciso substituí-las.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: "Substituir configurações…",
                secondaryEmits: "replace",
                question: "Substituir as configurações mais novas?",
                consequence: "As configurações salvas pela versão mais nova do RC Music serão trocadas pelas atuais. Isso não pode ser desfeito."
            },
            {
                tag: "preferences-save-failed",
                warning: failed,
                scope: preferences,
                tone: Shell.AuroraNotice.Error,
                title: "Não foi possível salvar as configurações",
                text: "Suas mudanças valem até você fechar o RC Music, mas ainda não foram salvas.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: retry,
                secondaryEmits: "retry"
            },
            {
                tag: "session-recovered",
                warning: recovered,
                scope: session,
                tone: Shell.AuroraNotice.Info,
                title: "Sessão recuperada",
                text: "A fila e a posição foram recuperadas de uma cópia de segurança. Confira a fila antes de tocar.",
                primaryText: dismiss,
                primaryEmits: "dismiss",
                secondaryText: "",
                secondaryEmits: ""
            },
            {
                tag: "session-defaults",
                warning: defaults,
                scope: session,
                tone: Shell.AuroraNotice.Warning,
                title: "Sessão anterior não restaurada",
                text: "Não foi possível ler a fila e a posição salvas. O RC Music abriu com a fila vazia e sem tocar nada.",
                primaryText: dismiss,
                primaryEmits: "dismiss",
                secondaryText: "",
                secondaryEmits: ""
            },
            {
                tag: "session-future",
                warning: future,
                scope: session,
                tone: Shell.AuroraNotice.Warning,
                title: "Sessão de uma versão mais nova",
                text: "A fila e a posição foram salvas por uma versão mais nova do RC Music. Para salvar as atuais, é preciso substituí-las.",
                primaryText: "Substituir sessão…",
                primaryEmits: "replace",
                secondaryText: "",
                secondaryEmits: "",
                question: "Substituir a sessão mais nova?",
                consequence: "A fila e a posição salvas pela versão mais nova do RC Music serão trocadas pelas atuais. Isso não pode ser desfeito."
            },
            {
                tag: "session-save-failed",
                warning: failed,
                scope: session,
                tone: Shell.AuroraNotice.Error,
                title: "Não foi possível salvar a sessão",
                text: "A fila e a posição valem até você fechar o RC Music, mas ainda não foram salvas.",
                primaryText: retry,
                primaryEmits: "retry",
                secondaryText: "",
                secondaryEmits: ""
            },
            {
                tag: "combined-recovered",
                warning: recovered,
                scope: combined,
                tone: Shell.AuroraNotice.Info,
                title: combinedTitle,
                text: "As configurações e a sessão foram recuperadas de cópias de segurança. Confira as configurações e a fila antes de continuar.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: dismiss,
                secondaryEmits: "dismiss"
            },
            {
                tag: "combined-defaults",
                warning: defaults,
                scope: combined,
                tone: Shell.AuroraNotice.Warning,
                title: combinedTitle,
                text: "Não foi possível ler as configurações e a sessão salvas. O RC Music está usando os valores padrão, com a fila vazia e sem tocar nada.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: dismiss,
                secondaryEmits: "dismiss"
            },
            {
                tag: "combined-future",
                warning: future,
                scope: combined,
                tone: Shell.AuroraNotice.Warning,
                title: combinedTitle,
                text: "As configurações e a sessão foram salvas por uma versão mais nova do RC Music. Para salvar as atuais, é preciso substituí-las.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: "Substituir configurações e sessão…",
                secondaryEmits: "replace",
                question: "Substituir configurações e sessão mais novas?",
                consequence: "As configurações, a fila e a posição salvas pela versão mais nova do RC Music serão trocadas pelas atuais. Isso não pode ser desfeito."
            },
            {
                tag: "combined-save-failed",
                warning: failed,
                scope: combined,
                tone: Shell.AuroraNotice.Error,
                title: combinedTitle,
                text: "As mudanças nas configurações e na sessão valem até você fechar o RC Music, mas ainda não foram salvas.",
                primaryText: review,
                primaryEmits: "review",
                secondaryText: retry,
                secondaryEmits: "retry"
            }
        ];
    }

    // Presses the action on a fresh host and checks that it emits exactly what the row says, and nothing else.
    function verifyActionEmits(data, actionName, expectedText, emits) {
        const host = createHost(data.warning, data.scope);
        const action = actionName === "primary" ? primary(host) : secondary(host);
        if (expectedText.length === 0) {
            verify(!action.visible);
            return;
        }
        verify(action.visible && action.enabled);
        compare(action.text, expectedText);
        compare(action.Accessible.name, expectedText);
        const confirmation = confirmationOf(host);
        action.Accessible.pressAction();
        compare(host.preferencesOpened, emits === "review");
        compare(host.dismissCount, emits === "dismiss" ? 1 : 0);
        compare(host.retryCount, emits === "retry" ? 1 : 0);
        compare(host.replacementCount, 0);
        if (emits !== "replace") {
            verify(!confirmation.visible);
            return;
        }
        tryVerify(function () {
            return confirmation.opened;
        });
        compare(confirmation.question, data.question);
        compare(confirmation.consequence, data.consequence);
        compare(findChild(confirmation, "dialog-title").text, data.question);
        compare(findChild(confirmation, "confirm-consequence").text, data.consequence);
        compare(cancelOf(host).text, "Cancelar");
        compare(confirmOf(host).text, "Substituir");
        cancelOf(host).clicked();
        tryVerify(function () {
            return !confirmation.visible;
        });
        compare(host.replacementCount, 0);
    }

    function test_bandMapsEachWarningToItsToneAndActions(data) {
        const host = createHost(data.warning, data.scope);
        const item = band(host);
        verify(item.visible);
        compare(item.tone, data.tone);
        compare(item.title, data.title);
        compare(item.text, data.text);
        compare(bandTitle(host).text, data.title);
        compare(bandMessage(host).text, data.text);
        compare(item.primaryActionText, data.primaryText);
        compare(item.secondaryActionText, data.secondaryText);
        compare(host.persistenceNotice.Accessible.name, data.title + ". " + data.text);

        verifyActionEmits(data, "primary", data.primaryText, data.primaryEmits);
        verifyActionEmits(data, "secondary", data.secondaryText, data.secondaryEmits);
    }

    function test_bandHasNoYellowBorderAndUsesSelection_data() {
        return [
            {
                tag: "info",
                warning: M0.PlayerPresenter.RecoveredFromBackup
            },
            {
                tag: "warning",
                warning: M0.PlayerPresenter.FutureVersion
            },
            {
                tag: "error",
                warning: M0.PlayerPresenter.SaveFailed
            }
        ];
    }

    function test_bandHasNoYellowBorderAndUsesSelection(data) {
        const host = createHost(data.warning);
        const contract = host.persistenceNotice.contract;
        verify(!contract.highContrast);
        const item = band(host);
        verify(item.visible);
        const background = item.background;
        verify(Qt.colorEqual(background.color, contract.selectionColor));
        compare(background.border.width, 0);
        verify(!Qt.colorEqual(background.color, contract.warningColor));
        // The band fills the root: no older surface with a warning border is left around it.
        compare(item.width, host.persistenceNotice.width);
        compare(item.height, host.persistenceNotice.height);
        compare(findChild(host, "preference-persistence-background"), null);
    }

    function test_replacementConfirmationIsDestructive() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);
        const cancel = cancelOf(host);
        const confirm = confirmOf(host);
        compare(confirmation.destructive, true);
        compare(confirmation.restoresFocus, false);
        compare(confirm.kind, Shell.AuroraButton.DangerFilled);
        compare(cancel.kind, Shell.AuroraButton.Quiet);

        replaceAction(host).Accessible.pressAction();
        tryVerify(function () {
            return confirmation.opened && cancel.activeFocus;
        });
        compare(confirmation.modal, true);
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return confirm.activeFocus;
        });
        keyClick(Qt.Key_Tab);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryVerify(function () {
            return confirm.activeFocus;
        });
        keyClick(Qt.Key_Tab, Qt.ShiftModifier);
        tryVerify(function () {
            return cancel.activeFocus;
        });
        compare(host.replacementCount, 0);
    }

    // The flag stays true from open() through the exit transition, not only while the dialog is fully open.
    function test_replacementConfirmationOpenCoversTransitions() {
        const host = createHost(M0.PlayerPresenter.FutureVersion);
        const confirmation = confirmationOf(host);
        const notice = host.persistenceNotice;
        verify(!notice.replacementConfirmationOpen);
        secondary(host).Accessible.pressAction();
        verify(confirmation.visible, "the dialog is on screen at once");
        verify(notice.replacementConfirmationOpen, "open from open(), before the enter transition ends");
        tryVerify(function () {
            return confirmation.opened;
        });
        verify(notice.replacementConfirmationOpen);
        confirmation.close();
        verify(!confirmation.opened, "closing starts the exit transition");
        verify(confirmation.visible, "still on screen while it leaves");
        verify(notice.replacementConfirmationOpen, "open until the exit transition ends");
        tryVerify(function () {
            return !confirmation.visible;
        });
        verify(!notice.replacementConfirmationOpen);
    }
    function test_hiddenBandTakesNoSpace() {
        const host = createHost(M0.PlayerPresenter.NoPreferenceWarning);
        const notice = host.persistenceNotice;
        verify(!notice.visible);
        compare(notice.implicitHeight, 0);
        host.requestedWarning = M0.PlayerPresenter.UsingDefaults;
        tryVerify(function () {
            return notice.visible && notice.implicitHeight > 0;
        });
        compare(notice.implicitHeight, band(host).implicitHeight);
        host.requestedWarning = M0.PlayerPresenter.NoPreferenceWarning;
        compare(notice.implicitHeight, 0);
    }

    // Captures of the band (slice 13): the save failure of the settings on the Home page, and the confirmation of a
    // replacement open over it, at 1440x900 and 720x520, light and dark. They are evidence for visual review; no scene
    // plays sound or uses the network, and the replacement is never confirmed.
    function test_bandCaptures_data() {
        const rows = [];
        for (const scene of ["faixa", "faixa-substituir"]) {
            for (const size of [[1440, 900], [720, 520]]) {
                for (const dark of [false, true]) {
                    rows.push({
                        tag: scene + "-" + size[0] + "-" + (dark ? "dark" : "light"),
                        scene: scene,
                        width: size[0],
                        height: size[1],
                        dark: dark
                    });
                }
            }
        }
        return rows;
    }
    function test_bandCaptures(data) {
        const driver = testScenarioDriver; // qmllint disable unqualified
        const presenter = testLocalPlayerPresenter; // qmllint disable unqualified
        const contract = testProductUiContract; // qmllint disable unqualified
        const savedTheme = presenter.themePreference;
        const theme = data.dark ? M0.PlayerPresenter.DarkTheme : M0.PlayerPresenter.LightTheme;
        driver.resetLocalScenario();
        driver.setHighContrast(false, false);
        const shell = createTemporaryObject(productShellComponent, null);
        verify(shell);
        try {
            shell.width = data.width;
            shell.height = data.height;
            verify(presenter.setThemePreference(theme) || presenter.themePreference === theme);
            tryCompare(contract, "darkTheme", data.dark);
            tryCompare(shell.contentItem, "width", data.width);
            tryCompare(shell.contentItem, "height", data.height);
            shell.requestActivate();
            tryVerify(function () {
                return shell.active;
            });
            driver.enqueueLocalSelection(["C:/Música/Lia Campos/Maré de Vidro.mp3", "C:/Música/Lia Campos/Volta na Areia.mp3"]);
            findChild(shell, "open-audio").Accessible.pressAction();
            tryCompare(presenter, "playbackState", M0.PlayerPresenter.Loading);
            driver.publishNamedLocalMetadata("Maré de Vidro", "Lia Campos", "Depois da Chuva", 246000);
            tryCompare(presenter, "currentTitle", "Maré de Vidro");
            const plays = driver.localPlayCount();
            const state = presenter.playbackState;

            // The test harness has no persistence warning to raise; the band's input stands in for the presenter's.
            const notice = findChild(shell, "preference-persistence-notice");
            notice.warningScope = M0.PlayerPresenter.PreferencePersistence;
            notice.warning = data.scene === "faixa" ? M0.PlayerPresenter.SaveFailed : M0.PlayerPresenter.FutureVersion;
            tryVerify(function () {
                return notice.visible && notice.height > 0;
            });
            const first = findChild(shell, "preference-persistence-notice-primary");
            const second = findChild(shell, "preference-persistence-notice-secondary");
            compare(first.text, "Abrir configurações");
            compare(second.text, data.scene === "faixa" ? "Tentar salvar novamente" : "Substituir configurações…");
            verify(waitForPolish(shell));
            for (const action of [first, second]) {
                const at = action.mapToItem(shell.contentItem, 0, 0);
                verify(at.x >= 0 && at.x + action.width <= data.width && at.y + action.height <= data.height, action.objectName + " is inside the window");
            }
            let confirmation = null;
            if (data.scene === "faixa-substituir") {
                second.forceActiveFocus(Qt.TabFocusReason);
                keyClick(Qt.Key_Return);
                confirmation = findChild(shell, "preference-replacement-confirmation");
                tryCompare(confirmation, "opened", true);
                tryCompare(findChild(shell, "preference-replacement-confirmation-cancel"), "activeFocus", true);
                mouseMove(findChild(confirmation.contentItem, "dialog-title"), 1, 1);
            } else {
                mouseMove(shell.contentItem, 1, data.height / 2);
            }
            Support.capturesSettled(testCase, shell.contentItem.parent);
            verify(waitForPolish(shell));
            shell.update();
            verify(waitForRendering(shell.contentItem));
            const image = grabImage(shell.contentItem);
            compare(image.width, data.width);
            compare(image.height, data.height);
            const artifact = driver.artifactPath("aurora-avisos-" + data.tag + ".png");
            if (artifact.length > 0)
                image.save(artifact);
            if (confirmation) {
                keyClick(Qt.Key_Escape);
                tryVerify(function () {
                    return !confirmation.visible;
                });
            }
            compare(driver.localPlayCount(), plays, "the captures never ask the player to play");
            compare(presenter.playbackState, state, "the captures never start or stop the audio");
        } finally {
            presenter.setThemePreference(savedTheme);
            const closing = shell;
            closing.destroy();
            tryVerify(() => !Qt.isQtObject(closing), 1000, "the window was deleted");
            driver.resetLocalScenario();
        }
    }
}
