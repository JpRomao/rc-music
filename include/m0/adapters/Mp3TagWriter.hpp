#pragma once

#include "m0/ports/SongTagWriter.hpp"

namespace music_player::m0 {

// A SongTagWriter for MP3 files. Edits a copy in the same folder, checks it and
// only then puts it in the file's place, so an interrupted write never damages
// the song. Only the fields that differ change: the cover, the lyrics and the
// audio stay, the audio compared byte by byte. The texts must be in the form the
// metadata reader gives (sanitizeMetadataText).
[[nodiscard]] SongTagWriteStatus writeMp3Tags(const std::filesystem::path& path, const MetadataTags& tags);

} // namespace music_player::m0
