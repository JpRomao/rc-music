#include "presentation/DownloadApplicationBinding.hpp"

#include "adapters/DownloadJobsModel.hpp"
#include "adapters/FileTrash.hpp"
#include "m0/application/DownloadAdmissionController.hpp"
#include "m0/domain/DownloadDirectory.hpp"
#include "m0/ports/DownloadRecoveryValidation.hpp"
#include "presentation/DownloadRemoval.hpp"
#include "presentation/PlayerPresenter.hpp"

#include <QClipboard>
#include <QDesktopServices>
#include <QDir>
#include <QElapsedTimer>
#include <QFutureWatcher>
#include <QGuiApplication>
#include <QPointer>
#include <QThread>
#include <QTimer>
#include <QUuid>
#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <limits>
#include <optional>
#include <stdexcept>
#include <utility>

namespace music_player::m0 {
namespace {
bool validPreparedPath(const std::filesystem::path& path) {
    if (path.empty() || !path.is_absolute() || path != path.lexically_normal() || path.native().size() > 30'000 ||
        std::ranges::find(path.native(), 0) != path.native().end())
        return false;
    auto extension = path.extension().native();
    for (auto& value : extension)
        if (value >= 'A' && value <= 'Z')
            value = static_cast<std::filesystem::path::value_type>(value + ('a' - 'A'));
    return extension == std::filesystem::path{".mp3"}.native();
}
bool validValidationOutcome(const DownloadRecoveryValidationOutcome outcome) {
    switch (outcome) {
    case DownloadRecoveryValidationOutcome::Validated:
    case DownloadRecoveryValidationOutcome::ImportReady:
    case DownloadRecoveryValidationOutcome::PublicationUnconfirmed:
    case DownloadRecoveryValidationOutcome::Released:
    case DownloadRecoveryValidationOutcome::Unverified:
    case DownloadRecoveryValidationOutcome::OwnedPartial:
    case DownloadRecoveryValidationOutcome::Missing:
    case DownloadRecoveryValidationOutcome::Conflict:
    case DownloadRecoveryValidationOutcome::Unreadable:
    case DownloadRecoveryValidationOutcome::HistoryMissing:
    case DownloadRecoveryValidationOutcome::HistoryInvalid:
    case DownloadRecoveryValidationOutcome::HistoryFuture:
    case DownloadRecoveryValidationOutcome::InvalidMedia:
    case DownloadRecoveryValidationOutcome::Timeout:
        return true;
    }
    return false;
}
bool validReviewOutcome(const DownloadRecoveryReviewOutcome outcome, const DownloadRecoveryReviewAction action) {
    switch (outcome) {
    case DownloadRecoveryReviewOutcome::Unverified:
    case DownloadRecoveryReviewOutcome::Missing:
    case DownloadRecoveryReviewOutcome::Conflict:
    case DownloadRecoveryReviewOutcome::Unreadable:
    case DownloadRecoveryReviewOutcome::HistoryMissing:
    case DownloadRecoveryReviewOutcome::HistoryInvalid:
    case DownloadRecoveryReviewOutcome::HistoryFuture:
        return true;
    case DownloadRecoveryReviewOutcome::OwnedFinalCandidate:
        return action != DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles;
    case DownloadRecoveryReviewOutcome::OwnedPartial:
    case DownloadRecoveryReviewOutcome::CleanupCandidate:
    case DownloadRecoveryReviewOutcome::PlannedWithoutFiles:
        return action == DownloadRecoveryReviewAction::ReviewFiles;
    case DownloadRecoveryReviewOutcome::Discarded:
        return action == DownloadRecoveryReviewAction::DiscardPartials ||
               action == DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles;
    case DownloadRecoveryReviewOutcome::DiscardIncomplete:
    case DownloadRecoveryReviewOutcome::DiscardUnconfirmed:
        return action == DownloadRecoveryReviewAction::DiscardPartials;
    case DownloadRecoveryReviewOutcome::PlannedClosureUnconfirmed:
        return action == DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles;
    }
    return false;
}
} // namespace
struct DownloadApplicationBinding::Impl {
    DownloadApplicationBinding::PlaylistAdder playlist_adder{};
    enum class ValidationPhase { Pending, Held, PreparingImport, ImportPending, Releasing };
    struct ValidationOperation final {
        std::uint64_t id;
        std::string job_id;
        ValidationPhase phase{ValidationPhase::Pending};
    };
    struct ReviewOperation final {
        std::uint64_t id;
        std::string job_id;
        DownloadRecoveryReviewAction action{DownloadRecoveryReviewAction::ReviewFiles};
    };
    struct DiscardConsent final {
        QString job_id;
        QString token;
        DownloadRecoveryReviewAction action;
    };
    struct ImportConsent final {
        QString job_id;
        QString token;
        std::uint64_t validation_id;
    };
    struct ArchiveConsent final {
        QString token;
        std::vector<DownloadJobSnapshot> jobs;
    };
    struct Projection final {
        QString status;
        QString warning;
        QString capacity;
        bool retry_startup{false};
        bool renew_namespace{false};
        bool retry_admission{false};
        bool archive_settled{false};
        bool retry_archive{false};
        bool retry_final{false};
        bool close_failed{false};
        bool remove_downloads{false};
        bool removal_busy{false};
        bool removal_problem{false};
        QString removal_text{};
        bool operator==(const Projection&) const = default;
    } projection;
    QPointer<PlayerPresenter> presenter;
    DownloadAdmissionController& controller;
    DownloadService& download_service;
    DownloadExecutionDrainCallbacks execution;
    DownloadApplicationBindingOptions options;
    DownloadJobsModel model;
    DownloadRemoval removal;
    QPointer<QObject> lyrics;
    QString default_directory;
    QString selected_directory;
    QString checking_directory;
    QString directory_status;
    bool directory_problem{};
    std::function<bool(const QString&)> validate_directory;
    std::function<void(QString)> select_directory;
    QFutureWatcher<bool> directory_check;
    bool directory_pending{};
    bool open_checked_directory{};
    QTimer timer;
    QElapsedTimer elapsed;
    std::int64_t last_now{0};
    bool gate_attached{false};
    bool operating{false};
    bool closing{false};
    bool before_shutdown_in_progress{false};
    bool before_shutdown_completed{false};
    bool controller_tick_in_progress{false};
    bool execution_shutdown_requested{false};
    bool execution_stopped{false};
    bool explicit_loss_accepted{false};
    bool poll_failed{false};
    // Retries not saved yet: the job that failed and the request that replaces it.
    std::vector<std::pair<std::string, std::string>> unsaved_retries{};
    std::uint64_t review_operation_id{0};
    std::optional<ReviewOperation> review_operation{};
    bool review_shutdown_requested{false};
    bool review_stopped{false};
    bool review_unavailable{false};
    std::uint64_t consent_revision{0};
    std::optional<DiscardConsent> discard_consent{};
    std::optional<ImportConsent> import_consent{};
    std::optional<ArchiveConsent> archive_consent{};
    DownloadRecoveryReviewAction uncertain_review_action{DownloadRecoveryReviewAction::ReviewFiles};
    std::uint64_t validation_operation_id{0};
    std::optional<ValidationOperation> validation_operation{};
    bool validation_shutdown_requested{false};
    bool validation_stopped{false};
    bool validation_unavailable{false};

    bool reviewBusy() const noexcept { return !review_stopped && (review_operation || review_unavailable); }
    bool validationBusy() const noexcept {
        return !validation_stopped && (validation_operation || validation_unavailable);
    }
    bool recoveryBusy() const noexcept { return reviewBusy() || validationBusy(); }

