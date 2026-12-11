#pragma once

#include "m0/ports/MetadataExtractor.hpp"

#include <cstdint>
#include <filesystem>
#include <functional>
#include <optional>
#include <string>
#include <type_traits>

namespace music_player::m0 {

// What someone changed about a song. An absent field stays as the file says;
// an empty text or a zero takes the field away. Texts are in the form the
// metadata reader gives (sanitizeMetadataText).
struct SongEdit final {
    std::optional<std::string> title{};
    std::optional<std::string> artist{};
    std::optional<std::string> album{};
    std::optional<std::uint32_t> track_number{};
    std::optional<std::uint32_t> year{};

    bool operator==(const SongEdit&) const = default;
    [[nodiscard]] bool empty() const { return *this == SongEdit{}; }
    // The same song changed again: the newer fields prevail.
    void add(const SongEdit& newer) {
        const auto take = [](auto& field, const auto& value) {
            if (value)
                field = value;
        };
        take(title, newer.title);
        take(artist, newer.artist);
        take(album, newer.album);
        take(track_number, newer.track_number);
        take(year, newer.year);
    }
    void applyTo(MetadataTags& tags) const {
        const auto set = [](auto& tag, const auto& value) {
            using Value = typename std::remove_cvref_t<decltype(value)>::value_type;
            if (value)
                tag = *value == Value{} ? std::nullopt : value;
        };
        set(tags.title, title);
        set(tags.artist, artist);
        set(tags.album, album);
        set(tags.track_number, track_number);
        set(tags.year, year);
    }
};

enum class SongTagWriteStatus {
    Written,
    InUse,       // Something has the file open; a later attempt may work.
    Missing,     // No file there now, as with a drive that is not connected.
    Unsupported, // Not an MP3 this app reads.
    Refused,     // Protected, no space, or the copy did not pass its check.
};

// Puts the edit in the file. On anything but Written the file is as it was. May
// block: call it outside the interface thread.
using SongTagWriter = std::function<SongTagWriteStatus(const std::filesystem::path&, const SongEdit&)>;

} // namespace music_player::m0
