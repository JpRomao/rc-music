#include "m0/adapters/Mp3TagWriter.hpp"
#include "m0/adapters/TagLibMetadataExtractor.hpp"

#include <catch2/catch_test_macros.hpp>

#include <QByteArray>
#include <QDir>
#include <QFile>
#include <QTemporaryDir>

#include <apetag.h>
#include <id3v1tag.h>
#include <id3v2header.h>
#include <id3v2tag.h>
#include <mpegfile.h>
#include <textidentificationframe.h>
#include <unsynchronizedlyricsframe.h>

#include <filesystem>
#include <string>
#include <system_error>
#include <utility>
#include <variant>

#ifndef M0_TEST_AUDIO_PRODUCT_CORPUS_ROOT
#error "M0_TEST_AUDIO_PRODUCT_CORPUS_ROOT must identify the authenticated product corpus"
#endif

namespace music_player::m0::test {
namespace {
namespace fs = std::filesystem;

const fs::path fixtures = fs::path{M0_TEST_AUDIO_PRODUCT_CORPUS_ROOT} / "fixtures";

// A private copy: the corpus itself is never edited.
struct Song final {
    QTemporaryDir directory;
    fs::path path;

    explicit Song(const fs::path& fixture, const fs::path& name = L"Canção é.mp3")
        : path(fs::path{directory.path().toStdWString()} / name) {
        fs::copy_file(fixtures / fixture, path);
        fs::permissions(path, fs::perms::owner_write, fs::perm_options::add);
    }
    ~Song() {
        std::error_code ignored;
        fs::permissions(path, fs::perms::owner_write, fs::perm_options::add, ignored);
    }
    [[nodiscard]] QByteArray bytes() const {
        QFile file{QString::fromStdWString(path.wstring())};
        REQUIRE(file.open(QIODevice::ReadOnly));
        return file.readAll();
    }
    [[nodiscard]] TrackMetadata read() const {
        const auto result = TagLibMetadataExtractor{}.read(path);
        REQUIRE(std::holds_alternative<TrackMetadata>(result));
        return std::get<TrackMetadata>(result);
    }
    // Only the song is in the folder: no copy was left behind.
    [[nodiscard]] bool alone() const {
        return std::distance(fs::directory_iterator{path.parent_path()}, fs::directory_iterator{}) == 1;
    }
    // The frames, from the first to the end of the file before any trailing tag.
    [[nodiscard]] QByteArray audio(const qsizetype trailing = 0) const {
        TagLib::MPEG::File file{path.c_str()};
        const auto all = bytes();
        return all.mid(file.firstFrameOffset(), all.size() - file.firstFrameOffset() - trailing);
    }
};

void requireTags(const MetadataTags& tags, const MetadataTags& expected) {
    REQUIRE(tags.title == expected.title);
    REQUIRE(tags.artist == expected.artist);
    REQUIRE(tags.album == expected.album);
    REQUIRE(tags.track_number == expected.track_number);
    REQUIRE(tags.year == expected.year);
}

const SongEdit edited{.title = "Tempo Perdido — ao vivo 日本",
                      .artist = "Legião Urbana",
                      .album = "Dois",
                      .track_number = 3,
                      .year = 1986};
// Takes every field away.
const SongEdit cleared{.title = "", .artist = "", .album = "", .track_number = 0, .year = 0};

[[nodiscard]] MetadataTags tagsOf(const SongEdit& edit) {
    MetadataTags tags;
    edit.applyTo(tags);
    return tags;
}
} // namespace

TEST_CASE("An edit changes the tags of an MP3 and nothing else", "[metadata][song-tags]") {
    Song song{"artwork/mp3-png-bytes-at.mp3"};
    {
        TagLib::MPEG::File file{song.path.c_str()};
        auto* const lyrics = new TagLib::ID3v2::UnsynchronizedLyricsFrame;
        lyrics->setText("uma letra");
        file.ID3v2Tag()->addFrame(lyrics);
        REQUIRE(file.save(TagLib::MPEG::File::ID3v2, TagLib::File::StripNone));
    }
    const auto audio = song.audio();
    const auto before = song.read();
    REQUIRE(before.artwork);

    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::Written);

    const auto after = song.read();
    requireTags(after.tags, tagsOf(edited));
    REQUIRE(after.artwork);
    REQUIRE(*after.artwork->rgba8888 == *before.artwork->rgba8888);
    REQUIRE(after.audio.duration_ms == before.audio.duration_ms);
    REQUIRE(song.audio() == audio);
    REQUIRE(song.alone());
    TagLib::MPEG::File file{song.path.c_str()};
    REQUIRE(file.ID3v2Tag()->frameList("USLT").front()->toString() == "uma letra");
    REQUIRE_FALSE(file.hasID3v1Tag());
    REQUIRE_FALSE(file.hasAPETag());
}