    Impl(DownloadApplicationBinding& binding, PlayerPresenter& player, DownloadAdmissionController& admission,
         DownloadService& service, DownloadExecutionDrainCallbacks drain, DownloadApplicationBindingOptions settings)
        : presenter(&player), controller(admission), download_service(service), execution(std::move(drain)),
          options(std::move(settings)), model(service, &binding),
          removal(
              admission, service,
              options.move_to_trash ? options.move_to_trash
                                    : [](const QString& file) { return moveFileToTrash(file); }),
          timer(&binding) {
        review_stopped = options.recovery_review == nullptr;
        validation_stopped = options.recovery_validation == nullptr;
        elapsed.start();
        timer.setInterval(25);
    }
};
DownloadApplicationBinding::DownloadApplicationBinding(PlayerPresenter& presenter,
                                                       DownloadAdmissionController& controller,
                                                       DownloadService& service,
                                                       DownloadExecutionDrainCallbacks execution,
                                                       DownloadApplicationBindingOptions options, QObject* parent)
    : QObject(parent),
      impl_(std::make_unique<Impl>(*this, presenter, controller, service, std::move(execution), std::move(options))) {
    if (QThread::currentThread() != thread() || presenter.thread() != thread() || !impl_->execution.shutdown ||
        !impl_->execution.stopped)
        throw std::invalid_argument{"download binding requires same-thread owner and complete drain callbacks"};
    // An interrupted download closes its recovery on the same worker as the
    // page's reviews, and only when one of those could start too.
    impl_->removal.setRelease({.review = impl_->options.recovery_review,
                               .next_id = [this] { return ++impl_->review_operation_id; },
                               .allowed =
                                   [this] {
                                       const auto& value = *impl_;
                                       return !value.closing && !value.review_unavailable && !value.recoveryBusy() &&
                                              value.review_operation_id != std::numeric_limits<std::uint64_t>::max() &&
                                              !value.download_service.hasActiveExecution();
                                   },
                               .failed = [this] { failReview(); }});
    connect(&impl_->timer, &QTimer::timeout, this, &DownloadApplicationBinding::poll);
    connect(&impl_->directory_check, &QFutureWatcher<bool>::finished, this, [this] {
        auto& value = *impl_;
        const auto directory = std::exchange(value.checking_directory, QString{});
        const bool open = value.open_checked_directory;
        value.directory_pending = false;
        if (value.closing || !value.presenter || value.presenter->exiting())
            return;
        const QPointer<DownloadApplicationBinding> guard{this};
        if (!value.directory_check.result()) {
            value.directory_problem = true;
            value.directory_status =
                open ? tr("A pasta de downloads está indisponível.")
                     : tr("Escolha uma pasta deste computador em que o RC Music possa gravar, na mesma unidade da "
                          "pasta de downloads padrão.");
        } else if (open) {
            const auto url = QUrl::fromLocalFile(directory);
            const bool opened =
                value.options.open_folder ? value.options.open_folder(url) : QDesktopServices::openUrl(url);
            if (!guard)
                return;
            value.directory_problem = !opened;
            value.directory_status = opened ? QString{} : tr("Não foi possível abrir a pasta de downloads.");
        } else {
            const auto selection =
                directory.compare(value.default_directory, Qt::CaseInsensitive) == 0 ? QString{} : directory;
            value.selected_directory = selection;
            value.select_directory(selection);
            value.directory_problem = false;
            value.directory_status = tr("Pasta definida para os próximos downloads.");
            static_cast<void>(value.presenter->setDownloadDirectory(selection.toStdString()));
            if (!guard)
                return;
        }
        emit downloadDirectoryChanged();
    });
    refreshProjection();
}
DownloadApplicationBinding::~DownloadApplicationBinding() {
    impl_->timer.stop();
    // An unused gate can detach; a gate that has begun remains installed with
    // its expired QPointer returning Failed, never silently approving exit.
    if (impl_->gate_attached && impl_->presenter)
        static_cast<void>(impl_->presenter->setExitPreparationCallbacks({}));
}
void DownloadApplicationBinding::configureDownloadDirectory(QString default_directory,
                                                            std::function<bool(const QString&)> validator,
                                                            std::function<void(QString)> select) {
    auto& value = *impl_;
    if (value.validate_directory || default_directory.isEmpty() || !validator || !select || !value.presenter)
        return;
    value.default_directory = QDir::fromNativeSeparators(default_directory);
    value.selected_directory = QString::fromStdString(value.presenter->preferences().download_directory);
    value.validate_directory = std::move(validator);
    value.select_directory = std::move(select);
    value.select_directory(value.selected_directory);
    emit downloadDirectoryChanged();
}
QUrl DownloadApplicationBinding::downloadDirectory() const {
    const auto& value = *impl_;
    const auto& path = value.selected_directory.isEmpty() ? value.default_directory : value.selected_directory;
    return path.isEmpty() ? QUrl{} : QUrl::fromLocalFile(path);
}
QString DownloadApplicationBinding::downloadDirectoryText() const {
    return QDir::toNativeSeparators(downloadDirectory().toLocalFile());
}
QString DownloadApplicationBinding::downloadDirectoryStatus() const { return impl_->directory_status; }
bool DownloadApplicationBinding::downloadDirectoryPending() const { return impl_->directory_pending; }
bool DownloadApplicationBinding::downloadDirectoryProblem() const { return impl_->directory_problem; }
bool DownloadApplicationBinding::setDownloadDirectory(const QUrl& url) {
    auto& value = *impl_;
    if (QThread::currentThread() != thread() || !value.validate_directory || value.directory_pending || value.closing ||
        !value.presenter || value.presenter->exiting())
        return false;
    auto directory = QDir::fromNativeSeparators(url.toLocalFile());
    if (directory.size() > 3 && directory.endsWith(QLatin1Char('/')))
        directory.chop(1);
    const auto bytes = directory.toStdString();
    if (!url.isLocalFile() || !url.host().isEmpty() || url.hasQuery() || url.hasFragment() ||
        !validDownloadDirectory(bytes) || QString::fromStdString(bytes) != directory) {
        value.directory_problem = true;
        value.directory_status =
            tr("Escolha uma pasta deste computador em que o RC Music possa gravar, na mesma unidade da "
               "pasta de downloads padrão.");
        emit downloadDirectoryChanged();
        return false;
    }
    return inspectDownloadDirectory(std::move(directory), false);
}
bool DownloadApplicationBinding::openDownloadDirectory() {
    return inspectDownloadDirectory(downloadDirectory().toLocalFile(), true);
}
bool DownloadApplicationBinding::inspectDownloadDirectory(QString directory, const bool open) {
    auto& value = *impl_;
    if (QThread::currentThread() != thread() || !value.validate_directory || value.directory_pending ||
        directory.isEmpty() || value.closing || !value.presenter || value.presenter->exiting())
        return false;
    try {
        const auto validate = value.validate_directory;
        value.checking_directory = directory;
        value.open_checked_directory = open;
        value.directory_pending = true;
        value.directory_problem = false;
        value.directory_status.clear();
        value.directory_check.setFuture(QtConcurrent::run([validate, directory = std::move(directory)] {
            try {
                return validate(directory);
            } catch (...) {
                return false;
            }
        }));
    } catch (...) {
        value.directory_pending = false;
        value.directory_problem = true;
        value.directory_status = tr("Não foi possível verificar a pasta de downloads.");
        emit downloadDirectoryChanged();
        return false;
    }
    emit downloadDirectoryChanged();
    return true;
}
QString DownloadApplicationBinding::importConsentJobId() const {
    return impl_->import_consent ? impl_->import_consent->job_id : QString{};
}
QString DownloadApplicationBinding::importConsentToken() const {
    return impl_->import_consent ? impl_->import_consent->token : QString{};
}
void DownloadApplicationBinding::invalidateImportConsent() {
    if (!impl_->import_consent)
        return;
    impl_->import_consent.reset();
    emit importConsentChanged();
}
bool DownloadApplicationBinding::canImportForJob(const QString& job_id) const {
    if (!impl_->gate_attached || impl_->closing || impl_->validation_unavailable || !impl_->validation_operation ||
        impl_->validation_operation->phase != Impl::ValidationPhase::Held ||
        impl_->validation_operation->job_id != job_id.toStdString() || impl_->review_operation ||
        impl_->controller.state() != DownloadAdmissionControllerState::Ready)
        return false;
    for (int row = 0; row < impl_->model.rowCount(); ++row) {
        const auto index = impl_->model.index(row, 0);
        if (impl_->model.data(index, DownloadJobsModel::JobIdRole).toString() == job_id)
            return impl_->model.data(index, DownloadJobsModel::CanImportRecoveredRole).toBool();
    }
    return false;
}
bool DownloadApplicationBinding::requestRecoveredImport(const QString& job_id) {
    if (QThread::currentThread() != thread() || impl_->operating ||
        impl_->consent_revision == std::numeric_limits<std::uint64_t>::max() || !canImportForJob(job_id))
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    invalidateDiscardConsent();
    if (!guard)
        return false;
    if (!impl_->closing) {
        impl_->import_consent =
            Impl::ImportConsent{job_id, QString::number(++impl_->consent_revision), impl_->validation_operation->id};
        emit importConsentChanged();
        if (!guard)
            return false;
    }
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && impl_->import_consent.has_value();
}
void DownloadApplicationBinding::cancelRecoveredImportConfirmation(const QString& job_id, const QString& token) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->import_consent ||
        impl_->import_consent->job_id != job_id || impl_->import_consent->token != token)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    invalidateImportConsent();
    if (!guard)
        return;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
}
bool DownloadApplicationBinding::confirmRecoveredImport(const QString& job_id, const QString& token) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->import_consent ||
        impl_->import_consent->job_id != job_id || impl_->import_consent->token != token || !canImportForJob(job_id) ||
        impl_->import_consent->validation_id != impl_->validation_operation->id)
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto id = impl_->validation_operation->id;
    const auto trusted_job_id = impl_->validation_operation->job_id;
    impl_->operating = true;
    invalidateImportConsent();
    if (!guard)
        return false;
    const bool eligible = !impl_->closing && impl_->download_service.canImportRecovered(trusted_job_id);
    if (!guard)
        return false;
    bool accepted = false;
    if (eligible && !impl_->closing) {
        impl_->validation_operation->phase = Impl::ValidationPhase::PreparingImport;
        const bool projected = impl_->model.beginRecoveredImportPreparation(job_id);
        if (!guard)
            return false;
        bool uncertain = false;
        if (projected && !impl_->closing) {
            try {
                const auto command = impl_->options.recovery_validation->prepareImport(id);
                accepted = command == DownloadRecoveryValidationCommand::Accepted;
                uncertain = !accepted && command != DownloadRecoveryValidationCommand::Busy;
            } catch (...) {
                uncertain = true;
            }
        }
        if (!guard)
            return false;
        if (uncertain) {
            failValidation();
            if (!guard)
                return false;
        } else if (!accepted) {
            impl_->validation_operation->phase = Impl::ValidationPhase::Held;
            static_cast<void>(impl_->model.finishRecoveredImport(job_id, DownloadImportState::Failed));
            if (!guard)
                return false;
        }
    }
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && accepted;
}
void DownloadApplicationBinding::pollRecoveredImport() {
    if (!impl_->validation_operation || impl_->validation_operation->phase != Impl::ValidationPhase::ImportPending)
        return;
    const auto operation = *impl_->validation_operation;
    const auto status = impl_->download_service.recoveredImportState(operation.job_id);
    if (status == DownloadImportState::Pending)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto result = status.value_or(DownloadImportState::Failed);
    impl_->validation_operation->phase =
        result == DownloadImportState::Committed ? Impl::ValidationPhase::Releasing : Impl::ValidationPhase::Held;
    if (!impl_->validation_unavailable) {
        static_cast<void>(impl_->model.finishRecoveredImport(QString::fromStdString(operation.job_id), result));
        if (!guard)
            return;
    }
    if (result == DownloadImportState::Committed && !impl_->validation_unavailable) {
        bool accepted = false;
        try {
            accepted = impl_->options.recovery_validation->release(operation.id);
        } catch (...) {
        }
        if (!guard)
            return;
        if (!accepted)
            failValidation();
    }
}
bool DownloadApplicationBinding::canValidateForJob(const QString& job_id) const {
    if (!impl_->gate_attached || impl_->closing || impl_->validation_unavailable || impl_->recoveryBusy() ||
        !impl_->options.recovery_validation || impl_->download_service.hasActiveExecution() ||
        impl_->controller.state() != DownloadAdmissionControllerState::Ready)
        return false;
    for (int row = 0; row < impl_->model.rowCount(); ++row) {
        const auto index = impl_->model.index(row, 0);
        if (impl_->model.data(index, DownloadJobsModel::JobIdRole).toString() == job_id &&
            impl_->model.data(index, DownloadJobsModel::CanValidateMediaRole).toBool()) {
            const auto jobs = impl_->download_service.snapshot();
            return std::ranges::any_of(jobs, [&](const DownloadJobSnapshot& job) {
                return job.state == DownloadJobState::Interrupted && QString::fromStdString(job.job_id) == job_id;
            });
        }
    }
    return false;
}
bool DownloadApplicationBinding::validateMedia(const QString& job_id) {
    if (QThread::currentThread() != thread() || impl_->operating ||
        impl_->validation_operation_id == std::numeric_limits<std::uint64_t>::max() || !canValidateForJob(job_id))
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto id = ++impl_->validation_operation_id;
    const auto trusted_job_id = job_id.toStdString();
    auto* const validation = impl_->options.recovery_validation;
    impl_->operating = true;
    impl_->validation_operation = Impl::ValidationOperation{id, trusted_job_id};
    invalidateDiscardConsent();
    if (!guard)
        return false;
    const bool projected = impl_->model.beginValidation(job_id);
    if (!guard)
        return false;
    bool accepted = false;
    bool uncertain = false;
    if (projected && !impl_->closing) {
        try {
            const auto command = validation->startValidation(id, trusted_job_id);
            accepted = command == DownloadRecoveryValidationCommand::Accepted;
            uncertain = !accepted && command != DownloadRecoveryValidationCommand::Busy;
        } catch (...) {
            uncertain = true;
        }
    }
    if (!guard)
        return false;
    if (uncertain) {
        failValidation();
        if (!guard)
            return false;
    } else if (!accepted) {
        impl_->validation_operation.reset();
        static_cast<void>(impl_->model.finishValidation(job_id, DownloadRecoveryValidationOutcome::Unreadable));
        if (!guard)
            return false;
    }
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && accepted;
}
bool DownloadApplicationBinding::releaseValidation(const QString& job_id) {
    if (QThread::currentThread() != thread() || impl_->operating || impl_->closing || impl_->validation_unavailable ||
        !impl_->validation_operation || impl_->review_operation ||
        impl_->validation_operation->job_id != job_id.toStdString() ||
        impl_->validation_operation->phase == Impl::ValidationPhase::Releasing)
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto id = impl_->validation_operation->id;
    const auto previous_phase = impl_->validation_operation->phase;
    impl_->operating = true;
    invalidateImportConsent();
    if (!guard)
        return false;
    impl_->validation_operation->phase = Impl::ValidationPhase::Releasing;
    const bool projected = impl_->model.beginValidationRelease(job_id);
    if (!guard)
        return false;
    if (!projected)
        impl_->validation_operation->phase = previous_phase;
    bool accepted = false;
    if (projected && !impl_->closing) {
        try {
            accepted = impl_->options.recovery_validation->release(id);
        } catch (...) {
            accepted = false;
        }
        if (!guard)
            return false;
        if (!accepted)
            failValidation();
        if (!guard)
            return false;
    }
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && accepted;
}
void DownloadApplicationBinding::shutdownValidation() {
    if ((!impl_->closing && !impl_->validation_unavailable) || !impl_->options.recovery_validation ||
        impl_->validation_shutdown_requested)
        return;
    if (impl_->validation_operation && impl_->download_service.recoveredImportState(
                                           impl_->validation_operation->job_id) == DownloadImportState::Pending)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    // A shutdown can release the retained proof before exit is committed. A
    // failed final save may keep the panel visible; its approval must retire
    // before the worker can drop that proof, including a late success result.
    impl_->model.setValidationUnavailable();
    if (!guard)
        return;
    try {
        impl_->options.recovery_validation->shutdown();
        if (guard)
            impl_->validation_shutdown_requested = true;
    } catch (...) {
        if (guard)
            impl_->poll_failed = true;
    }
}
void DownloadApplicationBinding::pollValidation() {
    if (impl_->validation_operation && impl_->validation_operation->phase == Impl::ValidationPhase::ImportPending) {
        pollRecoveredImport();
        return;
    }
    if (!impl_->validation_operation || (impl_->validation_operation->phase == Impl::ValidationPhase::Held &&
                                         !impl_->closing && !impl_->validation_unavailable))
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto operation = *impl_->validation_operation;
    std::optional<DownloadRecoveryValidationResult> result;
    bool failed = false;
    try {
        result = impl_->options.recovery_validation->poll(operation.id);
    } catch (...) {
        failed = true;
    }
    if (!guard || (!failed && !result))
        return;
    const bool retiring = impl_->closing || impl_->validation_unavailable;
    if (failed || result->operation_id != operation.id || result->job_id != operation.job_id ||
        !validValidationOutcome(result->outcome) ||
        (result->outcome == DownloadRecoveryValidationOutcome::ImportReady ? !validPreparedPath(result->trusted_mp3)
                                                                           : !result->trusted_mp3.empty()) ||
        (!retiring && ((result->outcome == DownloadRecoveryValidationOutcome::Validated &&
                        operation.phase != Impl::ValidationPhase::Pending) ||
                       ((result->outcome == DownloadRecoveryValidationOutcome::ImportReady ||
                         result->outcome == DownloadRecoveryValidationOutcome::PublicationUnconfirmed) &&
                        operation.phase != Impl::ValidationPhase::PreparingImport) ||
                       (result->outcome == DownloadRecoveryValidationOutcome::Released &&
                        operation.phase != Impl::ValidationPhase::Releasing)))) {
        failValidation();
        return;
    }
    if (result->outcome == DownloadRecoveryValidationOutcome::ImportReady) {
        if (retiring) {
            impl_->validation_operation->phase = Impl::ValidationPhase::Held;
            return;
        }
        impl_->validation_operation->phase = Impl::ValidationPhase::ImportPending;
        const auto projected_job_id = QString::fromStdString(operation.job_id);
        const bool projected = impl_->model.beginRecoveredImportHandoff(projected_job_id);
        if (!guard)
            return;
        if (projected && !impl_->closing) {
            static_cast<void>(impl_->download_service.beginRecoveredImport(
                operation.job_id, result->trusted_mp3, [guard, id = operation.id] {
                    return guard && !guard->impl_->closing && !guard->impl_->validation_unavailable &&
                           guard->impl_->validation_operation && guard->impl_->validation_operation->id == id &&
                           guard->impl_->validation_operation->phase == Impl::ValidationPhase::ImportPending;
                }));
            if (!guard)
                return;
            pollRecoveredImport();
        } else {
            impl_->validation_operation->phase = Impl::ValidationPhase::Held;
        }
        return;
    }
    if (result->outcome == DownloadRecoveryValidationOutcome::Validated)
        impl_->validation_operation->phase = Impl::ValidationPhase::Held;
    else
        impl_->validation_operation.reset();
    if (!retiring)
        static_cast<void>(impl_->model.finishValidation(QString::fromStdString(operation.job_id), result->outcome));
}
void DownloadApplicationBinding::failValidation() {
    const QPointer<DownloadApplicationBinding> guard{this};
    if (!impl_->validation_unavailable) {
        impl_->validation_unavailable = true;
        invalidateDiscardConsent();
        if (!guard)
            return;
        invalidateImportConsent();
        if (!guard)
            return;
        impl_->model.setValidationUnavailable();
        if (!guard)
            return;
    }
    // An exception does not prove rejection or release. Retain the correlation
    // until the worker acknowledges terminal drain or physical shutdown.
    shutdownValidation();
}
QAbstractItemModel* DownloadApplicationBinding::jobsModel() const { return &impl_->model; }
QObject* DownloadApplicationBinding::lyrics() const { return impl_->lyrics.data(); }
void DownloadApplicationBinding::setLyrics(QObject* value) {
    if (impl_->lyrics == value)
        return;
    impl_->lyrics = value;
    if (value)
        connect(value, &QObject::destroyed, this, [this] { emit stateChanged(); });
    emit stateChanged();
}
void DownloadApplicationBinding::finishPublishedLyricsReview(const QString& job_id) {
    if (impl_->closing || !impl_->download_service.finishPublishedLyricsReview(job_id.toStdString()))
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    // The projected job fields stay the same, but the archive selection may expand.
    invalidateArchiveConsent();
    if (guard)
        refreshProjection();
}
QString DownloadApplicationBinding::statusText() const { return impl_->projection.status; }
QString DownloadApplicationBinding::warningText() const { return impl_->projection.warning; }
QString DownloadApplicationBinding::historyCapacityText() const { return impl_->projection.capacity; }
bool DownloadApplicationBinding::canRetryStartup() const { return impl_->projection.retry_startup; }
bool DownloadApplicationBinding::canRenewNamespace() const { return impl_->projection.renew_namespace; }
bool DownloadApplicationBinding::canRetryAdmission() const { return impl_->projection.retry_admission; }
bool DownloadApplicationBinding::canArchiveSettled() const { return impl_->projection.archive_settled; }
bool DownloadApplicationBinding::canRetryArchive() const { return impl_->projection.retry_archive; }
bool DownloadApplicationBinding::canRetryFinalSave() const { return impl_->projection.retry_final; }
bool DownloadApplicationBinding::canCloseAfterFinalSaveFailure() const { return impl_->projection.close_failed; }
bool DownloadApplicationBinding::canRemoveDownloads() const { return impl_->projection.remove_downloads; }
bool DownloadApplicationBinding::removalBusy() const { return impl_->projection.removal_busy; }
QString DownloadApplicationBinding::removalText() const { return impl_->projection.removal_text; }
bool DownloadApplicationBinding::removalProblem() const { return impl_->projection.removal_problem; }
QString DownloadApplicationBinding::discardConsentJobId() const {
    return impl_->discard_consent ? impl_->discard_consent->job_id : QString{};
}
QString DownloadApplicationBinding::discardConsentToken() const {
    return impl_->discard_consent ? impl_->discard_consent->token : QString{};
}
bool DownloadApplicationBinding::discardConsentWithoutFiles() const {
    return impl_->discard_consent &&
           impl_->discard_consent->action == DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles;
}
void DownloadApplicationBinding::invalidateDiscardConsent() {
    if (!impl_->discard_consent)
        return;
    impl_->discard_consent.reset();
    emit discardConsentChanged();
}
std::optional<DownloadRecoveryReviewAction>
DownloadApplicationBinding::discardActionForJob(const QString& job_id) const {
    if (!impl_->gate_attached || impl_->closing || impl_->review_unavailable || impl_->recoveryBusy() ||
        !impl_->options.recovery_review || impl_->download_service.hasActiveExecution() ||
        impl_->controller.state() != DownloadAdmissionControllerState::Ready)
        return std::nullopt;
    for (int row = 0; row < impl_->model.rowCount(); ++row) {
        const auto index = impl_->model.index(row, 0);
        if (impl_->model.data(index, DownloadJobsModel::JobIdRole).toString() == job_id &&
            impl_->model.data(index, DownloadJobsModel::CanDiscardPartialsRole).toBool()) {
            return impl_->model.data(index, DownloadJobsModel::RecoveryWithoutFilesRole).toBool()
                       ? DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles
                       : DownloadRecoveryReviewAction::DiscardPartials;
        }
    }
    return std::nullopt;
}
bool DownloadApplicationBinding::requestDiscardPartials(const QString& job_id) {
    if (QThread::currentThread() != thread() || impl_->operating ||
        impl_->consent_revision == std::numeric_limits<std::uint64_t>::max())
        return false;
    const auto action = discardActionForJob(job_id);
    if (!action)
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    impl_->discard_consent = Impl::DiscardConsent{job_id, QString::number(++impl_->consent_revision), *action};
    emit discardConsentChanged();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && impl_->discard_consent.has_value();
}
void DownloadApplicationBinding::cancelDiscardPartialsConfirmation(const QString& job_id, const QString& token) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->discard_consent ||
        impl_->discard_consent->job_id != job_id || impl_->discard_consent->token != token)
        return;
    impl_->operating = true;
    const QPointer<DownloadApplicationBinding> guard{this};
    invalidateDiscardConsent();
    if (!guard)
        return;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
}
bool DownloadApplicationBinding::confirmDiscardPartials(const QString& job_id, const QString& token) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->discard_consent ||
        impl_->discard_consent->job_id != job_id || impl_->discard_consent->token != token ||
        discardActionForJob(job_id) != impl_->discard_consent->action)
        return false;
    const auto trusted_job_id = impl_->discard_consent->job_id;
    const auto action = impl_->discard_consent->action;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    invalidateDiscardConsent();
    if (!guard)
        return false;
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing) {
        beginShutdown();
        return false;
    }
    return startReviewAction(trusted_job_id, action);
}
bool DownloadApplicationBinding::reviewFiles(const QString& job_id) {
    return startReviewAction(job_id, DownloadRecoveryReviewAction::ReviewFiles);
}
bool DownloadApplicationBinding::startReviewAction(const QString& job_id, const DownloadRecoveryReviewAction action) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->gate_attached || impl_->closing ||
        !impl_->options.recovery_review || impl_->review_unavailable || impl_->recoveryBusy() ||
        impl_->removal.busy() || impl_->review_operation_id == std::numeric_limits<std::uint64_t>::max() ||
        impl_->download_service.hasActiveExecution() ||
        impl_->controller.state() != DownloadAdmissionControllerState::Ready)
        return false;
    if (action != DownloadRecoveryReviewAction::ReviewFiles && discardActionForJob(job_id) != action)
        return false;
    const auto jobs = impl_->download_service.snapshot();
    const auto found = std::ranges::find_if(jobs, [&](const DownloadJobSnapshot& job) {
        return job.state == DownloadJobState::Interrupted && QString::fromStdString(job.job_id) == job_id;
    });
    if (found == jobs.end())
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto id = ++impl_->review_operation_id;
    const auto trusted_job_id = found->job_id;
    const auto projected_job_id = QString::fromStdString(trusted_job_id);
    auto* const review = impl_->options.recovery_review;
    impl_->operating = true;
    invalidateDiscardConsent();
    if (!guard)
        return false;
    impl_->review_operation = Impl::ReviewOperation{id, trusted_job_id, action};
    const bool projected = impl_->model.beginReview(projected_job_id, action);
    if (!guard)
        return false;
    bool accepted = false;
    bool failed = false;
    if (projected && !impl_->closing) {
        try {
            auto command = DownloadRecoveryReviewCommand::InvalidRequest;
            switch (action) {
            case DownloadRecoveryReviewAction::ReviewFiles:
                command = review->startReview(id, trusted_job_id);
                break;
            case DownloadRecoveryReviewAction::DiscardPartials:
                command = review->startDiscardPartials(id, trusted_job_id);
                break;
            case DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles:
                command = review->startConfirmPlannedWithoutFiles(id, trusted_job_id);
                break;
            }
            accepted = command == DownloadRecoveryReviewCommand::Accepted;
            failed =
                command != DownloadRecoveryReviewCommand::Accepted && command != DownloadRecoveryReviewCommand::Busy;
        } catch (...) {
            failed = true;
        }
    }
    if (!guard)
        return false;
    if (failed) {
        failReview();
        if (!guard)
            return false;
    } else if (!accepted) {
        impl_->review_operation.reset();
        static_cast<void>(impl_->model.finishReview(projected_job_id, DownloadRecoveryReviewOutcome::Unreadable));
        if (!guard)
            return false;
    }
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && accepted;
}

