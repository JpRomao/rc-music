#pragma once

#include "m0/ports/SongTagWriter.hpp"

namespace music_player::m0 {

// A SongTagWriter for MP3 files. Edits a copy in the same folder, checks it and
// only then puts it in the file's place, so an interrupted write never damages
// the song. Only the edited fields that differ change: the cover, the lyrics and
// the audio stay, the audio compared byte by byte.
[[nodiscard]] SongTagWriteStatus writeMp3Tags(const std::filesystem::path& path, const SongEdit& edit);
// Where that copy is. One name per song: an interrupted write leaves at most this file, and the next one reuses it.
[[nodiscard]] std::filesystem::path songCopyPath(const std::filesystem::path& path);

} // namespace music_player::m0