TEST_CASE("A field that did not change keeps what the file says about it", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    {
        TagLib::MPEG::File file{song.path.c_str()};
        auto* const tag = file.ID3v2Tag();
        for (const auto& [id, text] : {std::pair{"TRCK", "3/12"}, std::pair{"TDRC", "1986-07-21"}}) {
            tag->removeFrames(id);
            auto* const frame = new TagLib::ID3v2::TextIdentificationFrame{id};
            frame->setText(text);
            tag->addFrame(frame);
        }
        REQUIRE(file.save(TagLib::MPEG::File::ID3v2, TagLib::File::StripNone, TagLib::ID3v2::v4));
    }
    auto tags = song.read().tags;
    REQUIRE(tags.track_number == 3);
    REQUIRE(tags.year == 1986);
    tags.title = "Outro nome";
    REQUIRE(writeMp3Tags(song.path, {.title = "Outro nome"}) == SongTagWriteStatus::Written);
    requireTags(song.read().tags, tags);
    TagLib::MPEG::File file{song.path.c_str()};
    REQUIRE(file.ID3v2Tag()->frameList("TRCK").front()->toString() == "3/12");
    REQUIRE(file.ID3v2Tag()->frameList("TDRC").front()->toString() == "1986-07-21");
}

TEST_CASE("An edit keeps the version of the tag in the file", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    REQUIRE(song.bytes().startsWith(QByteArray("ID3\x03", 4)));
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::Written);
    requireTags(song.read().tags, tagsOf(edited));
    REQUIRE(song.bytes().startsWith(QByteArray("ID3\x03", 4)));
}

TEST_CASE("An emptied field leaves every tag of the file", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    {
        TagLib::MPEG::File file{song.path.c_str()};
        for (TagLib::Tag* const tag :
             {static_cast<TagLib::Tag*>(file.ID3v2Tag(true)), static_cast<TagLib::Tag*>(file.ID3v1Tag(true)),
              static_cast<TagLib::Tag*>(file.APETag(true))}) {
            tag->setTitle("Antigo");
            tag->setArtist("Alguém");
            tag->setAlbum("Disco");
            tag->setTrack(7);
            tag->setYear(1999);
        }
        REQUIRE(file.save(TagLib::MPEG::File::AllTags, TagLib::File::StripNone));
    }
    auto only_title = cleared;
    only_title.title = "Novo";
    REQUIRE(writeMp3Tags(song.path, only_title) == SongTagWriteStatus::Written);
    requireTags(song.read().tags, tagsOf(only_title));
    {
        TagLib::MPEG::File file{song.path.c_str()};
        REQUIRE(file.hasID3v1Tag());
        REQUIRE(file.hasAPETag());
        REQUIRE(file.ID3v1Tag()->title() == "Novo");
        REQUIRE(file.APETag()->artist().isEmpty());
    }
    REQUIRE(writeMp3Tags(song.path, cleared) == SongTagWriteStatus::Written);
    const auto nothing = song.read();
    requireTags(nothing.tags, {});
    REQUIRE(nothing.display_title == "Canção é");
}

TEST_CASE("A file with only old tags keeps their fields in the new one", "[metadata][song-tags]") {
    // Other players read only the newest kind of tag.
    for (const bool ape : {false, true}) {
        Song song{"valid/mp3-cbr-stereo.mp3"};
        {
            TagLib::MPEG::File file{song.path.c_str()};
            TagLib::Tag* const tag = ape ? static_cast<TagLib::Tag*>(file.APETag(true)) : file.ID3v1Tag(true);
            tag->setTitle("Antigo");
            tag->setArtist("Alguem");
            tag->setAlbum("Disco");
            tag->setYear(1999);
            REQUIRE(file.save(ape ? TagLib::MPEG::File::APE : TagLib::MPEG::File::ID3v1, TagLib::File::StripOthers));
        }
        REQUIRE(writeMp3Tags(song.path, {.title = "Novo", .album = ""}) == SongTagWriteStatus::Written);
        requireTags(song.read().tags, {.title = "Novo", .artist = "Alguem", .year = 1999});
        TagLib::MPEG::File file{song.path.c_str()};
        REQUIRE(file.hasID3v2Tag());
        REQUIRE(file.ID3v2Tag()->title() == "Novo");
        REQUIRE(file.ID3v2Tag()->artist() == "Alguem");
        REQUIRE(file.ID3v2Tag()->album().isEmpty());
        REQUIRE(file.ID3v2Tag()->year() == 1999);
    }
}