void DownloadApplicationBinding::shutdownReview() {
    if ((!impl_->closing && !impl_->review_unavailable) || !impl_->options.recovery_review ||
        impl_->review_shutdown_requested)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    auto* const review = impl_->options.recovery_review;
    try {
        review->shutdown();
        if (guard)
            impl_->review_shutdown_requested = true;
    } catch (...) {
        if (guard)
            impl_->poll_failed = true;
    }
}

void DownloadApplicationBinding::failReview() {
    const QPointer<DownloadApplicationBinding> guard{this};
    if (!impl_->review_unavailable) {
        impl_->review_unavailable = true;
        invalidateDiscardConsent();
        if (!guard)
            return;
        impl_->model.setReviewUnavailable();
        if (!guard)
            return;
        if (impl_->review_operation) {
            const auto action = impl_->review_operation->action;
            impl_->uncertain_review_action = action;
            auto outcome = DownloadRecoveryReviewOutcome::Unreadable;
            if (action == DownloadRecoveryReviewAction::DiscardPartials)
                outcome = DownloadRecoveryReviewOutcome::DiscardUnconfirmed;
            if (action == DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles)
                outcome = DownloadRecoveryReviewOutcome::PlannedClosureUnconfirmed;
            static_cast<void>(
                impl_->model.finishReview(QString::fromStdString(impl_->review_operation->job_id), outcome));
        }
        if (!guard)
            return;
    }
    // start may have admitted before throwing; poll may still own a completion.
    // Never invent rejection or lose the only ID that can drain that slot.
    shutdownReview();
}

