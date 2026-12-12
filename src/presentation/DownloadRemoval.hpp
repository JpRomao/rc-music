#pragma once

#include "m0/application/DownloadAdmissionController.hpp"
#include "m0/ports/DownloadRecoveryReview.hpp"

#include <QCoreApplication>
#include <QFuture>
#include <QString>
#include <QStringList>

#include <cstdint>
#include <deque>
#include <filesystem>
#include <functional>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace music_player::m0 {

// Takes settled and interrupted downloads off the list, one removal at a time.
// An interrupted one first has its recovery closed by the recovery worker: the
// temporary files the app made go, a final MP3 never does, and a download that
// had no files gets its record closed. Whatever the worker answers, the row goes.
// When their MP3 files go too, the files move to the Recycle Bin first, on a
// worker thread; an item whose file stayed is kept. The owner steps it with
// poll() on its thread.
class DownloadRemoval final {
    Q_DECLARE_TR_FUNCTIONS(DownloadRemoval)

  public:
    // Runs on a worker thread. True only once the file is gone from its folder.
    using MoveToTrash = std::function<bool(const QString& path)>;
    using Source = std::optional<std::filesystem::path>;
    struct Files final {
        int count{0};
        // The downloads of the song open in the player: its file never goes.
        QStringList kept{};
    };
    // How interrupted downloads close their recovery. Without a worker, or while
    // allowed says no, they leave the list and no file is touched.
    struct Release final {
        DownloadRecoveryReview* review{nullptr};
        // The worker's operation IDs, shared with the other reviews of the page.
        std::function<std::uint64_t()> next_id{};
        std::function<bool()> allowed{};
        // The worker threw: it may still hold an operation nobody will drain.
        std::function<void()> failed{};
    };

    // Borrows the saving owner and its service.
    DownloadRemoval(DownloadAdmissionController& controller, const DownloadService& service, MoveToTrash move_to_trash);
    void setRelease(Release release) { release_ = std::move(release); }
    // The files that go with these downloads.
    [[nodiscard]] Files files(const QStringList& job_ids, const Source& current) const;
    // The files of kept stay too: what the person was told stays, even if the player has moved on.
    bool start(const QStringList& job_ids, bool delete_files, const Source& current, const QStringList& kept = {});
    // The files that went to the Recycle Bin since the last step.
    [[nodiscard]] QStringList poll();
    [[nodiscard]] bool busy() const noexcept { return phase_ != Phase::Idle; }
    // What the last removal did, until dismissed or until the next one.
    [[nodiscard]] const QString& text() const noexcept { return text_; }
    [[nodiscard]] bool problem() const noexcept { return problem_; }
    void dismiss();

  private:
    enum class Phase { Idle, Releasing, Trashing, Offering, Saving };
    using Paths = std::vector<std::pair<std::string, QString>>;
    struct Plan final {
        Paths files;
        std::vector<std::string> without_file;
        QStringList kept;
    };

    [[nodiscard]] Plan plan(const std::vector<std::string>& job_ids, const Source& current,
                            const QStringList& kept) const;
    void release();
    void proceed();
    void step();
    void finish(bool saved);

    DownloadAdmissionController& controller_;
    const DownloadService& service_;
    MoveToTrash move_to_trash_;
    Release release_{};
    Phase phase_{Phase::Idle};
    // The interrupted downloads still to close, the action asked of the first,
    // and the worker's operation for it.
    std::deque<std::string> releasing_{};
    DownloadRecoveryReviewAction release_action_{DownloadRecoveryReviewAction::DiscardPartials};
    std::uint64_t release_operation_{0};
    // What start() was asked, for after the recoveries close.
    bool delete_files_{false};
    Source current_{};
    QStringList kept_ids_{};
    QFuture<QList<bool>> worker_{};
    Paths files_{};
    std::vector<std::string> job_ids_{};
    int removed_{0};
    int trashed_{0};
    int stuck_{0};
    qsizetype kept_{0};
    QString text_{};
    bool problem_{false};
};

} // namespace music_player::m0
