#include "adapters/FileTrash.hpp"

#include <QFile>
#include <QFileInfo>

namespace music_player::m0 {

bool moveFileToTrash(const QString& path, QString* path_in_trash) {
    const QFileInfo file{path};
    if (!file.exists() && !file.isSymLink())
        return true;
    return file.isFile() && QFile::moveToTrash(path, path_in_trash);
}

} // namespace music_player::m0
