#pragma once

#include "m0/application/DownloadAdmissionController.hpp"

#include <QCoreApplication>
#include <QFuture>
#include <QString>
#include <QStringList>

#include <filesystem>
#include <functional>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace music_player::m0 {

// Takes settled downloads off the list, one removal at a time. When their MP3
// files go too, the files move to the Recycle Bin first, on a worker thread; an
// item whose file stayed is kept. The owner steps it with poll() on its thread.
class DownloadRemoval final {
    Q_DECLARE_TR_FUNCTIONS(DownloadRemoval)

  public:
    // Runs on a worker thread. True only once the file is gone from its folder.
    using MoveToTrash = std::function<bool(const QString& path)>;
    using Source = std::optional<std::filesystem::path>;
    struct Files final {
        int count{0};
        // The song open in the player is among them; its file never goes.
        bool current{false};
    };

    // Borrows the saving owner and its service.
    DownloadRemoval(DownloadAdmissionController& controller, const DownloadService& service, MoveToTrash move_to_trash);
    // The files that go with these downloads.
    [[nodiscard]] Files files(const QStringList& job_ids, const Source& current) const;
    bool start(const QStringList& job_ids, bool delete_files, const Source& current);
    // The files that went to the Recycle Bin since the last step.
    [[nodiscard]] QStringList poll();
    [[nodiscard]] bool busy() const noexcept { return phase_ != Phase::Idle; }
    // What the last removal did, until dismissed or until the next one.
    [[nodiscard]] const QString& text() const noexcept { return text_; }
    [[nodiscard]] bool problem() const noexcept { return problem_; }
    void dismiss();

  private:
    enum class Phase { Idle, Trashing, Offering, Saving };
    using Paths = std::vector<std::pair<std::string, QString>>;
    struct Plan final {
        Paths files;
        std::vector<std::string> without_file;
        int current{0};
    };

    [[nodiscard]] Plan plan(const std::vector<std::string>& job_ids, const Source& current) const;
    void step();
    void finish(bool saved);

    DownloadAdmissionController& controller_;
    const DownloadService& service_;
    MoveToTrash move_to_trash_;
    Phase phase_{Phase::Idle};
    QFuture<QList<bool>> worker_{};
    Paths files_{};
    std::vector<std::string> job_ids_{};
    int removed_{0};
    int trashed_{0};
    int stuck_{0};
    int current_{0};
    QString text_{};
    bool problem_{false};
};

} // namespace music_player::m0