void DownloadApplicationBinding::pollReview() {
    if (!impl_->review_operation)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    const auto operation = *impl_->review_operation;
    auto* const review = impl_->options.recovery_review;
    std::optional<DownloadRecoveryReviewResult> result;
    bool failed = false;
    try {
        result = review->poll(operation.id);
    } catch (...) {
        failed = true;
    }
    if (!guard || (!failed && !result))
        return;
    if (failed || result->operation_id != operation.id || result->job_id != operation.job_id ||
        result->action != operation.action || !validReviewOutcome(result->outcome, operation.action)) {
        failReview();
        return;
    }
    impl_->review_operation.reset();
    if (impl_->review_unavailable)
        return;
    if (!impl_->closing && result->outcome == DownloadRecoveryReviewOutcome::Discarded)
        static_cast<void>(impl_->download_service.settleRecoveredDiscard(operation.job_id));
    static_cast<void>(impl_->model.finishReview(QString::fromStdString(operation.job_id), result->outcome));
}

bool DownloadApplicationBinding::start() {
    if (QThread::currentThread() != thread() || impl_->operating || impl_->closing || impl_->gate_attached ||
        !impl_->presenter || impl_->controller.state() != DownloadAdmissionControllerState::NotStarted)
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    if (!impl_->presenter->setExitPreparationCallbacks(
            {.begin =
                 [guard] {
                     if (guard)
                         guard->beginShutdown();
                 },
             .poll = [guard] { return guard ? guard->pollExitPreparation() : ExitPreparationState::Failed; }}))
        return false;
    impl_->gate_attached = true;
    impl_->operating = true;
    const bool accepted = impl_->controller.start();
    if (!guard)
        return false;
    if (impl_->options.automatic_polling)
        impl_->timer.start();
    refreshProjection();
    if (!guard)
        return false;
    impl_->operating = false;
    if (impl_->closing)
        beginShutdown();
    return guard && accepted;
}

