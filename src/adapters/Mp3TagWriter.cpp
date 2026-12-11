#include "m0/adapters/Mp3TagWriter.hpp"

#include "m0/adapters/TagLibMetadataExtractor.hpp"

#include <QDateTime>
#include <QFile>

#include <id3v2header.h>
#include <id3v2tag.h>
#include <mpegfile.h>
#include <mpegheader.h>
#include <tag.h>

#include <algorithm>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <optional>
#include <string>
#include <system_error>
#include <utility>
#include <variant>
#include <vector>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif

namespace music_player::m0 {
namespace {
namespace fs = std::filesystem;

[[nodiscard]] bool sameTags(const MetadataTags& a, const MetadataTags& b) {
    return a.title == b.title && a.artist == b.artist && a.album == b.album && a.track_number == b.track_number &&
           a.year == b.year;
}

[[nodiscard]] QString qtPath(const fs::path& path) {
#ifdef Q_OS_WIN
    return QString::fromStdWString(path.native());
#else
    return QString::fromStdString(path.native());
#endif
}

// Whether something has the file open in a way that keeps it from being replaced.
[[nodiscard]] bool inUse(const fs::path& path) {
#ifdef Q_OS_WIN
    const HANDLE handle =
        CreateFileW(path.c_str(), GENERIC_READ | DELETE, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    if (handle == INVALID_HANDLE_VALUE)
        return GetLastError() == ERROR_SHARING_VIOLATION;
    CloseHandle(handle);
#else
    static_cast<void>(path);
#endif
    return false;
}

[[nodiscard]] bool flushToDisk(const fs::path& path) {
#ifdef Q_OS_WIN
    const HANDLE handle = CreateFileW(path.c_str(), GENERIC_WRITE, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    if (handle == INVALID_HANDLE_VALUE)
        return false;
    const bool flushed = FlushFileBuffers(handle) != FALSE;
    CloseHandle(handle);
    return flushed;
#else
    return fs::exists(path);
#endif
}

struct Audio final {
    std::int64_t begin{0};
    std::int64_t size{0};
};

// The bytes between the first frame and the end of the last one.
[[nodiscard]] std::optional<Audio> audioIn(const fs::path& path) {
    TagLib::MPEG::File file{path.c_str(), false};
    if (!file.isValid())
        return std::nullopt;
    const std::int64_t first = file.firstFrameOffset();
    const std::int64_t last = file.lastFrameOffset();
    if (first < 0 || last < first)
        return std::nullopt;
    const TagLib::MPEG::Header header{&file, static_cast<TagLib::offset_t>(last), false};
    const auto end = std::min<std::int64_t>(file.length(), last + std::max(header.frameLength(), 4));
    return Audio{first, end - first};
}

[[nodiscard]] bool sameAudio(const fs::path& left_path, const fs::path& right_path) {
    const auto left_audio = audioIn(left_path);
    const auto right_audio = audioIn(right_path);
    if (!left_audio || !right_audio || left_audio->size != right_audio->size)
        return false;
    std::ifstream left{left_path, std::ios::binary};
    std::ifstream right{right_path, std::ios::binary};
    left.seekg(left_audio->begin);
    right.seekg(right_audio->begin);
    constexpr std::int64_t block = 1 << 16;
    std::vector<char> left_bytes(block);
    std::vector<char> right_bytes(block);
    for (auto remaining = left_audio->size; remaining > 0;) {
        const auto count = std::min(block, remaining);
        if (!left.read(left_bytes.data(), count) || !right.read(right_bytes.data(), count) ||
            !std::equal(left_bytes.begin(), left_bytes.begin() + count, right_bytes.begin()))
            return false;
        remaining -= count;
    }
    return true;
}

// Sets the fields that differ in every tag the file has, in its ID3v2 version.
[[nodiscard]] bool retag(const fs::path& path, const MetadataTags& from, const MetadataTags& to) {
    TagLib::MPEG::File file{path.c_str(), false};
    if (!file.isValid() || file.readOnly())
        return false;
    auto* const tag = file.tag();
    const auto text = [](const std::optional<std::string>& value) {
        return TagLib::String{value.value_or(std::string{}), TagLib::String::UTF8};
    };
    if (from.title != to.title)
        tag->setTitle(text(to.title));
    if (from.artist != to.artist)
        tag->setArtist(text(to.artist));
    if (from.album != to.album)
        tag->setAlbum(text(to.album));
    if (from.track_number != to.track_number)
        tag->setTrack(to.track_number.value_or(0));
    if (from.year != to.year)
        tag->setYear(to.year.value_or(0));
    const int kinds = TagLib::MPEG::File::ID3v2 | (file.hasID3v1Tag() ? TagLib::MPEG::File::ID3v1 : 0) |
                      (file.hasAPETag() ? TagLib::MPEG::File::APE : 0);
    const bool version_3 = file.hasID3v2Tag() && file.ID3v2Tag()->header()->majorVersion() == 3;
    return file.save(kinds, TagLib::File::StripNone, version_3 ? TagLib::ID3v2::v3 : TagLib::ID3v2::v4,
                     TagLib::File::DoNotDuplicate);
}

struct Copy final {
    fs::path path;
    explicit Copy(fs::path file) : path(std::move(file)) {}
    Copy(const Copy&) = delete;
    Copy& operator=(const Copy&) = delete;
    ~Copy() {
        std::error_code ignored;
        fs::remove(path, ignored);
    }
};

[[nodiscard]] SongTagWriteStatus statusOf(const MetadataReadErrorCode code, const fs::path& path) {
    std::error_code ignored;
    switch (code) {
    case MetadataReadErrorCode::SourceUnavailable:
        return fs::exists(path, ignored) ? SongTagWriteStatus::InUse : SongTagWriteStatus::Missing;
    case MetadataReadErrorCode::UnsupportedFormat:
    case MetadataReadErrorCode::InvalidData:
        return SongTagWriteStatus::Unsupported;
    case MetadataReadErrorCode::ReadFailed:
    case MetadataReadErrorCode::Cancelled:
        break;
    }
    return SongTagWriteStatus::Refused;
}

[[nodiscard]] SongTagWriteStatus write(const fs::path& path, const SongEdit& edit) {
    const TagLibMetadataExtractor extractor;
    const auto read = extractor.read(path);
    if (const auto* const error = std::get_if<MetadataReadError>(&read))
        return statusOf(error->code, path);
    const auto& song = std::get<TrackMetadata>(read);
    if (song.audio.container != "MP3")
        return SongTagWriteStatus::Unsupported;
    auto tags = song.tags;
    edit.applyTo(tags);
    if (sameTags(song.tags, tags))
        return SongTagWriteStatus::Written;
    const auto size = fs::file_size(path);
    const auto modified = fs::last_write_time(path);
    if ((fs::status(path).permissions() & fs::perms::owner_write) == fs::perms::none)
        return SongTagWriteStatus::Refused;
    if (inUse(path))
        return SongTagWriteStatus::InUse;

    // One name per song: an interrupted write leaves at most this copy, and the next one reuses it.
    auto copy_path = path;
    copy_path += ".rcmusic-tmp";
    const Copy copy{std::move(copy_path)};
    fs::copy_file(path, copy.path, fs::copy_options::overwrite_existing);
    if (!retag(copy.path, song.tags, tags))
        return SongTagWriteStatus::Refused;
    const auto edited = extractor.read(copy.path);
    const auto* const result = std::get_if<TrackMetadata>(&edited);
    if (result == nullptr || !sameTags(result->tags, tags) || result->audio.duration_ms != song.audio.duration_ms ||
        result->artwork.has_value() != song.artwork.has_value() || !sameAudio(path, copy.path) ||
        !flushToDisk(copy.path))
        return SongTagWriteStatus::Refused;
    if (QFile original{qtPath(path)}, replacement{qtPath(copy.path)};
        replacement.open(QIODevice::ReadWrite | QIODevice::ExistingOnly)) {
        // Best effort: the date the song came to the library, not a reason to refuse the edit.
        static_cast<void>(
            replacement.setFileTime(original.fileTime(QFileDevice::FileBirthTime), QFileDevice::FileBirthTime));
    }
    if (fs::file_size(path) != size || fs::last_write_time(path) != modified)
        return SongTagWriteStatus::InUse;
    std::error_code error;
    fs::rename(copy.path, path, error);
    if (!error)
        return SongTagWriteStatus::Written;
    return inUse(path) ? SongTagWriteStatus::InUse : SongTagWriteStatus::Refused;
}
} // namespace

SongTagWriteStatus writeMp3Tags(const fs::path& path, const SongEdit& edit) {
    try {
        return write(path, edit);
    } catch (...) {
        return SongTagWriteStatus::Refused;
    }
}

} // namespace music_player::m0
