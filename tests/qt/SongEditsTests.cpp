#include "presentation/SongEdits.hpp"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSemaphore>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

#include <atomic>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <utility>
#include <vector>

using namespace music_player::m0;
using namespace std::chrono_literals;
namespace {
using Path = std::filesystem::path;
#ifdef Q_OS_WIN
const Path song = "C:/Music/Mar - Lia.mp3";
const Path other = "C:/Music/Farol - Lia.mp3";
const Path song_elsewise = "c:\\music\\.\\MAR - Lia.mp3";
#else
const Path song = "/music/Mar - Lia.mp3";
const Path other = "/music/Farol - Lia.mp3";
const Path song_elsewise = "/music/./Mar - Lia.mp3";
#endif
const QString job = QStringLiteral("job-1");

// The files of the test, held in memory: reading and writing share them.
struct Files final : MetadataExtractor {
    mutable std::mutex mutex;
    std::map<std::string, MetadataTags> tags;
    std::vector<std::pair<Path, SongEdit>> writes;
    std::atomic<SongTagWriteStatus> outcome{SongTagWriteStatus::Written};
    // Each write takes one; the tests that stop a write take them away first.
    QSemaphore gate{1000};
    MetadataReadResult read(const Path& path, const MetadataReadCancellation& = {}) const override {
        const std::lock_guard lock{mutex};
        TrackMetadata track;
        track.source_path = path;
        if (const auto found = tags.find(path.generic_string()); found != tags.end())
            track.tags = found->second;
        track.display_title = track.tags.title.value_or(path.stem().string());
        return track;
    }
    SongTagWriteStatus write(const Path& path, const SongEdit& edit) {
        gate.acquire();
        const std::lock_guard lock{mutex};
        writes.emplace_back(path, edit);
        if (outcome == SongTagWriteStatus::Written)
            edit.applyTo(tags[path.generic_string()]);
        return outcome;
    }
    std::vector<std::pair<Path, SongEdit>> written() const {
        const std::lock_guard lock{mutex};
        return writes;
    }
};
struct Harness final {
    QTemporaryDir directory;
    std::shared_ptr<Files> files = std::make_shared<Files>();
    std::unique_ptr<SongEdits> edits;
    std::unique_ptr<MetadataExtractor> reader;
    Path held;
    // Asking what is held while an edit is being made would call back into whoever makes it.
    bool editing = false;
    int held_calls = 0;
    SongEditsOptions options{.retry = 60ms};
    Harness() {
        files->tags[song.generic_string()] = {.title = "Mar", .artist = "Lia"};
        open();
    }
    void open() {
        edits.reset();
        edits = std::make_unique<SongEdits>(
            directory.path(), files,
            [files = files](const Path& path, const SongEdit& edit) { return files->write(path, edit); }, options);
        edits->setHeld([this](const Path& path) {
            held_calls += editing ? 1 : 0;
            return path == held;
        });
        reader = edits->extractor();
    }
    TrackMetadata read(const Path& path = song) const { return std::get<TrackMetadata>(reader->read(path)); }
    QString file() const { return directory.filePath(QStringLiteral("song-edits.json")); }
    QByteArray document() const {
        QFile in(file());
        return in.open(QIODevice::ReadOnly) ? in.readAll() : QByteArray{};
    }
    void write(const QByteArray& bytes) const {
        QFile out(file());
        QVERIFY(out.open(QIODevice::WriteOnly));
        out.write(bytes);
    }
};
using Writes = std::vector<std::pair<Path, SongEdit>>;
const SongEdit renamed{.title = "Mar aberto", .year = 2001};
QByteArray documentWith(const QString& path, const QJsonValue& title, const int version = 1) {
    const QJsonObject entry{{QStringLiteral("path"), path}, {QStringLiteral("title"), title}};
    return QJsonDocument(QJsonObject{{QStringLiteral("schemaVersion"), version},
                                     {QStringLiteral("songs"), QJsonArray{entry}},
                                     {QStringLiteral("downloads"), QJsonArray{}}})
        .toJson();
}
} // namespace

