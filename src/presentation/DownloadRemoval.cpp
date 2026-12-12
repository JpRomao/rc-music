#include "presentation/DownloadRemoval.hpp"

#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>

namespace music_player::m0 {
namespace {
QString pathText(const std::filesystem::path& path) { return QString::fromStdU16String(path.u16string()); }
// A file opened from the command line may come with other separators.
bool samePath(std::filesystem::path left, std::filesystem::path right) {
    return pathText(left.make_preferred()).compare(pathText(right.make_preferred()), Qt::CaseInsensitive) == 0;
}
std::vector<std::string> jobIds(const QStringList& values) {
    std::vector<std::string> result;
    for (const auto& value : values)
        if (auto id = value.toStdString(); std::ranges::find(result, id) == result.end())
            result.push_back(std::move(id));
    return result;
}
} // namespace

DownloadRemoval::DownloadRemoval(DownloadAdmissionController& controller, const DownloadService& service,
                                 MoveToTrash move_to_trash)
    : controller_(controller), service_(service), move_to_trash_(std::move(move_to_trash)) {}

DownloadRemoval::Plan DownloadRemoval::plan(const std::vector<std::string>& job_ids, const Source& current,
                                            const QStringList& kept) const {
    // A file deleted outside the app frees its name for a later download, so an
    // older item may name a file that now belongs to another one.
    QStringList shared;
    for (const auto& job : service_.snapshot())
        if (std::ranges::find(job_ids, job.job_id) == job_ids.end())
            if (const auto file = service_.publishedMp3(job.job_id))
                shared.push_back(pathText(*file));
    Plan result;
    for (const auto& id : job_ids) {
        const auto file = service_.publishedMp3(id);
        const auto path = file ? pathText(*file) : QString{};
        const auto job_id = QString::fromStdString(id);
        if (!file || shared.contains(path, Qt::CaseInsensitive))
            result.without_file.push_back(id);
        else if (kept.contains(job_id) || (current && samePath(*file, *current)))
            result.kept.push_back(job_id);
        else
            result.files.emplace_back(id, path);
    }
    return result;
}

DownloadRemoval::Files DownloadRemoval::files(const QStringList& job_ids, const Source& current) const {
    const auto chosen = plan(jobIds(job_ids), current, {});
    QStringList paths;
    for (const auto& [id, path] : chosen.files)
        if (!paths.contains(path, Qt::CaseInsensitive))
            paths.push_back(path);
    return {.count = static_cast<int>(paths.size()), .kept = chosen.kept};
}

void DownloadRemoval::dismiss() {
    text_.clear();
    problem_ = false;
}

bool DownloadRemoval::start(const QStringList& job_ids, const bool delete_files, const Source& current,
                            const QStringList& kept) {
    if (busy())
        return false;
    dismiss();
    removed_ = trashed_ = stuck_ = 0;
    kept_ = 0;
    files_.clear();
    auto ids = jobIds(job_ids);
    // No file leaves for a list that could not change.
    if (!controller_.canRemove(ids)) {
        finish(false);
        return false;
    }
    job_ids_ = std::move(ids);
    delete_files_ = delete_files;
    current_ = current;
    kept_ids_ = kept;
    releasing_.clear();
    for (const auto& job : service_.snapshot())
        if (job.state == DownloadJobState::Interrupted && std::ranges::find(job_ids_, job.job_id) != job_ids_.end())
            releasing_.push_back(job.job_id);
    release_action_ = DownloadRecoveryReviewAction::DiscardPartials;
    phase_ = Phase::Releasing;
    release();
    return true;
}

void DownloadRemoval::release() {
    using Action = DownloadRecoveryReviewAction;
    while (!releasing_.empty()) {
        if (!release_.review || !release_.next_id || !release_.allowed || !release_.allowed()) {
            releasing_.clear();
            break;
        }
        auto command = DownloadRecoveryReviewCommand::InvalidRequest;
        try {
            const auto id = release_.next_id();
            command = release_action_ == Action::DiscardPartials
                          ? release_.review->startDiscardPartials(id, releasing_.front())
                          : release_.review->startConfirmPlannedWithoutFiles(id, releasing_.front());
            if (command == DownloadRecoveryReviewCommand::Accepted) {
                release_operation_ = id;
                return;
            }
        } catch (...) {
            // A worker that throws is not asked again.
            releasing_.clear();
            if (release_.failed)
                release_.failed();
            break;
        }
        // Refused: this one leaves without its files being touched.
        releasing_.pop_front();
        release_action_ = Action::DiscardPartials;
    }
    proceed();
}

void DownloadRemoval::proceed() {
    if (delete_files_) {
        auto chosen = plan(job_ids_, current_, kept_ids_);
        kept_ = chosen.kept.size();
        job_ids_ = std::move(chosen.without_file);
        files_ = std::move(chosen.files);
    }
    if (files_.empty()) {
        step();
        return;
    }
    try {
        worker_ = QtConcurrent::run([files = files_, move = move_to_trash_] {
            QList<bool> gone;
            for (const auto& [id, path] : files) {
                try {
                    gone.push_back(move(path));
                } catch (...) {
                    gone.push_back(false);
                }
            }
            return gone;
        });
        phase_ = Phase::Trashing;
    } catch (...) {
        finish(false);
    }
}

QStringList DownloadRemoval::poll() {
    QStringList trashed;
    if (phase_ == Phase::Releasing) {
        std::optional<DownloadRecoveryReviewResult> result;
        try {
            result = release_.review->poll(release_operation_);
        } catch (...) {
            releasing_.clear();
            if (release_.failed)
                release_.failed();
            proceed();
            return trashed;
        }
        if (!result)
            return trashed;
        // Unverified after a discard: the download may never have had files, so
        // its planned record is closed instead. Any other answer moves on.
        if (result->outcome == DownloadRecoveryReviewOutcome::Unverified &&
            release_action_ == DownloadRecoveryReviewAction::DiscardPartials) {
            release_action_ = DownloadRecoveryReviewAction::ConfirmPlannedWithoutFiles;
        } else {
            releasing_.pop_front();
            release_action_ = DownloadRecoveryReviewAction::DiscardPartials;
        }
        release();
        return trashed;
    }
    if (phase_ == Phase::Trashing) {
        if (!worker_.isFinished())
            return trashed;
        const auto gone = worker_.result();
        for (std::size_t index = 0; index < files_.size(); ++index) {
            const auto& [id, path] = files_[index];
            if (!gone[static_cast<qsizetype>(index)]) {
                ++stuck_;
                continue;
            }
            job_ids_.push_back(id);
            if (!trashed.contains(path, Qt::CaseInsensitive))
                trashed.push_back(path);
        }
        trashed_ = static_cast<int>(trashed.size());
        phase_ = Phase::Offering;
    }
    if (phase_ == Phase::Saving) {
        if (controller_.removalState() != DownloadRemovalState::Pending)
            finish(controller_.removalState() == DownloadRemovalState::Saved);
    } else if (phase_ == Phase::Offering) {
        step();
    }
    return trashed;
}

void DownloadRemoval::step() {
    // An item archived while its file was leaving is off the list already.
    const auto rows = service_.snapshot();
    std::erase_if(job_ids_, [&](const std::string& id) {
        return std::ranges::none_of(rows, [&](const auto& job) { return job.job_id == id; });
    });
    removed_ = static_cast<int>(job_ids_.size());
    if (job_ids_.empty()) {
        finish(true);
        return;
    }
    // A request being saved holds the history for a moment.
    const auto state = controller_.state();
    if (state == DownloadAdmissionControllerState::AdmissionPending ||
        state == DownloadAdmissionControllerState::ArchivePending) {
        phase_ = Phase::Offering;
        return;
    }
    if (controller_.removeJobs(job_ids_))
        phase_ = Phase::Saving;
    else
        finish(false);
}

void DownloadRemoval::finish(const bool saved) {
    phase_ = Phase::Idle;
    problem_ = !saved || stuck_ != 0 || kept_ != 0;
    QStringList parts;
    if (!saved && trashed_ == 0)
        parts.push_back(tr("Não foi possível remover agora. A lista continua como estava."));
    else if (!saved)
        parts.push_back(trashed_ == 1 ? tr("O arquivo foi para a Lixeira, mas não foi possível atualizar a lista. "
                                           "Remova o item de novo.")
                                      : tr("Os arquivos foram para a Lixeira, mas não foi possível atualizar a lista. "
                                           "Remova os itens de novo."));
    else if (removed_ != 0)
        parts.push_back(removed_ == 1 ? tr("1 download removido da lista.")
                                      : tr("%1 downloads removidos da lista.").arg(removed_));
    if (saved && trashed_ != 0)
        parts.push_back(trashed_ == 1 ? tr("O arquivo está na Lixeira.") : tr("Os arquivos estão na Lixeira."));
    if (stuck_ != 0)
        parts.push_back(stuck_ == 1
                            ? tr("1 arquivo não pôde ir para a Lixeira e continua na lista.")
                            : tr("%1 arquivos não puderam ir para a Lixeira e continuam na lista.").arg(stuck_));
    if (kept_ != 0)
        parts.push_back(tr("A música aberta no player não foi apagada e continua na lista."));
    text_ = parts.join(QLatin1Char{' '});
}

} // namespace music_player::m0