bool DownloadApplicationBinding::requestClosure() {
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->closing = true;
    if (impl_->before_shutdown_completed)
        return true;
    if (impl_->before_shutdown_in_progress)
        return false;
    impl_->before_shutdown_in_progress = true;
    try {
        // Retain the callable independently: prompt closure may reenter or
        // destroy the binding. No controller drain precedes its return.
        const auto before_shutdown = impl_->execution.before_shutdown;
        if (before_shutdown)
            before_shutdown();
        if (!guard)
            return false;
        impl_->before_shutdown_completed = true;
        impl_->before_shutdown_in_progress = false;
        return true;
    } catch (...) {
        if (guard) {
            impl_->before_shutdown_in_progress = false;
            impl_->poll_failed = true;
            // The hook has unwound. Seal a tick already on the core stack so
            // its successor predicate closes, but keep ingress closure pending
            // and forbid further ticks/exit until a healthy hook retry.
            if (impl_->controller_tick_in_progress)
                impl_->controller.shutdown();
        }
        return false;
    }
}

void DownloadApplicationBinding::beginShutdown() {
    if (QThread::currentThread() != thread())
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    const bool already_operating = impl_->operating;
    impl_->operating = true;
    if (!requestClosure()) {
        if (!guard || already_operating)
            return;
        refreshProjection();
        if (guard)
            impl_->operating = false;
        return;
    }
    // Ingress closure must return before model/consent notifications. Withdraw
    // retry even during a nested projection callback, not only on the next poll.
    impl_->model.setDownloadRetryStatuses({});
    if (!guard)
        return;
    invalidateDiscardConsent();
    if (!guard)
        return;
    invalidateImportConsent();
    if (!guard)
        return;
    invalidateArchiveConsent();
    if (!guard)
        return;
    // The controller explicitly accepts a nested shutdown intent. Publish it
    // even during our poll so its same-tick successor start predicate closes.
    impl_->controller.shutdown();
    if (!guard)
        return;
    if (already_operating)
        return;
    if (!impl_->execution_shutdown_requested) {
        try {
            const auto shutdown = impl_->execution.shutdown;
            shutdown();
            if (!guard)
                return;
            impl_->execution_shutdown_requested = true;
        } catch (...) {
            if (guard)
                impl_->poll_failed = true;
        }
    }
    if (!guard)
        return;
    shutdownReview();
    if (!guard)
        return;
    shutdownValidation();
    if (!guard)
        return;
    impl_->operating = false;
    poll();
}