TEST_CASE("An edit keeps the fields that the version of the tag does not have", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    {
        TagLib::MPEG::File file{song.path.c_str()};
        auto* const mood = new TagLib::ID3v2::TextIdentificationFrame{"TMOO"};
        mood->setText("calma");
        file.ID3v2Tag()->addFrame(mood);
        REQUIRE(file.save(TagLib::MPEG::File::ID3v2, TagLib::File::StripNone, TagLib::ID3v2::v4));
    }
    {
        // The kind of tag some programs write: an old version with fields of the newer one. Short frames look the same.
        QFile file{QString::fromStdWString(song.path.wstring())};
        REQUIRE(file.open(QIODevice::ReadWrite | QIODevice::ExistingOnly));
        REQUIRE(file.seek(3));
        REQUIRE(file.write("\x03", 1) == 1);
    }
    REQUIRE(writeMp3Tags(song.path, {.title = "Novo"}) == SongTagWriteStatus::Written);
    TagLib::MPEG::File file{song.path.c_str()};
    REQUIRE(file.ID3v2Tag()->title() == "Novo");
    REQUIRE(file.ID3v2Tag()->frameList("TMOO").size() == 1);
    REQUIRE(file.ID3v2Tag()->frameList("TMOO").front()->toString() == "calma");
}

TEST_CASE("A song with a long name takes an edit", "[metadata][song-tags]") {
    // The longest name there is.
    Song song{"valid/mp3-cbr-stereo.mp3", "curto.mp3"};
    const auto root = QDir::toNativeSeparators(song.directory.path()).toStdWString();
    const auto longest = fs::path{root} / (std::wstring(258 - root.size() - 5, L'a') + L".mp3");
    REQUIRE(longest.native().size() == 258);
    fs::rename(song.path, longest);
    song.path = longest;
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::Written);
    requireTags(song.read().tags, tagsOf(edited));
    REQUIRE(song.alone());
}

TEST_CASE("A copy that cannot be made yet waits", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    const auto before = song.bytes();
    // Something has the folder's last copy open: the search index, the antivirus.
    const auto copy = songCopyPath(song.path);
    REQUIRE(copy.parent_path() == song.path.parent_path());
    fs::copy_file(song.path, copy);
    QFile reader{QString::fromStdWString(copy.wstring())};
    REQUIRE(reader.open(QIODevice::ReadOnly));
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::InUse);
    REQUIRE(song.bytes() == before);
    reader.close();
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::Written);
    REQUIRE(song.alone());
}

TEST_CASE("The same information leaves the file alone", "[metadata][song-tags]") {
    Song song{"valid/mp3-unicode-tags.mp3"};
    const auto before = song.bytes();
    const auto written = fs::last_write_time(song.path);
    const auto tags = song.read().tags;
    REQUIRE(tags.title);
    REQUIRE(writeMp3Tags(song.path, {.title = tags.title, .artist = tags.artist}) == SongTagWriteStatus::Written);
    REQUIRE(writeMp3Tags(song.path, {}) == SongTagWriteStatus::Written);
    REQUIRE(song.bytes() == before);
    REQUIRE(fs::last_write_time(song.path) == written);
}

TEST_CASE("A song that is open elsewhere waits and stays as it was", "[metadata][song-tags]") {
    Song song{"valid/mp3-cbr-stereo.mp3"};
    const auto before = song.bytes();
    QFile player{QString::fromStdWString(song.path.wstring())};
    REQUIRE(player.open(QIODevice::ReadOnly));
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::InUse);
    REQUIRE(song.bytes() == before);
    REQUIRE(song.alone());
    player.close();
    REQUIRE(writeMp3Tags(song.path, edited) == SongTagWriteStatus::Written);
    REQUIRE(song.alone());
}

TEST_CASE("A file that cannot take an edit stays as it was", "[metadata][song-tags]") {
    Song protected_song{"valid/mp3-cbr-stereo.mp3"};
    const auto before = protected_song.bytes();
    fs::permissions(protected_song.path, fs::perms::_All_write, fs::perm_options::remove);
    REQUIRE(writeMp3Tags(protected_song.path, edited) == SongTagWriteStatus::Refused);
    REQUIRE(protected_song.bytes() == before);
    REQUIRE(protected_song.alone());

    Song wave{"valid/wav-pcm-mono.wav", "wave.mp3"};
    const auto wave_before = wave.bytes();
    REQUIRE(writeMp3Tags(wave.path, edited) == SongTagWriteStatus::Unsupported);
    REQUIRE(wave.bytes() == wave_before);
    REQUIRE(wave.alone());

    REQUIRE(writeMp3Tags(wave.path.parent_path() / "gone.mp3", edited) == SongTagWriteStatus::Missing);
    REQUIRE(wave.alone());
}

} // namespace music_player::m0::test
