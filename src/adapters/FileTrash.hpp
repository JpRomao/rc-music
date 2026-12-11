#pragma once

#include <QString>

namespace music_player::m0 {

// Moves one file to the Recycle Bin of this computer. True only once the file
// is no longer at that path, which includes a file that was already gone. Never
// deletes it for good: without a Recycle Bin, or with the file in use, it stays.
// May block; call it outside the interface thread.
[[nodiscard]] bool moveFileToTrash(const QString& path, QString* path_in_trash = nullptr);

} // namespace music_player::m0