class SongEditsTests final : public QObject {
    Q_OBJECT
  private slots:
    void anEditShowsAtOnceAndGoesToTheFile() {
        Harness h;
        h.files->gate.acquire(1000);
        QSignalSpy changed(h.edits.get(), &SongEdits::songChanged);
        QVERIFY(h.edits->editSong(song, renamed));
        QCOMPARE(changed.size(), 1);
        QCOMPARE(Path(changed.first().first().toString().toStdWString()), song);
        QCOMPARE(h.read().display_title, "Mar aberto");
        QCOMPARE(h.read().tags.year, std::optional<std::uint32_t>{2001});
        QCOMPARE(h.read().tags.artist, std::optional<std::string>{"Lia"});
        // The same song, however its path is written, and no other.
        QCOMPARE(h.read(song_elsewise).display_title, "Mar aberto");
        QVERIFY(h.read(other).display_title != "Mar aberto");
        QVERIFY(h.document().contains("Mar aberto"));
        h.files->gate.release(1000);
        QTRY_COMPARE(h.files->written(), (Writes{{song, renamed}}));
        QTRY_VERIFY(!h.document().contains("Mar aberto"));
        QCOMPARE(h.read().display_title, "Mar aberto");
        // Whoever could not read the song while its file changed reads it now.
        QCOMPARE(changed.size(), 2);
    }
    void anEditNeverWritesBeforeItReturns() {
        Harness h;
        h.editing = true;
        QVERIFY(h.edits->editSong(song, renamed));
        h.edits->downloaded(job, song);
        h.edits->resume();
        QCOMPARE(h.held_calls, 0);
        h.editing = false;
        QTRY_COMPARE(h.files->written(), (Writes{{song, renamed}}));
    }
    void theSameSong() {
        QVERIFY(SongEdits::sameSong(song, song_elsewise));
        QVERIFY(!SongEdits::sameSong(song, other));
    }
    void anEmptiedNameShowsTheFileName() {
        Harness h;
        h.held = song;
        QVERIFY(h.edits->editSong(song, {.title = ""}));
        QCOMPARE(h.read().display_title, "Mar - Lia");
        QCOMPARE(h.read().tags.title, std::optional<std::string>{});
    }
    void theSongInThePlayerWaits() {
        Harness h;
        h.held = song;
        QVERIFY(h.edits->editSong(song, {.title = "Um"}));
        QVERIFY(h.edits->editSong(song, {.title = "Dois", .artist = ""}));
        QVERIFY(h.edits->editSong(other, renamed));
        QTRY_COMPARE(h.files->written(), (Writes{{other, renamed}}));
        QCOMPARE(h.read().display_title, "Dois");
        QTest::qWait(150);
        QCOMPARE(h.files->written().size(), std::size_t{1});
        h.held.clear();
        h.edits->resume();
        QTRY_COMPARE(h.files->written().size(), std::size_t{2});
        QCOMPARE(h.files->written().back(), (std::pair{song, SongEdit{.title = "Dois", .artist = ""}}));
    }
    void anEditSurvivesARestart() {
        Harness h;
        h.held = song;
        h.files->outcome = SongTagWriteStatus::InUse;
        QVERIFY(h.edits->editSong(song, renamed));
        h.open();
        QCOMPARE(h.files->written().size(), std::size_t{1});
        QCOMPARE(h.read().display_title, "Mar aberto");
        h.files->outcome = SongTagWriteStatus::Written;
        h.held.clear();
        h.edits->resume();
        QTRY_VERIFY(!h.document().contains("Mar aberto"));
        QCOMPARE(h.files->written().back(), (std::pair{song, renamed}));
    }
    void closingWritesTheSongThePlayerHad() {
        Harness h;
        h.held = song;
        QVERIFY(h.edits->editSong(song, renamed));
        h.edits.reset();
        QCOMPARE(h.files->written(), (Writes{{song, renamed}}));
        QVERIFY(!h.document().contains("Mar aberto"));
    }
    void closingDoesNotWaitForAFileThatAlreadyFailed() {
        Harness h;
        h.options.retry = 1h;
        h.open();
        h.files->outcome = SongTagWriteStatus::Missing;
        QVERIFY(h.edits->editSong(song, renamed));
        QTRY_COMPARE(h.files->written().size(), std::size_t{1});
        QTest::qWait(50);
        h.edits.reset();
        QCOMPARE(h.files->written().size(), std::size_t{1});
        QVERIFY(h.document().contains("Mar aberto"));
    }
    void closingKeepsWhatAFileRefusedToTellLater() {
        Harness h;
        h.held = song;
        h.files->outcome = SongTagWriteStatus::Refused;
        QVERIFY(h.edits->editSong(song, renamed));
        h.open();
        // Nobody was there to read why. The app still shows the new name, so it asks again and says so.
        QCOMPARE(h.files->written().size(), std::size_t{1});
        QVERIFY(h.document().contains("Mar aberto"));
        QCOMPARE(h.read().display_title, "Mar aberto");
        QSignalSpy refused(h.edits.get(), &SongEdits::refused);
        h.held.clear();
        h.edits->resume();
        QTRY_COMPARE(refused.size(), 1);
        QCOMPARE(h.read().display_title, "Mar");
        QVERIFY(!h.document().contains("Mar aberto"));
    }
    void aDeletedSongTakesItsEditAlong() {
        Harness h;
        h.held = song;
        QVERIFY(h.edits->editSong(song, renamed));
        h.edits->forget(other);
        QCOMPARE(h.read().display_title, "Mar aberto");
        h.edits->forget(song_elsewise);
        QCOMPARE(h.read().display_title, "Mar");
        QVERIFY(!h.document().contains("Mar aberto"));
        h.held.clear();
        h.edits->resume();
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
    }
    void aDeletedSongStopsBeingWritten() {
        Harness h;
        h.files->gate.acquire(1000);
        h.files->outcome = SongTagWriteStatus::Missing;
        QVERIFY(h.edits->editSong(song, renamed));
        QTest::qWait(50);
        h.edits->forget(song);
        h.files->gate.release(1000);
        QTest::qWait(150);
        QCOMPARE(h.files->written().size(), std::size_t{1});
        h.open();
        QCOMPARE(h.read().display_title, "Mar");
    }
    void closingDuringAWriteKeepsItsResult() {
        Harness h;
        h.files->gate.acquire(1000);
        QVERIFY(h.edits->editSong(song, renamed));
        QTest::qWait(50);
        h.files->gate.release(1000);
        h.edits.reset();
        QCOMPARE(h.files->written(), (Writes{{song, renamed}}));
        QVERIFY(!h.document().contains("Mar aberto"));
    }
    void aSecondEditDuringAWriteIsWrittenToo() {
        Harness h;
        h.files->gate.acquire(1000);
        QVERIFY(h.edits->editSong(song, {.title = "Um"}));
        QTest::qWait(50);
        QVERIFY(h.edits->editSong(song, {.title = "Dois"}));
        h.files->gate.release(1000);
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Um"}}, {song, {.title = "Dois"}}}));
        QTRY_VERIFY(!h.document().contains("Dois"));
        QCOMPARE(h.read().display_title, "Dois");
    }
    void aFileOpenElsewhereIsTriedAgain_data() {
        QTest::addColumn<int>("status");
        QTest::newRow("in use") << static_cast<int>(SongTagWriteStatus::InUse);
        QTest::newRow("missing") << static_cast<int>(SongTagWriteStatus::Missing);
    }
    void aFileOpenElsewhereIsTriedAgain() {
        QFETCH(const int, status);
        Harness h;
        QSignalSpy refused(h.edits.get(), &SongEdits::refused);
        h.files->outcome = static_cast<SongTagWriteStatus>(status);
        QVERIFY(h.edits->editSong(song, renamed));
        QTRY_COMPARE(h.files->written().size(), std::size_t{2});
        QVERIFY(h.document().contains("Mar aberto"));
        // Another song does not wait for it.
        h.files->outcome = SongTagWriteStatus::Written;
        QVERIFY(h.edits->editSong(other, renamed));
        QTRY_VERIFY(!h.document().contains("Mar aberto"));
        QCOMPARE(refused.size(), 0);
    }
    void aFileThatCannotChangeGoesBack_data() {
        QTest::addColumn<int>("status");
        QTest::newRow("refused") << static_cast<int>(SongTagWriteStatus::Refused);
        QTest::newRow("unsupported") << static_cast<int>(SongTagWriteStatus::Unsupported);
    }
    void aFileThatCannotChangeGoesBack() {
        QFETCH(const int, status);
        Harness h;
        h.files->outcome = static_cast<SongTagWriteStatus>(status);
        QSignalSpy refused(h.edits.get(), &SongEdits::refused);
        QString shown;
        connect(h.edits.get(), &SongEdits::songChanged, this,
                [&] { shown = QString::fromStdString(h.read().display_title); });
        QVERIFY(h.edits->editSong(song, renamed));
        QCOMPARE(shown, QStringLiteral("Mar aberto"));
        QTRY_COMPARE(refused.size(), 1);
        QCOMPARE(shown, QStringLiteral("Mar"));
        QVERIFY(!h.document().contains("Mar aberto"));
        QTest::qWait(150);
        QCOMPARE(h.files->written().size(), std::size_t{1});
    }
    void aDownloadKeepsItsEditUntilItsFileIsReady() {
        Harness h;
        QSignalSpy changed(h.edits.get(), &SongEdits::downloadsChanged);
        QVERIFY(h.edits->editDownload(job, {.title = "Um", .album = "Disco"}));
        QVERIFY(h.edits->editDownload(job, {.title = "Dois"}));
        QCOMPARE(changed.size(), 2);
        h.open();
        QCOMPARE(h.edits->downloadEdit(job), (SongEdit{.title = "Dois", .album = "Disco"}));
        QCOMPARE(h.edits->downloadTitles(), (QHash<QString, QString>{{job, QStringLiteral("Dois")}}));
        h.edits->downloaded(QStringLiteral("job-2"), other);
        h.edits->downloaded(job, song);
        QCOMPARE(h.read().display_title, "Dois");
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Dois", .album = "Disco"}}}));
        // The list still shows the name; the file changes only once.
        QCOMPARE(h.edits->downloadTitles().value(job), QStringLiteral("Dois"));
        h.open();
        h.edits->downloaded(job, song);
        QTest::qWait(50);
        QCOMPARE(h.files->written().size(), std::size_t{1});
    }
    void anEditMadeAfterTheDeliveryIsDeliveredToo() {
        Harness h;
        QVERIFY(!h.edits->hasDownloadsWaiting());
        QVERIFY(h.edits->editDownload(job, {.title = "Um"}));
        QVERIFY(h.edits->hasDownloadsWaiting());
        h.edits->downloaded(job, song);
        QVERIFY(!h.edits->hasDownloadsWaiting());
        QVERIFY(h.edits->editDownload(job, {.artist = "Lia"}));
        QVERIFY(h.edits->hasDownloadsWaiting());
        h.edits->downloaded(job, song);
        QCOMPARE(h.read().tags.artist, std::optional<std::string>{"Lia"});
        // A change that is already in the file does not hide one that is not.
        QVERIFY(h.edits->editDownload(job, {.album = "Costa"}));
        QVERIFY(h.edits->editDownload(job, {.title = "Dois"}, true));
        QVERIFY(h.edits->hasDownloadsWaiting());
    }
    void aRetriedDownloadTakesTheEdit() {
        Harness h;
        const auto retried = QStringLiteral("job-2");
        h.edits->copyDownload(job, retried);
        QCOMPARE(h.edits->downloadEdit(retried), SongEdit{});
        QVERIFY(h.edits->editDownload(job, {.title = "Um"}));
        h.edits->copyDownload(job, retried);
        h.edits->downloaded(retried, song);
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Um"}}}));
    }
    void aFinishedDownloadOnlyShowsTheEdit() {
        Harness h;
        QVERIFY(h.edits->editDownload(job, {.title = "Um"}, true));
        h.edits->downloaded(job, song);
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
        QVERIFY(h.edits->editDownload(job, {.title = ""}, true));
        QVERIFY(h.edits->downloadTitles().isEmpty());
    }
    void aDownloadForgetsItsEdit() {
        Harness h;
        QVERIFY(h.edits->editDownload(job, {.title = "Um"}, true));
        QSignalSpy changed(h.edits.get(), &SongEdits::downloadsChanged);
        h.edits->forgetDownload(QStringLiteral("job-2"));
        QCOMPARE(changed.size(), 0);
        h.edits->forgetDownload(job);
        QCOMPARE(changed.size(), 1);
        QVERIFY(h.edits->downloadTitles().isEmpty());
        QVERIFY(!h.document().contains("job-1"));
    }
    void anInvalidEditIsRefused() {
        Harness h;
        const SongEdit empty;
        const SongEdit two_lines{.title = "Mar\naberto"};
        const SongEdit long_text{.artist = std::string(513, 'a')};
        const SongEdit big_year{.year = 10000};
        for (const auto& edit : {empty, two_lines, long_text, big_year}) {
            QVERIFY(!h.edits->editSong(song, edit));
            QVERIFY(!h.edits->editDownload(job, edit));
        }
        QVERIFY(!h.edits->editSong({}, renamed));
        QVERIFY(!h.edits->editDownload({}, renamed));
        QVERIFY(!QFile::exists(h.file()));
    }
    void aDamagedDocumentIsIgnored_data() {
        QTest::addColumn<QByteArray>("document");
        QTest::newRow("text") << QByteArray("oi");
        QTest::newRow("field") << documentWith(QString::fromStdString(song.generic_string()), 7);
        QTest::newRow("relative") << documentWith(QStringLiteral("Mar.mp3"), QStringLiteral("a"));
    }
    void aDamagedDocumentIsIgnored() {
        QFETCH(const QByteArray, document);
        Harness h;
        h.write(document);
        h.open();
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
        QVERIFY(h.edits->editSong(song, renamed));
        QTRY_COMPARE(h.files->written(), (Writes{{song, renamed}}));
    }
    void aNewerDocumentIsLeftAlone() {
        Harness h;
        const auto newer = documentWith(QString::fromStdString(song.generic_string()), QStringLiteral("a"), 2);
        h.write(newer);
        h.open();
        QVERIFY(h.edits->editSong(song, renamed));
        QTRY_COMPARE(h.files->written(), (Writes{{song, renamed}}));
        QCOMPARE(h.document(), newer);
    }
};
QTEST_GUILESS_MAIN(SongEditsTests)
#include "SongEditsTests.moc"
