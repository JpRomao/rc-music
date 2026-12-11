#pragma once

#include "m0/domain/LocalFileQueue.hpp"

#include <QAbstractListModel>
#include <QByteArray>
#include <QHash>
#include <QList>
#include <QModelIndex>
#include <QObject>
#include <QString>
#include <QVariant>

#include <cstdint>
#include <functional>
#include <optional>
#include <span>

namespace music_player::m0 {

class LocalQueueListModel final : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(bool loaded READ loaded NOTIFY loadedChanged)

  public:
    enum Role {
        OrderIndexRole = Qt::UserRole + 1,
        OccurrenceIdRole,
        SemanticKeyRole,
        PresentationFormRole,
        FileNameRole,
        TitleRole,
        ArtistRole,
        AlbumRole,
        DurationMsRole,
        AvailableRole,
        ErrorCodeRole,
        ArtworkSourceRole,
    };
    Q_ENUM(Role)

    struct SongNames final {
        QString title;
        QString artist;
        QString album;
    };
    // What is known about a file without reading it; empty leaves the row with the file name.
    using NameSource = std::function<std::optional<SongNames>(const std::filesystem::path&)>;

    explicit LocalQueueListModel(QObject* parent = nullptr);

    [[nodiscard]] bool loaded() const noexcept;
    // Cover source base (`image://queueart/`); empty hides every cover.
    void setArtworkBase(const QString& base);
    // For the rows made from now on. No I/O: it runs once per row.
    void setNameSource(NameSource source);
    // Asks the source again for every row of `items` that is here, except the one the player names itself.
    void refreshNames(std::span<const LocalFileQueueItem> items, std::optional<LocalQueueOccurrenceId> except);
    [[nodiscard]] bool replace(const LocalFileQueue& queue);
    [[nodiscard]] bool append(std::span<const LocalFileQueueItem> source_items);
    // Trusted owner only: prepare/validate/reserve before the non-throwing commit,
    // then publish Qt insertion signals. Owner/model must outlive row callbacks;
    // those callbacks must not throw or destroy the model during its transaction.
    [[nodiscard]] bool appendWithCommit(std::span<const LocalFileQueueItem> source_items,
                                        const std::function<void()>& commit);
    [[nodiscard]] bool insert(std::span<const LocalFileQueueItem> source_items, std::size_t insertion_index);
    [[nodiscard]] bool move(std::size_t source_index, std::size_t destination_index);
    [[nodiscard]] bool remove(std::size_t index);
    [[nodiscard]] bool clear();
    [[nodiscard]] bool updateMetadata(LocalQueueOccurrenceId occurrence_id, QString title, QString artist,
                                      QString album, std::optional<std::int64_t> duration_ms);
    [[nodiscard]] bool markUnavailable(LocalQueueOccurrenceId occurrence_id, QString error_code);
    [[nodiscard]] bool markAvailable(LocalQueueOccurrenceId occurrence_id);
    [[nodiscard]] bool replaceUnavailableSource(const LocalFileQueueItem& source);
    [[nodiscard]] static QString occurrenceId(LocalQueueOccurrenceId occurrence_id);
    [[nodiscard]] int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    [[nodiscard]] QVariant data(const QModelIndex& index, int role) const override;
    [[nodiscard]] QHash<int, QByteArray> roleNames() const override;

  signals:
    void loadedChanged();

  private:
    struct Item final {
        int order_index{0};
        LocalQueueOccurrenceId occurrence_id{};
        QString file_name;
        QString title;
        QString artist;
        QString album;
        std::optional<std::int64_t> duration_ms;
        bool available{true};
        std::optional<QString> error_code;
    };

    [[nodiscard]] Item makeItem(const LocalFileQueueItem& source, int order_index) const;
    [[nodiscard]] bool insertPrepared(std::span<const LocalFileQueueItem> source_items, std::size_t insertion_index,
                                      const std::function<void()>& commit);
    void reindex(std::size_t first_index);
    [[nodiscard]] static QString pathComponent(const std::filesystem::path& value);
    [[nodiscard]] QList<Item>::iterator find(LocalQueueOccurrenceId occurrence_id);

    QList<Item> items_;
    NameSource name_source_;
    QString artwork_base_;
    bool loaded_{false};
};

} // namespace music_player::m0
