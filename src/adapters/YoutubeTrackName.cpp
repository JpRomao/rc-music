#include "YoutubeTrackName.hpp"

#include <QRegularExpression>
#include <QSet>
#include <QStringList>

#include <algorithm>

namespace music_player::m0 {
namespace {
const QSet<QString>& leftoverWords() {
    static const QSet<QString> words{
        QStringLiteral("official"),    QStringLiteral("oficial"),    QStringLiteral("music"),
        QStringLiteral("música"),      QStringLiteral("musica"),     QStringLiteral("video"),
        QStringLiteral("vídeo"),       QStringLiteral("videoclip"),  QStringLiteral("videoclipe"),
        QStringLiteral("clip"),        QStringLiteral("clipe"),      QStringLiteral("audio"),
        QStringLiteral("áudio"),       QStringLiteral("lyric"),      QStringLiteral("lyrics"),
        QStringLiteral("letra"),       QStringLiteral("letras"),     QStringLiteral("legenda"),
        QStringLiteral("legendado"),   QStringLiteral("tradução"),   QStringLiteral("traduzido"),
        QStringLiteral("visualizer"),  QStringLiteral("visualiser"), QStringLiteral("mv"),
        QStringLiteral("m/v"),         QStringLiteral("hd"),         QStringLiteral("hq"),
        QStringLiteral("uhd"),         QStringLiteral("fhd"),        QStringLiteral("4k"),
        QStringLiteral("8k"),          QStringLiteral("720p"),       QStringLiteral("1080p"),
        QStringLiteral("60fps"),       QStringLiteral("com"),        QStringLiteral("with")};
    return words;
}
// Only a text made entirely of these words is a leftover: "Official Live Video" names a version and stays.
bool leftover(const QString& text) {
    static const QRegularExpression separators(QStringLiteral("[\\s\\-–—+&,.]+"));
    const auto words = text.toLower().split(separators, Qt::SkipEmptyParts);
    return !words.isEmpty() &&
           std::ranges::all_of(words, [](const QString& word) { return leftoverWords().contains(word); });
}
QString withoutLeftoverBrackets(QString text) {
    static const QRegularExpression bracket(QStringLiteral("\\(([^()]*)\\)|\\[([^\\[\\]]*)\\]|【([^【】]*)】"));
    qsizetype from = 0;
    for (auto match = bracket.match(text, from); match.hasMatch(); match = bracket.match(text, from)) {
        const auto inside = match.captured(1) + match.captured(2) + match.captured(3);
        if (leftover(inside)) {
            text.replace(match.capturedStart(), match.capturedLength(), QStringLiteral(" "));
            from = match.capturedStart();
        } else {
            from = match.capturedEnd();
        }
    }
    return text.simplified();
}
const QRegularExpression& dash() {
    static const QRegularExpression value(QStringLiteral("\\s[-–—]\\s"));
    return value;
}
QString withoutLeftoverTail(QString text) {
    static const QRegularExpression last_part(QStringLiteral("^(.*\\S)\\s+[-–—|]\\s+([^|]*?)$"));
    static const QRegularExpression loose(
        QStringLiteral("^(.*\\S)\\s+(?:official\\s+(?:(?:music|lyric|lyrics|hd)\\s+)?(?:video|audio|visualizer)|"
                       "(?:video\\s*|vídeo\\s*)?clipe\\s+oficial|[áa]udio\\s+oficial|v[íi]deo\\s+oficial|"
                       "lyrics?\\s+video)$"),
        QRegularExpression::CaseInsensitiveOption);
    for (;;) {
        // A single word after the only dash may be the song itself ("Madonna - Music").
        if (const auto match = last_part.match(text);
            match.hasMatch() && leftover(match.captured(2)) &&
            (match.captured(2).contains(u' ') || dash().match(match.captured(1)).hasMatch()))
            text = match.captured(1);
        else if (const auto trailing = loose.match(text); trailing.hasMatch())
            text = trailing.captured(1);
        else
            return text;
    }
}
QString withoutQuotes(const QString& text) {
    static const QRegularExpression quoted(QStringLiteral("^(?:\"([^\"]+)\"|“([^“”]+)”)$"));
    const auto match = quoted.match(text);
    return match.hasMatch() ? (match.captured(1) + match.captured(2)).trimmed() : text;
}
QString channelArtist(const QString& channel) {
    static const QRegularExpression suffix(QStringLiteral("^(.*\\S)(?:\\s+-\\s+Topic|\\s*VEVO|\\s+(?:Oficial|Official))$"));
    const auto match = suffix.match(channel);
    return match.hasMatch() ? match.captured(1) : channel;
}
} // namespace

YoutubeTrackName youtubeTrackName(const QString& title, const QString& channel) {
    const auto full = title.simplified(), source = channel.simplified();
    const auto artist = channelArtist(source);
    // YouTube generates these channels from the record label's data: the title is already the song's name.
    if (source.endsWith(QStringLiteral(" - Topic")))
        return {full, artist};
    static const QRegularExpression leading(QStringLiteral("^[-–—|]\\s+"));
    auto name = withoutLeftoverTail(withoutLeftoverBrackets(full));
    name.remove(leading);
    if (name.isEmpty())
        name = full;
    const auto split = dash().match(name);
    if (!split.hasMatch())
        return {withoutQuotes(name), artist};
    const auto left = name.left(split.capturedStart()).trimmed(), right = name.mid(split.capturedEnd()).trimmed();
    if (!artist.isEmpty() && right.compare(artist, Qt::CaseInsensitive) == 0)
        return {withoutQuotes(left), right};
    return {withoutQuotes(right), left};
}
} // namespace music_player::m0
