#pragma once

#include "m0/ports/MetadataExtractor.hpp"

#include <filesystem>
#include <functional>

namespace music_player::m0 {

enum class SongTagWriteStatus {
    Written,
    InUse,       // Something has the file open; a later attempt may work.
    Missing,     // No file there now, as with a drive that is not connected.
    Unsupported, // Not an MP3 this app reads.
    Refused,     // Protected, no space, or the copy did not pass its check.
};

// Makes the file say exactly these tags; an empty field leaves it. On anything
// but Written the file is as it was. May block: call it outside the interface thread.
using SongTagWriter = std::function<SongTagWriteStatus(const std::filesystem::path&, const MetadataTags&)>;

} // namespace music_player::m0
