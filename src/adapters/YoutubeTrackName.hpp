#pragma once

#include <QString>

namespace music_player::m0 {
struct YoutubeTrackName final {
    QString music{}, artist{};
    bool operator==(const YoutubeTrackName&) const = default;
};
// A first guess for the download form, from the video title and the channel
// alone: "Artist - Song" splits at the dash, otherwise the channel is the
// artist. Leftovers such as "(Official Video)" go away; what tells versions
// apart ("ao vivo", "remix", "feat.") stays. The person can edit the result.
[[nodiscard]] YoutubeTrackName youtubeTrackName(const QString& title, const QString& channel);
} // namespace music_player::m0