void DownloadApplicationBinding::poll() {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->gate_attached)
        return;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    const auto pause_for_closure = [&] {
        if (!guard)
            return;
        refreshProjection();
        if (guard)
            impl_->operating = false;
    };
    bool clock_healthy = false;
    try {
        const auto clock = impl_->options.now_ms;
        const auto now = clock ? clock() : impl_->elapsed.elapsed();
        if (!guard)
            return;
        if (now < 0 || now < impl_->last_now)
            throw std::runtime_error{"download clock is not monotonic"};
        impl_->last_now = now;
        clock_healthy = true;
    } catch (...) {
        if (!guard)
            return;
        if (!requestClosure()) {
            pause_for_closure();
            return;
        }
    }
    impl_->poll_failed = !clock_healthy;
    // A nested player exit can request closure while a controller port is on
    // the stack. Apply it here/on the next outer tick before starting successors.
    if (impl_->closing) {
        if (!requestClosure()) {
            pause_for_closure();
            return;
        }
        impl_->controller.shutdown();
    }
    if (!guard)
        return;
    if (impl_->closing && !impl_->execution_shutdown_requested) {
        try {
            const auto shutdown = impl_->execution.shutdown;
            shutdown();
            if (!guard)
                return;
            impl_->execution_shutdown_requested = true;
        } catch (...) {
            if (!guard)
                return;
            impl_->poll_failed = true;
        }
    }
    shutdownReview();
    if (!guard)
        return;
    shutdownValidation();
    if (!guard)
        return;
    try {
        impl_->controller_tick_in_progress = true;
        impl_->controller.tick(impl_->last_now, !impl_->recoveryBusy());
    } catch (...) {
        if (!guard)
            return;
        impl_->controller_tick_in_progress = false;
        impl_->poll_failed = true;
        if (!requestClosure()) {
            pause_for_closure();
            return;
        }
    }
    if (!guard)
        return;
    impl_->controller_tick_in_progress = false;
    // A nested exit may have failed to close ingress while the core tick was
    // on the stack. Do not visit any further outward ports until it succeeds.
    if (impl_->closing && !requestClosure()) {
        pause_for_closure();
        return;
    }
    pollReview();
    if (!guard)
        return;
    pollValidation();
    if (!guard)
        return;
    shutdownReview();
    if (!guard)
        return;
    shutdownValidation();
    if (!guard)
        return;
    // Do not recurse into another tick when closure arrived during a port call.
    if (impl_->closing)
        impl_->controller.shutdown();
    if (!guard)
        return;
    // Observing stopped is prompt, not a wait. Keep native drain/failures visible
    // after a reversible player exit is cancelled; only a healthy observation
    // can clear the warning or project the whole component as stopped.
    if (impl_->closing && impl_->execution_shutdown_requested) {
        try {
            const auto stopped = impl_->execution.stopped;
            const bool observed = stopped();
            if (!guard)
                return;
            impl_->execution_stopped = observed;
        } catch (...) {
            if (!guard)
                return;
            impl_->execution_stopped = false;
            impl_->poll_failed = true;
        }
    }
    if (impl_->review_shutdown_requested) {
        auto* const review = impl_->options.recovery_review;
        try {
            const bool observed = review->stopped();
            if (!guard)
                return;
            impl_->review_stopped = observed;
        } catch (...) {
            if (!guard)
                return;
            impl_->review_stopped = false;
            if (impl_->closing)
                impl_->poll_failed = true;
        }
    }
    if (impl_->validation_shutdown_requested) {
        try {
            const bool observed = impl_->options.recovery_validation->stopped();
            if (!guard)
                return;
            impl_->validation_stopped = observed;
            if (observed)
                impl_->validation_operation.reset();
        } catch (...) {
            if (!guard)
                return;
            impl_->validation_stopped = false;
            if (impl_->closing)
                impl_->poll_failed = true;
        }
    }
    const auto trashed = impl_->removal.poll();
    impl_->model.refresh();
    if (guard) {
        refreshProjection();
        if (guard)
            impl_->operating = false;
    }
    if (guard)
        announceSavedRetries();
    if (guard && !trashed.isEmpty())
        emit downloadFilesTrashed(trashed);
}
void DownloadApplicationBinding::announceSavedRetries() {
    std::vector<std::pair<QString, QString>> saved;
    std::erase_if(impl_->unsaved_retries, [&](const auto& retry) {
        const auto result = impl_->controller.poll(retry.second);
        if (!result || result->error != DownloadSubmissionError::None || result->job_ids.empty())
            return false;
        saved.emplace_back(QString::fromStdString(retry.first), QString::fromStdString(result->job_ids.front()));
        return true;
    });
    const QPointer<DownloadApplicationBinding> guard{this};
    for (const auto& [old_job, new_job] : saved)
        if (guard)
            emit downloadRetried(old_job, new_job);
}

ExitPreparationState DownloadApplicationBinding::pollExitPreparation() {
    if (QThread::currentThread() != thread() || !impl_->gate_attached)
        return ExitPreparationState::Failed;
    if (impl_->operating)
        return ExitPreparationState::Pending;
    const QPointer<DownloadApplicationBinding> guard{this};
    poll();
    if (!guard)
        return ExitPreparationState::Failed;
    if (!impl_->before_shutdown_completed || impl_->before_shutdown_in_progress)
        return impl_->poll_failed ? ExitPreparationState::Failed : ExitPreparationState::Pending;
    if (impl_->poll_failed || impl_->controller.state() == DownloadAdmissionControllerState::FinalSaveFailed)
        return ExitPreparationState::Failed;
    if (impl_->removal.busy())
        return ExitPreparationState::Pending;
    if (!impl_->controller.stopped() || !impl_->execution_shutdown_requested)
        return ExitPreparationState::Pending;
    if (!impl_->execution_stopped || !impl_->review_stopped || !impl_->validation_stopped)
        return ExitPreparationState::Pending;
    const auto saved = impl_->controller.saveStatus();
    if (saved && *saved != DownloadCheckpointSaveStatus::Saved && !impl_->explicit_loss_accepted)
        return ExitPreparationState::Failed;
    // No save was required when closing a blocked/not-yet-loaded startup. The
    // controller preserves existing bytes and only drains its native resources.
    return ExitPreparationState::Ready;
}

bool DownloadApplicationBinding::performControl(const std::function<bool()>& action) {
    if (QThread::currentThread() != thread() || impl_->operating || !impl_->gate_attached)
        return false;
    const QPointer<DownloadApplicationBinding> guard{this};
    impl_->operating = true;
    const bool accepted = action();
    if (!guard)
        return false;
    refreshProjection();
    if (guard)
        impl_->operating = false;
    return accepted;
}
bool DownloadApplicationBinding::retryStartup() {
    return performControl([this] { return !impl_->closing && impl_->controller.retryStartup(); });
}
bool DownloadApplicationBinding::renewNamespace() {
    return performControl([this] {
        return !impl_->closing &&
               impl_->controller.startupRecoveryAction() == DownloadStartupRecoveryAction::RenewNamespace &&
               impl_->controller.renewStartupNamespace();
    });
}
bool DownloadApplicationBinding::retryAdmission() {
    return performControl([this] { return !impl_->closing && impl_->controller.retryAdmission(); });
}
bool DownloadApplicationBinding::retryDownload(const QString& job_id) {
    if (job_id.isEmpty() || job_id.size() > 64)
        return false;
    return performControl([this, &job_id] {
        if (impl_->closing || impl_->poll_failed || impl_->recoveryBusy() || impl_->archive_consent ||
            impl_->discard_consent || impl_->import_consent)
            return false;
        const QPointer<DownloadApplicationBinding> guard{this};
        auto request_id = QUuid::createUuid().toString(QUuid::WithoutBraces).toStdString();
        const auto result = impl_->controller.retryDownload(job_id.toStdString(), request_id);
        if (!guard)
            return false;
        const bool pending = result.state == DownloadAdmissionState::Pending;
        if (pending)
            impl_->unsaved_retries.emplace_back(job_id.toStdString(), std::move(request_id));
        impl_->model.refresh();
        return pending;
    });
}
std::vector<DownloadSong> DownloadApplicationBinding::songs() const { return impl_->download_service.songs(); }
void DownloadApplicationBinding::setPlaylistAdder(PlaylistAdder adder) { impl_->playlist_adder = std::move(adder); }
static std::vector<DownloadSong> songsOf(const std::vector<DownloadSong>& songs, const QStringList& job_ids) {
    std::vector<DownloadSong> chosen;
    for (const auto& job_id : job_ids) {
        const auto song = std::ranges::find(songs, job_id.toStdString(), &DownloadSong::job_id);
        if (song != songs.end() && std::ranges::find(chosen, song->job_id, &DownloadSong::job_id) == chosen.end())
            chosen.push_back(*song);
    }
    return chosen;
}
QStringList DownloadApplicationBinding::songJobs(const QStringList& job_ids) const {
    QStringList jobs;
    for (const auto& song : songsOf(songs(), job_ids))
        jobs.push_back(QString::fromStdString(song.job_id));
    return jobs;
}
bool DownloadApplicationBinding::addToPlaylist(const QStringList& job_ids, const QString& playlist_id) {
    auto chosen = songsOf(songs(), job_ids);
    if (chosen.empty() || playlist_id.isEmpty() || !impl_->playlist_adder)
        return false;
    try {
        return impl_->playlist_adder(playlist_id, std::move(chosen));
    } catch (...) {
        return false;
    }
}
void DownloadApplicationBinding::setSongTitles(QHash<QString, QString> titles) {
    impl_->model.setSongTitles(std::move(titles));
}
QString DownloadApplicationBinding::downloadInformation(const QString& job_id) const {
    if (QThread::currentThread() != thread())
        return {};
    return impl_->model.downloadInformation(job_id);
}
bool DownloadApplicationBinding::copyDownloadInformation(const QString& job_id) {
    return performControl([this, &job_id] {
        const auto information = downloadInformation(job_id);
        if (information.isEmpty())
            return false;
        const auto copy = impl_->options.copy_information;
        try {
            if (copy)
                return copy(information);
            auto* const clipboard = QGuiApplication::clipboard();
            if (!clipboard)
                return false;
            clipboard->setText(information, QClipboard::Clipboard);
            return true;
        } catch (...) {
            return false;
        }
    });
}
bool DownloadApplicationBinding::archiveActionsAllowed() const {
    return impl_->gate_attached && !impl_->closing && !impl_->poll_failed && !impl_->review_operation &&
           !impl_->validation_operation && !impl_->discard_consent && !impl_->import_consent && !impl_->removal.busy();
}
bool DownloadApplicationBinding::removalAllowed() const {
    // A request still being saved only delays the removal; one that failed to
    // save holds the history, so no file may leave before it.
    const auto state = impl_->controller.state();
    return archiveActionsAllowed() && !impl_->archive_consent &&
           (state == DownloadAdmissionControllerState::Ready ||
            state == DownloadAdmissionControllerState::AdmissionPending);
}
bool DownloadApplicationBinding::removeDownloads(const QStringList& job_ids, const bool delete_files,
                                                 const QStringList& kept) {
    return performControl([this, &job_ids, delete_files, &kept] {
        if (!removalAllowed() || !impl_->presenter)
            return false;
        const QPointer<DownloadApplicationBinding> guard{this};
        const bool accepted = impl_->removal.start(job_ids, delete_files, impl_->presenter->currentLocalSource(), kept);
        return guard && accepted;
    });
}
QVariantMap DownloadApplicationBinding::removableFiles(const QStringList& job_ids) const {
    if (QThread::currentThread() != thread() || !impl_->presenter)
        return {};
    const auto files = impl_->removal.files(job_ids, impl_->presenter->currentLocalSource());
    return {{QStringLiteral("count"), files.count}, {QStringLiteral("kept"), files.kept}};
}
void DownloadApplicationBinding::dismissRemovalText() {
    static_cast<void>(performControl([this] {
        impl_->removal.dismiss();
        return true;
    }));
}
QString DownloadApplicationBinding::archiveConsentToken() const {
    return impl_->archive_consent ? impl_->archive_consent->token : QString{};
}
void DownloadApplicationBinding::invalidateArchiveConsent() {
    if (!impl_->archive_consent)
        return;
    impl_->archive_consent.reset();
    emit archiveConsentChanged();
}
bool DownloadApplicationBinding::requestArchiveConfirmation() {
    return performControl([this] {
        if (!archiveActionsAllowed() || impl_->archive_consent || !impl_->controller.canArchiveSettled() ||
            impl_->consent_revision == std::numeric_limits<std::uint64_t>::max())
            return false;
        impl_->archive_consent =
            Impl::ArchiveConsent{QString::number(++impl_->consent_revision), impl_->download_service.snapshot()};
        const QPointer<DownloadApplicationBinding> guard{this};
        emit archiveConsentChanged();
        return guard && !impl_->closing && impl_->archive_consent.has_value();
    });
}
bool DownloadApplicationBinding::confirmArchive(const QString& token) {
    return performControl([this, &token] {
        if (!impl_->archive_consent || impl_->archive_consent->token != token)
            return false;
        if (!archiveActionsAllowed() || !impl_->controller.canArchiveSettled() ||
            impl_->archive_consent->jobs != impl_->download_service.snapshot()) {
            invalidateArchiveConsent();
            return false;
        }
        // Consume consent before offering the save. Announce it after the
        // offer so synchronous observers cannot replace the reviewed plan.
        impl_->archive_consent.reset();
        const QPointer<DownloadApplicationBinding> guard{this};
        const bool accepted = impl_->controller.archiveSettled();
        if (guard)
            emit archiveConsentChanged();
        return guard && accepted;
    });
}
void DownloadApplicationBinding::cancelArchiveConfirmation(const QString& token) {
    static_cast<void>(performControl([this, &token] {
        if (!impl_->archive_consent || impl_->archive_consent->token != token)
            return false;
        invalidateArchiveConsent();
        return true;
    }));
}
bool DownloadApplicationBinding::retryArchive() {
    return performControl([this] { return archiveActionsAllowed() && impl_->controller.retryArchive(); });
}
bool DownloadApplicationBinding::retryFinalSave() {
    return performControl([this] { return impl_->closing && impl_->controller.retryFinalSave(); });
}
bool DownloadApplicationBinding::closeAfterFinalSaveFailure() {
    return performControl([this] {
        const QPointer<DownloadApplicationBinding> guard{this};
        if (!impl_->closing || !impl_->controller.closeAfterFinalSaveFailure())
            return false;
        if (!guard)
            return false;
        impl_->explicit_loss_accepted = true;
        return true;
    });
}

