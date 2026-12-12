#include "presentation/SongEditBinding.hpp"

#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <utility>
#include <vector>

using namespace music_player::m0;
namespace {
using Path = std::filesystem::path;
#ifdef Q_OS_WIN
const Path song = "C:/Music/Mar - Lia.mp3";
const Path cover = "C:/Music/Farol.flac";
#else
const Path song = "/music/Mar - Lia.mp3";
const Path cover = "/music/Farol.flac";
#endif
const QString song_text = QString::fromStdString(song.generic_string());
const QString job = QStringLiteral("job-1");
const QString other_text = QStringLiteral("C:/Music/Sol - Lia.mp3");
const Path other = "C:/Music/Sol - Lia.mp3";

// The files of the test, held in memory.
struct Files final : MetadataExtractor {
    mutable std::mutex mutex;
    std::map<std::string, MetadataTags> tags;
    std::vector<std::pair<Path, SongEdit>> writes;
    SongTagWriteStatus outcome{SongTagWriteStatus::Written};
    MetadataReadResult read(const Path& path, const MetadataReadCancellation& = {}) const override {
        const std::lock_guard lock{mutex};
        const auto found = tags.find(path.generic_string());
        if (found == tags.end())
            return MetadataReadError{};
        TrackMetadata track;
        track.source_path = path;
        track.tags = found->second;
        track.display_title = track.tags.title.value_or(path.stem().string());
        return track;
    }
    SongTagWriteStatus write(const Path& path, const SongEdit& edit) {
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
using Writes = std::vector<std::pair<Path, SongEdit>>;
struct Harness final {
    QTemporaryDir directory;
    std::shared_ptr<Files> files = std::make_shared<Files>();
    std::vector<DownloadSong> downloads;
    std::unique_ptr<SongEdits> edits;
    std::unique_ptr<SongEditBinding> binding;
    std::unique_ptr<QSignalSpy> opened;
    Harness() {
        files->tags[song.generic_string()] = {
            .title = "Mar", .artist = "Lia", .album = "Costa", .track_number = 3, .year = 1999};
        edits = std::make_unique<SongEdits>(
            directory.path(), files,
            [files = files](const Path& path, const SongEdit& edit) { return files->write(path, edit); });
        binding = std::make_unique<SongEditBinding>(*edits);
        binding->setDownloads([this] { return downloads; });
        opened = std::make_unique<QSignalSpy>(binding.get(), &SongEditBinding::opened);
    }
    QStringList fields() const {
        return {binding->title(), binding->artist(), binding->album(), binding->year(), binding->track()};
    }
    void openSong() {
        binding->editFile(song_text);
        QTRY_COMPARE(opened->size(), 1);
        QCOMPARE(fields(), (QStringList{"Mar", "Lia", "Costa", "1999", "3"}));
    }
    QStringList save(const QStringList& values) {
        return binding->save(values[0], values[1], values[2], values[3], values[4]);
    }
    // Two songs by the same artist on different albums, both from 1999.
    void openBoth(const QStringList& jobs = {}) {
        files->tags[other.generic_string()] = {.title = "Sol", .artist = "Lia", .album = "Verão", .year = 1999};
        QSignalSpy many(binding.get(), &SongEditBinding::openedMany);
        binding->editMany({song_text, other_text}, jobs);
        QTRY_COMPARE(many.size(), 1);
    }
    QStringList many() const { return {binding->manyArtist(), binding->manyAlbum(), binding->manyYear()}; }
};
} // namespace

class SongEditBindingTests final : public QObject {
    Q_OBJECT
  private slots:
    void onlyAnMp3CanBeEdited() {
        Harness h;
        QVERIFY(h.binding->canEdit(song_text));
        QVERIFY(h.binding->canEdit(QStringLiteral("D:\\A\\B.MP3")));
        QVERIFY(!h.binding->canEdit(QString::fromStdString(cover.generic_string())));
        QVERIFY(!h.binding->canEdit(QString{}));
        h.binding->editFile(QString::fromStdString(cover.generic_string()));
        QTest::qWait(50);
        QCOMPARE(h.opened->size(), 0);
        QVERIFY(h.binding->problem().isEmpty());
    }
    void onlyWhatChangedGoesToTheFile() {
        Harness h;
        h.openSong();
        QCOMPARE(h.binding->fileName(), QStringLiteral("Mar - Lia"));
        QCOMPARE(h.save({"  Mar   aberto ", "Lia", "", "2001", "3"}), QStringList{});
        const SongEdit expected{.title = "Mar aberto", .album = "", .year = 2001};
        QTRY_COMPARE(h.files->written(), (Writes{{song, expected}}));
    }
    void savingWhatWasThereChangesNothing() {
        Harness h;
        h.openSong();
        QSignalSpy changed(h.edits.get(), &SongEdits::songChanged);
        QCOMPARE(h.save(h.fields()), QStringList{});
        QCOMPARE(changed.size(), 0);
        // Saving again without opening again does nothing either.
        QCOMPARE(h.save({"Outro", "", "", "", ""}), QStringList{});
        QCOMPARE(changed.size(), 0);
    }
    void everythingCanBeEmptied() {
        Harness h;
        h.openSong();
        QCOMPARE(h.save({"", " ", "", "", ""}), QStringList{});
        const SongEdit expected{.title = "", .artist = "", .album = "", .track_number = 0, .year = 0};
        QTRY_COMPARE(h.files->written(), (Writes{{song, expected}}));
    }
    void invalidFieldsAreNamed_data() {
        QTest::addColumn<QStringList>("values");
        QTest::addColumn<QStringList>("invalid");
        const auto row = [](const char* name, const QStringList& values, const QStringList& invalid) {
            QTest::newRow(name) << values << invalid;
        };
        row("year and track in words", {"Mar", "Lia", "Costa", "mil", "tres"}, {"year", "track"});
        row("zero", {"Mar", "Lia", "Costa", "0", "0"}, {"year", "track"});
        row("too big", {"Mar", "Lia", "Costa", "10000", "10000"}, {"year", "track"});
        row("signs", {"Mar", "Lia", "Costa", "-1", "+3"}, {"year", "track"});
        row("too long", {QString(513, u'a'), QString(513, u'b'), QString(257, u'ç'), "", ""},
            {"title", "artist", "album"});
    }
    void invalidFieldsAreNamed() {
        QFETCH(const QStringList, values);
        QFETCH(const QStringList, invalid);
        Harness h;
        h.openSong();
        QCOMPARE(h.save(values), invalid);
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
        // The form is still open: corrected, it saves.
        QCOMPARE(h.save({"Novo", "Lia", "Costa", "1999", "3"}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Novo"}}}));
    }
    void anOddValueFromTheFileStaysWhenNotTouched() {
        Harness h;
        const std::string long_title(600, 'a');
        h.files->tags[song.generic_string()] = {.title = long_title, .track_number = 12345};
        h.binding->editFile(song_text);
        QTRY_COMPARE(h.opened->size(), 1);
        QCOMPARE(h.save({QString::fromStdString(long_title), "Lia", "", "", "12345"}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.artist = "Lia"}}}));
    }
    void anUnreadableFileSaysSo() {
        Harness h;
        h.files->tags.clear();
        QSignalSpy changed(h.binding.get(), &SongEditBinding::problemChanged);
        h.binding->editFile(song_text);
        QTRY_VERIFY(h.binding->problem().contains(QStringLiteral("Mar - Lia")));
        QCOMPARE(h.opened->size(), 0);
        QCOMPARE(changed.size(), 1);
        h.binding->dismissProblem();
        QVERIFY(h.binding->problem().isEmpty());
        QCOMPARE(changed.size(), 2);
    }
    void aRefusedFileSaysSo() {
        Harness h;
        h.files->outcome = SongTagWriteStatus::Refused;
        h.openSong();
        QCOMPARE(h.save({"Novo", "Lia", "Costa", "1999", "3"}), QStringList{});
        QTRY_VERIFY(h.binding->problem().contains(QStringLiteral("Mar - Lia")));
    }
    void aRefusedFileGivesTheDownloadItsNameBack() {
        Harness h;
        h.files->outcome = SongTagWriteStatus::Refused;
        h.downloads = {{.job_id = job.toStdString(), .title = "Mar", .mp3 = song, .confirmed = true}};
        h.binding->editDownload(job);
        QTRY_COMPARE(h.opened->size(), 1);
        QCOMPARE(h.save({"Novo", "Lia", "Costa", "1999", "3"}), QStringList{});
        QCOMPARE(h.edits->downloadTitles().value(job), QStringLiteral("Novo"));
        QTRY_VERIFY(!h.binding->problem().isEmpty());
        QVERIFY(h.edits->downloadTitles().isEmpty());
    }
    void theLastRequestWins() {
        Harness h;
        h.files->tags["C:/Music/Outra.mp3"] = {.title = "Outra"};
        h.binding->editFile(song_text);
        h.binding->editFile(QStringLiteral("C:/Music/Outra.mp3"));
        QTRY_COMPARE(h.opened->size(), 1);
        QTest::qWait(50);
        QCOMPARE(h.opened->size(), 1);
        QCOMPARE(h.binding->title(), QStringLiteral("Outra"));
    }
    void aDownloadOnItsWayTakesTheEdit() {
        Harness h;
        h.downloads = {{.job_id = job.toStdString(), .title = "Mar (clipe oficial)", .artist = "Lia"}};
        h.binding->editDownload(job);
        QCOMPARE(h.opened->size(), 1);
        QCOMPARE(h.fields(), (QStringList{"Mar (clipe oficial)", "Lia", "", "", ""}));
        QVERIFY(h.binding->fileName().isEmpty());
        QCOMPARE(h.save({"Mar", "Lia", "Costa", "", ""}), QStringList{});
        QCOMPARE(h.edits->downloadEdit(job), (SongEdit{.title = "Mar", .album = "Costa"}));
        // Opened again, it shows what was typed.
        h.binding->editDownload(job);
        QCOMPARE(h.fields(), (QStringList{"Mar", "Lia", "Costa", "", ""}));
        // Its file arrives, but the import is not confirmed yet.
        h.downloads.front().mp3 = song;
        QVERIFY(h.binding->importing(song));
        h.binding->refreshDownloads();
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
        h.downloads.front().confirmed = true;
        QVERIFY(!h.binding->importing(song));
        h.binding->refreshDownloads();
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Mar", .album = "Costa"}}}));
    }
    void aDownloadThatFinishesWhileTheFormIsOpenIsStillEdited() {
        Harness h;
        h.downloads = {{.job_id = job.toStdString(), .title = "Mar"}};
        h.binding->editDownload(job);
        h.downloads.front() = {.job_id = job.toStdString(), .title = "Mar", .mp3 = song, .confirmed = true};
        QCOMPARE(h.save({"Mar aberto", "", "", "", ""}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Mar aberto"}}}));
    }
    void aFinishedDownloadIsItsFile() {
        Harness h;
        h.downloads = {{.job_id = job.toStdString(), .title = "Mar (clipe oficial)", .mp3 = song, .confirmed = true}};
        h.binding->editDownload(job);
        QTRY_COMPARE(h.opened->size(), 1);
        QCOMPARE(h.binding->title(), QStringLiteral("Mar"));
        QCOMPARE(h.save({"Mar aberto", "Lia", "Costa", "1999", "3"}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.title = "Mar aberto"}}}));
        // The list shows the same name, wherever the song was edited from.
        QCOMPARE(h.edits->downloadTitles().value(job), QStringLiteral("Mar aberto"));
        h.binding->editFile(song_text);
        QTRY_COMPARE(h.opened->size(), 2);
        QCOMPARE(h.save({"Maré", "Lia", "Costa", "1999", "3"}), QStringList{});
        QTRY_COMPARE(h.files->written().size(), std::size_t{2});
        QCOMPARE(h.edits->downloadTitles().value(job), QStringLiteral("Maré"));
        h.binding->refreshDownloads();
        QTest::qWait(50);
        QCOMPARE(h.files->written().size(), std::size_t{2});
    }
    void aDownloadThatLeftTheListSaysSo() {
        Harness h;
        h.binding->editDownload(job);
        QCOMPARE(h.opened->size(), 0);
        QVERIFY(!h.binding->problem().isEmpty());
    }
    void editManyShowsWhatIsCommonAndWhatVaries() {
        Harness h;
        h.openBoth();
        QCOMPARE(h.binding->manyCount(), 2);
        QCOMPARE(h.binding->manySkipped(), 0);
        QCOMPARE(h.many(), (QStringList{"Lia", "", "1999"}));
        QVERIFY(!h.binding->artistVaries());
        QVERIFY(h.binding->albumVaries());
        QVERIFY(!h.binding->yearVaries());
    }
    void saveManyChangesOnlyTheTouchedField() {
        Harness h;
        h.openBoth();
        QCOMPARE(h.binding->saveMany({{"artist", "Lia e Banda"}}), QStringList{});
        QTRY_COMPARE(h.files->written().size(), std::size_t{2});
        const SongEdit expected{.artist = "Lia e Banda"};
        QCOMPARE(h.files->written(), (Writes{{song, expected}, {other, expected}}));
        QCOMPARE(h.files->tags[song.generic_string()].album, std::optional<std::string>{"Costa"});
        QCOMPARE(h.files->tags[other.generic_string()].album, std::optional<std::string>{"Verão"});
        // Saving again without opening again does nothing.
        QCOMPARE(h.binding->saveMany({{"artist", "Outro"}}), QStringList{});
        QTest::qWait(50);
        QCOMPARE(h.files->written().size(), std::size_t{2});
    }
    void aFieldAlreadyEqualInASongLeavesThatSongAlone() {
        Harness h;
        h.openBoth();
        QCOMPARE(h.binding->saveMany({{"album", "Costa"}}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{other, {.album = "Costa"}}}));
    }
    void anEmptiedFieldClearsItInAll() {
        Harness h;
        h.openBoth();
        QCOMPARE(h.binding->saveMany({{"album", ""}, {"year", " "}}), QStringList{});
        const SongEdit expected{.album = "", .year = 0};
        QTRY_COMPARE(h.files->written(), (Writes{{song, expected}, {other, expected}}));
    }
    void aFileThatIsNotMp3IsLeftAsItWas() {
        Harness h;
        QSignalSpy many(h.binding.get(), &SongEditBinding::openedMany);
        h.binding->editMany({song_text, QString::fromStdString(cover.generic_string())}, {});
        QTRY_COMPARE(many.size(), 1);
        QCOMPARE(h.binding->manyCount(), 1);
        QCOMPARE(h.binding->manySkipped(), 1);
        QCOMPARE(h.binding->saveMany({{"artist", "Ana"}}), QStringList{});
        QTRY_COMPARE(h.files->written(), (Writes{{song, {.artist = "Ana"}}}));
    }
    void anUnreadableFileIsLeftAsItWas() {
        Harness h;
        QSignalSpy many(h.binding.get(), &SongEditBinding::openedMany);
        h.binding->editMany({song_text, QStringLiteral("C:/Music/Sumiu.mp3")}, {});
        QTRY_COMPARE(many.size(), 1);
        QCOMPARE(h.binding->manyCount(), 1);
        QCOMPARE(h.binding->manySkipped(), 1);
    }
    void nothingLeftToEditTellsWhyAndOpensNothing() {
        Harness h;
        QSignalSpy many(h.binding.get(), &SongEditBinding::openedMany);
        h.binding->editMany({QString::fromStdString(cover.generic_string()), QStringLiteral("C:/Music/Sumiu.mp3")}, {});
        QTRY_COMPARE(h.binding->problem(),
                     QStringLiteral("Nenhuma das músicas escolhidas pode ter as informações editadas. Só arquivos MP3 "
                                    "encontrados no computador podem."));
        QCOMPARE(many.size(), 0);
    }
    void aDownloadStillComingKeepsTheEditForItsFile() {
        Harness h;
        h.downloads = {{.job_id = job.toStdString(), .title = "Mar (clipe)", .artist = "Lia"},
                       {.job_id = "job-2", .title = "Sol", .mp3 = other, .confirmed = true}};
        h.files->tags[other.generic_string()] = {.title = "Sol", .artist = "Lia", .album = "Verão"};
        QSignalSpy many(h.binding.get(), &SongEditBinding::openedMany);
        h.binding->editMany({}, {job, QStringLiteral("job-2"), QStringLiteral("sumiu")});
        QTRY_COMPARE(many.size(), 1);
        QCOMPARE(h.binding->manyCount(), 2);
        QCOMPARE(h.many(), (QStringList{"Lia", "", ""}));
        QVERIFY(h.binding->albumVaries());
        QCOMPARE(h.binding->saveMany({{"artist", "Ana"}}), QStringList{});
        QCOMPARE(h.edits->downloadEdit(job), (SongEdit{.artist = "Ana"}));
        QTRY_COMPARE(h.files->written(), (Writes{{other, {.artist = "Ana"}}}));
    }
    void anInvalidFieldIsRefusedForAll() {
        Harness h;
        h.openBoth();
        QCOMPARE(h.binding->saveMany({{"artist", "Ana"}, {"year", "0"}}), QStringList{"year"});
        QCOMPARE(h.binding->saveMany({{"album", QString(257, u'ç')}}), QStringList{"album"});
        QTest::qWait(50);
        QCOMPARE(h.files->written(), Writes{});
        // The form is still open: corrected, it saves.
        QCOMPARE(h.binding->saveMany({{"year", "2001"}}), QStringList{});
        QTRY_COMPARE(h.files->written().size(), std::size_t{2});
    }
    void theQueueSaysWhichFileARowIs() {
        Harness h;
        QCOMPARE(h.binding->queuedFile(QStringLiteral("row-1")), QString{});
        h.binding->setQueue([](const QString& id) { return id == QStringLiteral("row-1") ? song_text : QString{}; });
        QCOMPARE(h.binding->queuedFile(QStringLiteral("row-1")), song_text);
        QCOMPARE(h.binding->queuedFile(QStringLiteral("row-2")), QString{});
    }
    void withoutDownloadsThereIsNothingToImport() {
        Harness h;
        h.binding->setDownloads({});
        h.binding->refreshDownloads();
        QVERIFY(!h.binding->importing(song));
    }
};
QTEST_GUILESS_MAIN(SongEditBindingTests)
#include "SongEditBindingTests.moc"
