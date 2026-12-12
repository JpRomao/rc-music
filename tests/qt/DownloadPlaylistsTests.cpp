#include "m0/ports/PlaylistStore.hpp"
#include "presentation/DownloadPlaylists.hpp"
#include "presentation/PlaylistsBinding.hpp"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

#include <atomic>
#include <memory>
#include <mutex>

using namespace music_player::m0;
namespace {
class Store final : public PlaylistStore {
  public:
    std::mutex mutex;
    PlaylistLoadResult disk{};
    std::atomic<PlaylistSaveStatus> outcome{PlaylistSaveStatus::Saved};
    PlaylistLoadResult load() override {
        std::lock_guard lock(mutex);
        return disk;
    }
    PlaylistSaveStatus save(const PlaylistLibrarySnapshot& snapshot) override {
        std::lock_guard lock(mutex);
        const auto status = outcome.load();
        if (status == PlaylistSaveStatus::Saved)
            disk = {snapshot, PlaylistLoadStatus::Loaded};
        return status;
    }
};
const std::filesystem::path song = "C:/Music/Mar - Lia.mp3";
const std::filesystem::path other = "C:/Music/Farol - Lia.mp3";
struct Harness final {
    QTemporaryDir directory;
    std::shared_ptr<Store> store = std::make_shared<Store>();
    PlaylistsBinding playlists{store, [] { return PlaylistsBinding::Paths{}; },
                               [](const PlaylistsBinding::Paths&) { return true; }};
    std::unique_ptr<DownloadPlaylists> downloads;
    Harness() {
        PlaylistLibrary library;
        static_cast<void>(library.create("Viagem"));
        static_cast<void>(library.create("Calmas"));
        store->disk = {library.snapshot(), PlaylistLoadStatus::Loaded};
        open();
    }
    void open() {
        downloads.reset();
        downloads = std::make_unique<DownloadPlaylists>(playlists, directory.path());
    }
    bool loadPlaylists() {
        return playlists.retryLoad() && QTest::qWaitFor([this] { return playlists.ready() && !playlists.busy(); });
    }
    QString id(const std::size_t index) {
        std::lock_guard lock(store->mutex);
        return QString::number(store->disk.snapshot.playlists.at(index).id);
    }
    std::vector<std::filesystem::path> saved(const std::size_t index) {
        std::lock_guard lock(store->mutex);
        std::vector<std::filesystem::path> paths;
        for (const auto& entry : store->disk.snapshot.playlists.at(index).entries)
            paths.push_back(entry.source_path);
        return paths;
    }
    QString file() const { return directory.filePath(QStringLiteral("download-playlists.json")); }
    QByteArray document() const {
        QFile read(file());
        return read.open(QIODevice::ReadOnly) ? read.readAll() : QByteArray{};
    }
    void write(const QByteArray& bytes) const {
        QFile out(file());
        QVERIFY(out.open(QIODevice::WriteOnly));
        out.write(bytes);
    }
};
using Files = std::vector<std::filesystem::path>;
} // namespace