void DownloadApplicationBinding::refreshProjection() {
    const QPointer<DownloadApplicationBinding> guard{this};
    QHash<QString, DownloadRetryStatus> retry_statuses;
    const bool retry_available = impl_->gate_attached && !impl_->closing && !impl_->poll_failed &&
                                 !impl_->recoveryBusy() && !impl_->archive_consent && !impl_->discard_consent &&
                                 !impl_->import_consent;
    for (const auto& job : impl_->download_service.snapshot())
        retry_statuses.insert(QString::fromStdString(job.job_id),
                              retry_available ? impl_->controller.downloadRetryStatus(job.job_id)
                                              : DownloadRetryStatus::Unavailable);
    impl_->model.setDownloadRetryStatuses(std::move(retry_statuses));
    if (!guard)
        return;
    if (impl_->closing && !impl_->before_shutdown_completed) {
        // A failed ingress closure freezes the controller and consent model.
        // Publish only the blocked-exit notice; never query recovery ports or
        // invalidate consent before the outer closure callback has returned.
        auto next = impl_->projection;
        next.warning = tr("Não foi possível confirmar o andamento dos downloads. O encerramento permanece bloqueado.");
        next.retry_startup = false;
        next.renew_namespace = false;
        next.retry_admission = false;
        next.archive_settled = false;
        next.retry_archive = false;
        next.retry_final = false;
        next.close_failed = false;
        if (next != impl_->projection) {
            impl_->projection = std::move(next);
            emit stateChanged();
        }
        return;
    }
    bool discard_supported = false;
    if (impl_->gate_attached && impl_->options.recovery_review && !impl_->review_unavailable) {
        try {
            discard_supported = impl_->options.recovery_review->supportsDiscardPartials();
        } catch (...) {
            failReview();
        }
        if (!guard)
            return;
    }
    impl_->model.setDiscardSupported(discard_supported);
    if (!guard)
        return;
    impl_->model.setReviewAvailable(impl_->gate_attached && !impl_->closing && !impl_->review_unavailable &&
                                    impl_->options.recovery_review && !impl_->validationBusy() &&
                                    !impl_->download_service.hasActiveExecution() &&
                                    impl_->controller.state() == DownloadAdmissionControllerState::Ready &&
                                    impl_->review_operation_id != std::numeric_limits<std::uint64_t>::max());
    if (!guard)
        return;
    // Releasing an existing proof must stay possible while a different
    // download waits for its admission checkpoint.
    const bool can_start_validation = impl_->controller.state() == DownloadAdmissionControllerState::Ready &&
                                      impl_->validation_operation_id != std::numeric_limits<std::uint64_t>::max();
    impl_->model.setValidationAvailable(impl_->gate_attached && !impl_->closing && !impl_->validation_unavailable &&
                                        impl_->options.recovery_validation && !impl_->reviewBusy() &&
                                        !impl_->download_service.hasActiveExecution() &&
                                        (impl_->validation_operation || can_start_validation));
    if (!guard)
        return;
    const bool import_available = impl_->gate_attached && !impl_->closing && !impl_->validation_unavailable &&
                                  impl_->validation_operation &&
                                  impl_->validation_operation->phase == Impl::ValidationPhase::Held &&
                                  impl_->controller.state() == DownloadAdmissionControllerState::Ready &&
                                  impl_->download_service.canImportRecovered(impl_->validation_operation->job_id);
    if (!guard)
        return;
    impl_->model.setRecoveredImportAvailable(import_available);
    if (!guard)
        return;
    // Model notifications can synchronously request exit. Withdraw capabilities
    // again before publishing the rest of that same projection.
    if (impl_->closing) {
        impl_->model.setReviewAvailable(false);
        if (!guard)
            return;
        impl_->model.setValidationAvailable(false);
        if (!guard)
            return;
        impl_->model.setRecoveredImportAvailable(false);
        if (!guard)
            return;
    }
    if (impl_->import_consent && (!canImportForJob(impl_->import_consent->job_id) || !impl_->validation_operation ||
                                  impl_->import_consent->validation_id != impl_->validation_operation->id))
        invalidateImportConsent();
    if (!guard)
        return;
    if (impl_->discard_consent && discardActionForJob(impl_->discard_consent->job_id) != impl_->discard_consent->action)
        invalidateDiscardConsent();
    if (!guard)
        return;
    if (impl_->archive_consent && (!archiveActionsAllowed() || !impl_->controller.canArchiveSettled() ||
                                   impl_->archive_consent->jobs != impl_->download_service.snapshot()))
        invalidateArchiveConsent();
    if (!guard)
        return;
    Impl::Projection next;
    const auto state = impl_->controller.state();
    const auto startup_action = impl_->controller.startupRecoveryAction();
    const auto* presenter = impl_->presenter.data();
    const bool retiring_imports = presenter && presenter->downloadImportRetirementPending();
    switch (state) {
    case DownloadAdmissionControllerState::NotStarted:
        next.status = tr("Downloads ainda não inicializados");
        break;
    case DownloadAdmissionControllerState::Loading:
        next.status = tr("Carregando histórico de downloads");
        break;
    case DownloadAdmissionControllerState::Ready:
        if (impl_->recoveryBusy())
            next.status = tr("Novos downloads aguardam a liberação dos arquivos em recuperação");
        else if (retiring_imports)
            next.status = tr("Aguardando a sessão liberar vagas para adicionar à fila");
        else
            next.status = tr("Histórico de downloads carregado");
        if (retiring_imports && presenter->preferenceWarning() == PlayerPresenter::PreferenceWarning::SaveFailed &&
            (presenter->persistenceWarningScope() == PlayerPresenter::PersistenceWarningScope::SessionPersistence ||
             presenter->persistenceWarningScope() == PlayerPresenter::PersistenceWarningScope::CombinedPersistence))
            next.warning = tr("As vagas para adicionar à fila continuam reservadas. Use Tentar salvar novamente "
                              "no aviso sobre a sessão.");
        break;
    case DownloadAdmissionControllerState::AdmissionPending:
        next.status = impl_->download_service.hasUnconfirmedRestoredQueue() ? tr("Preparando a retomada dos downloads")
                                                                            : tr("Confirmando solicitação de download");
        break;
    case DownloadAdmissionControllerState::AdmissionFailed:
        if (impl_->download_service.hasUnconfirmedRestoredQueue()) {
            next.status = tr("Fila de downloads aguardando retomada");
            next.warning = tr("Não foi possível confirmar a retomada. Tente novamente.");
        } else {
            next.status = tr("A solicitação ainda não foi confirmada");
            next.warning = tr("Não foi possível salvar o pedido. O download só começa depois que ele for salvo.");
        }
        break;
    case DownloadAdmissionControllerState::ArchivePending:
        next.status = tr("Salvando o arquivamento de pedidos encerrados");
        break;
    case DownloadAdmissionControllerState::ArchiveFailed:
        next.status = tr("O arquivamento ainda não foi confirmado");
        next.warning = tr("Não foi possível confirmar o arquivamento. A lista continua como estava.");
        break;
    case DownloadAdmissionControllerState::RemovalPending:
        next.status = tr("Tirando downloads da lista");
        break;
    case DownloadAdmissionControllerState::Blocked:
        next.status = tr("Downloads bloqueados para preservar o histórico");
        if (startup_action == DownloadStartupRecoveryAction::ReloadSession)
            next.warning = tr("Feche e abra o RC Music novamente para conferir a fila. Tentar carregar o histórico não "
                              "resolve isso. Nada foi apagado.");
        else if (startup_action == DownloadStartupRecoveryAction::RenewNamespace)
            next.warning = tr("Não foi possível conferir o histórico de downloads. Use Recuperar histórico para "
                              "verificar novamente. Nada será apagado.");
        else if (startup_action == DownloadStartupRecoveryAction::ReviewHistory)
            next.warning = tr("O histórico de downloads não bate com o que entrou na fila. Nada foi apagado, mas novos "
                              "downloads ficam bloqueados até esses históricos serem revisados.");
        else
            next.warning = tr("Não foi possível conferir o histórico. Nada foi apagado.");
        break;
    case DownloadAdmissionControllerState::Stopping:
        next.status = tr("Encerrando downloads e salvando o histórico");
        break;
    case DownloadAdmissionControllerState::Stopped:
        next.status = impl_->execution_stopped && impl_->review_stopped && impl_->validation_stopped
                          ? tr("Downloads encerrados")
                          : tr("Finalizando encerramento dos downloads");
        break;
    case DownloadAdmissionControllerState::FinalSaveFailed:
        next.status = tr("Não foi possível salvar o histórico");
        next.warning = tr("Tente salvar novamente ou saia sem salvar o histórico.");
        break;
    }
    const auto saved = impl_->controller.saveStatus();
    if (state == DownloadAdmissionControllerState::Stopped && saved && *saved != DownloadCheckpointSaveStatus::Saved)
        next.warning = tr("O histórico final não foi confirmado; o último estado salvo foi mantido.");
    if (next.warning.isEmpty()) {
        const auto recovery = impl_->controller.recoveryReport();
        if (!recovery.session_only_job_ids.empty())
            next.warning = tr("Registros de faixas adicionadas sem download correspondente foram mantidos.");
        else if (std::any_of(recovery.items.begin(), recovery.items.end(), [](const DownloadRecoveryItem& item) {
                     return item.disposition == DownloadRecoveryDisposition::Unconfirmed ||
                            item.disposition == DownloadRecoveryDisposition::Interrupted;
                 }))
            next.warning = tr("Há downloads interrompidos para revisão. Eles não serão retomados automaticamente.");
    }
    if (impl_->poll_failed)
        next.warning = tr("Não foi possível confirmar o andamento dos downloads. O encerramento permanece bloqueado.");
    else if (impl_->review_unavailable) {
        switch (impl_->uncertain_review_action) {
        case DownloadRecoveryReviewAction::DiscardPartials:
            next.warning = tr("O descarte de temporários não foi confirmado. Reinicie o RC Music para verificar "
                              "novamente; não é possível afirmar o que foi removido ou salvo.");
            break;
        case DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles:
            next.warning = tr("O encerramento sem arquivos não foi confirmado no histórico. Reinicie o RC Music "
                              "para verificar novamente.");
            break;
        case DownloadRecoveryReviewAction::ReviewFiles:
            next.warning = tr("A verificação de arquivos foi interrompida. Reinicie o RC Music para tentar "
                              "novamente. Nada foi apagado.");
            break;
        }
    } else if (impl_->validation_unavailable)
        next.warning = tr("A validação do MP3 foi interrompida. Reinicie o RC Music para verificar novamente; "
                          "não há confirmação de que a faixa entrou na fila nem de que o arquivo foi liberado.");
    next.capacity = impl_->projection.capacity;
    if (state == DownloadAdmissionControllerState::Ready ||
        state == DownloadAdmissionControllerState::AdmissionPending ||
        state == DownloadAdmissionControllerState::AdmissionFailed ||
        state == DownloadAdmissionControllerState::ArchivePending ||
        state == DownloadAdmissionControllerState::ArchiveFailed ||
        state == DownloadAdmissionControllerState::RemovalPending) {
        const auto capacity = impl_->download_service.capacity();
        next.capacity = tr("%1/%2 pedidos · %3/%4 itens · %5/%6 bytes de pedidos")
                            .arg(static_cast<qulonglong>(capacity.requests))
                            .arg(static_cast<qulonglong>(capacity.max_requests))
                            .arg(static_cast<qulonglong>(capacity.jobs))
                            .arg(static_cast<qulonglong>(capacity.max_jobs))
                            .arg(static_cast<qulonglong>(capacity.retained_request_bytes))
                            .arg(static_cast<qulonglong>(capacity.max_retained_request_bytes));
        if (state == DownloadAdmissionControllerState::Ready && next.warning.isEmpty()) {
            if (capacity.requests >= capacity.max_requests)
                next.warning = tr("O histórico chegou ao limite de downloads. Arquive os encerrados para pedir novos.");
            else if (capacity.jobs >= capacity.max_jobs)
                next.warning = tr("O histórico chegou ao limite de itens. Arquive os encerrados para pedir novos.");
            else if (capacity.retained_request_bytes >= capacity.max_retained_request_bytes)
                next.warning = tr("O histórico chegou ao limite de dados. Arquive os encerrados para pedir novos.");
        }
    }
    next.retry_startup = !impl_->closing && startup_action == DownloadStartupRecoveryAction::RetryCheckpoint;
    next.renew_namespace = !impl_->closing && startup_action == DownloadStartupRecoveryAction::RenewNamespace;
    next.retry_admission = !impl_->closing && state == DownloadAdmissionControllerState::AdmissionFailed;
    next.archive_settled = archiveActionsAllowed() && impl_->controller.canArchiveSettled();
    next.retry_archive = archiveActionsAllowed() && impl_->controller.canRetryArchive();
    next.retry_final = impl_->closing && state == DownloadAdmissionControllerState::FinalSaveFailed;
    next.close_failed = next.retry_final;
    next.remove_downloads = removalAllowed();
    next.removal_busy = impl_->removal.busy();
    next.removal_problem = impl_->removal.problem();
    next.removal_text = impl_->removal.text();
    if (next == impl_->projection)
        return;
    impl_->projection = std::move(next);
    emit stateChanged();
}
} // namespace music_player::m0
