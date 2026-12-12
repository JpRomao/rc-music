#pragma once

#include "m0/application/DownloadService.hpp"

#include <QHash>
#include <QObject>
#include <QString>

#include <filesystem>
#include <vector>

namespace music_player::m0 {
class PlaylistsBinding;
struct DownloadPlaylistChoice final {
    QString job_id{}, playlist_id{};
    bool operator==(const DownloadPlaylistChoice&) const = default;
};
// The playlists chosen for each download, in a small v1 document
// (download-playlists.json) so the choice survives a restart. A choice leaves
// the document only when the saved playlist holds the file, or when the playlist
// is gone, so a repeated delivery adds nothing twice. UI thread only; borrows
// the playlists, which must outlive it.
class DownloadPlaylists final : public QObject {
    Q_OBJECT
  public:
    static constexpr qsizetype maximum_choices = 256;
    static constexpr qsizetype maximum_file_size = 64 * 1024;
    DownloadPlaylists(PlaylistsBinding& playlists, QString config_directory, QObject* parent = nullptr);
    void choose(const QString& job_id, const QString& playlist_id);
    // Several downloads at once ("Adicionar à playlist" in the Activity selection): the files
    // already in the player join now, the others when they arrive, on top of the playlists the
    // downloads already had. False, and nothing chosen, when nothing is valid or the list has no room.
    bool add(const QString& playlist_id, const std::vector<DownloadSong>& songs);
    // "Tentar novamente" makes a new job for the same music: every choice of the old job moves.
    void moveChoice(const QString& old_job_id, const QString& new_job_id);
    // A finished download reached the queue. Jobs without a choice are ignored.
    void downloaded(const QString& job_id, const std::filesystem::path& path);
    [[nodiscard]] const std::vector<DownloadPlaylistChoice>& choices() const { return choices_; }

  private:
    PlaylistsBinding& playlists_;
    QString path_;
    std::vector<DownloadPlaylistChoice> choices_;
    QHash<QString, std::filesystem::path> files_;
    bool writable_{true}, applying_{false};
    // The form's choice replaces the job's earlier ones; the oldest leaves when the list is full.
    bool remember(DownloadPlaylistChoice choice);
    // Drops the job's file once no choice waits for it.
    void forgetFileOf(const QString& job_id);
    void load();
    void save() const;
    void apply();
};
} // namespace music_player::m0