class DownloadPlaylistsTests final : public QObject {
    Q_OBJECT
  private slots:
    void aFinishedDownloadJoinsTheChosenPlaylistOnce() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(1));
        QCOMPARE(h.saved(1), Files{});
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QTRY_COMPARE(h.saved(1), Files{song});
        QTRY_VERIFY(h.downloads->choices().empty());
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QTest::qWait(50);
        QCOMPARE(h.saved(1), Files{song});
        QCOMPARE(h.saved(0), Files{});
        QCOMPARE(h.playlists.selectedPlaylistId(), QString{});
    }
    void readyFilesJoinAtOnceAndTheRestWhenTheyArrive() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        QVERIFY(h.downloads->add(h.id(1), {{.job_id = "job-1", .mp3 = song, .confirmed = true},
                                           {.job_id = "job-2", .mp3 = other, .confirmed = false},
                                           {.job_id = "job-3"}}));
        QTRY_COMPARE(h.saved(1), Files{song});
        QTest::qWait(50);
        QCOMPARE(h.saved(1), Files{song});
        // The file not confirmed yet and the one still downloading join when they arrive.
        h.downloads->downloaded(QStringLiteral("job-3"), other);
        QTRY_COMPARE(h.saved(1), (Files{song, other}));
        QTRY_COMPARE(h.downloads->choices().size(), std::size_t{1});
        QCOMPARE(h.downloads->choices().front().job_id, QStringLiteral("job-2"));
        // The choices survive a restart.
        h.open();
        QCOMPARE(h.downloads->choices().size(), std::size_t{1});
        QVERIFY(!h.downloads->add(h.id(1), {}));
        QVERIFY(!h.downloads->add(QString{}, {{.job_id = "job-4"}}));
    }
    void aDownloadCanGoToSeveralPlaylists() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        QVERIFY(h.downloads->add(h.id(1), {{.job_id = "job-1"}}));
        QVERIFY(h.downloads->add(h.id(1), {{.job_id = "job-1"}}));
        QCOMPARE(h.downloads->choices(), (std::vector<DownloadPlaylistChoice>{{QStringLiteral("job-1"), h.id(0)},
                                                                               {QStringLiteral("job-1"), h.id(1)}}));
        h.downloads->moveChoice(QStringLiteral("job-1"), QStringLiteral("job-2"));
        QCOMPARE(h.downloads->choices(), (std::vector<DownloadPlaylistChoice>{{QStringLiteral("job-2"), h.id(0)},
                                                                               {QStringLiteral("job-2"), h.id(1)}}));
        h.downloads->downloaded(QStringLiteral("job-2"), song);
        QTRY_COMPARE(h.saved(0), Files{song});
        QTRY_COMPARE(h.saved(1), Files{song});
        QTRY_COMPARE(h.downloads->choices().size(), std::size_t{0});
    }
    void aFullListRefusesTheWholeBatch() {
        Harness h;
        for (qsizetype index = 0; index < DownloadPlaylists::maximum_choices - 1; ++index)
            h.downloads->choose(QStringLiteral("job-%1").arg(index), QStringLiteral("1"));
        QVERIFY(!h.downloads->add(QStringLiteral("1"), {{.job_id = "new-1"}, {.job_id = "new-2"}}));
        QCOMPARE(h.downloads->choices().size(), std::size_t(DownloadPlaylists::maximum_choices - 1));
        QCOMPARE(h.downloads->choices().front().job_id, QStringLiteral("job-0"));
        QVERIFY(h.downloads->add(QStringLiteral("1"), {{.job_id = "new-1"}}));
        QCOMPARE(h.downloads->choices().size(), std::size_t(DownloadPlaylists::maximum_choices));
    }
    void aDownloadWithoutAChoiceChangesNothing() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QVERIFY(!h.playlists.busy());
        QVERIFY(!QFile::exists(h.file()));
    }
    void theChoiceSurvivesARestart() {
        Harness h;
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        h.open();
        // The receipts are presented before the playlists finish loading.
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QCOMPARE(h.saved(0), Files{});
        QVERIFY(h.loadPlaylists());
        QTRY_COMPARE(h.saved(0), Files{song});
        QTRY_VERIFY(h.downloads->choices().empty());
        h.open();
        QVERIFY(h.downloads->choices().empty());
    }
    void aFileAlreadyInTheSavedPlaylistIsNotAddedAgain() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        QVERIFY(h.playlists.appendToPlaylist(h.id(0), {song}));
        QTRY_COMPARE(h.saved(0), Files{song});
        QTRY_VERIFY(!h.playlists.busy());
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QTest::qWait(50);
        QCOMPARE(h.saved(0), Files{song});
        QVERIFY(h.downloads->choices().empty());
    }
    void severalDownloadsWaitForEachOther() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        h.downloads->choose(QStringLiteral("job-2"), h.id(0));
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        h.downloads->downloaded(QStringLiteral("job-2"), other);
        QTRY_COMPARE(h.saved(0), (Files{song, other}));
        QTRY_VERIFY(h.downloads->choices().empty());
    }
    void aDeletedPlaylistDropsTheChoice() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(1));
        QVERIFY(h.playlists.deletePlaylist(h.id(1)));
        QTRY_VERIFY(h.downloads->choices().empty());
        // A new playlist may reuse the id; it must not receive the music.
        QTRY_VERIFY(!h.playlists.busy());
        QVERIFY(h.playlists.createPlaylist(QStringLiteral("Nova")));
        QTRY_VERIFY(!h.playlists.busy());
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QTest::qWait(50);
        QCOMPARE(h.saved(1), Files{});
    }
    void aFailedSaveKeepsTheChoice() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        h.store->outcome = PlaylistSaveStatus::Failed;
        h.downloads->downloaded(QStringLiteral("job-1"), song);
        QTRY_VERIFY(h.playlists.hasPendingChange() && !h.playlists.busy());
        QCOMPARE(h.downloads->choices().size(), std::size_t{1});
        h.store->outcome = PlaylistSaveStatus::Saved;
        QVERIFY(h.playlists.retrySave());
        QTRY_VERIFY(h.downloads->choices().empty());
        QCOMPARE(h.saved(0), Files{song});
    }
    void aRetryCarriesTheChoice() {
        Harness h;
        QVERIFY(h.loadPlaylists());
        h.downloads->choose(QStringLiteral("job-1"), h.id(0));
        h.downloads->moveChoice(QStringLiteral("job-1"), QStringLiteral("job-2"));
        h.downloads->moveChoice(QStringLiteral("unknown"), QStringLiteral("job-3"));
        QCOMPARE(h.downloads->choices(), (std::vector<DownloadPlaylistChoice>{{QStringLiteral("job-2"), h.id(0)}}));
        h.open();
        QCOMPARE(h.downloads->choices().size(), std::size_t{1});
    }
    void theOldestChoiceLeavesWhenTheListIsFull() {
        Harness h;
        for (qsizetype index = 0; index <= DownloadPlaylists::maximum_choices; ++index)
            h.downloads->choose(QStringLiteral("job-%1").arg(index), QStringLiteral("1"));
        QCOMPARE(h.downloads->choices().size(), std::size_t(DownloadPlaylists::maximum_choices));
        QCOMPARE(h.downloads->choices().front().job_id, QStringLiteral("job-1"));
    }
    void unusableDocumentsStartEmpty_data() {
        QTest::addColumn<QByteArray>("bytes");
        QTest::newRow("broken") << QByteArray("{");
        QTest::newRow("wrong shape") << QByteArray(R"({"schemaVersion":1,"downloads":[{"jobId":1}]})");
        QTest::newRow("bad playlist") << QByteArray(
            R"({"schemaVersion":1,"downloads":[{"jobId":"a","playlistId":"x"}]})");
    }
    void unusableDocumentsStartEmpty() {
        QFETCH(QByteArray, bytes);
        Harness h;
        h.write(bytes);
        h.open();
        QVERIFY(h.downloads->choices().empty());
        h.downloads->choose(QStringLiteral("job-1"), QStringLiteral("1"));
        h.open();
        QCOMPARE(h.downloads->choices().size(), std::size_t{1});
    }
    void aNewerDocumentIsLeftAlone() {
        Harness h;
        const QByteArray newer = R"({"schemaVersion":2,"downloads":[]})";
        h.write(newer);
        h.open();
        h.downloads->choose(QStringLiteral("job-1"), QStringLiteral("1"));
        QCOMPARE(h.document(), newer);
    }
};
QTEST_GUILESS_MAIN(DownloadPlaylistsTests)
#include "DownloadPlaylistsTests.moc"
