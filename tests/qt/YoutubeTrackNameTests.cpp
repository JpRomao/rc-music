#include "adapters/YoutubeTrackName.hpp"

#include <QTest>

using namespace music_player::m0;

class YoutubeTrackNameTests final : public QObject {
    Q_OBJECT
  private slots:
    void guesses_data() {
        QTest::addColumn<QString>("title");
        QTest::addColumn<QString>("channel");
        QTest::addColumn<QString>("music");
        QTest::addColumn<QString>("artist");
        const auto row = [](const char* tag, const char* title, const char* channel, const char* music,
                            const char* artist) {
            QTest::newRow(tag) << QString::fromUtf8(title) << QString::fromUtf8(channel) << QString::fromUtf8(music)
                               << QString::fromUtf8(artist);
        };
        row("channel is the artist", "Canção do Mar", "Lia Campos", "Canção do Mar", "Lia Campos");
        row("dash splits", "Lia Campos - Canção do Mar", "Selo X", "Canção do Mar", "Lia Campos");
        row("en dash splits", "Lia Campos – Canção do Mar", "Selo X", "Canção do Mar", "Lia Campos");
        row("only the first dash splits", "Lia - Mar - Parte 2", "Selo X", "Mar - Parte 2", "Lia");
        row("dash inside a word stays", "Bem-te-vi", "Lia Campos", "Bem-te-vi", "Lia Campos");
        row("channel on the right", "Canção do Mar - Lia Campos", "Lia Campos", "Canção do Mar", "Lia Campos");
        row("official video", "Lia - Mar (Official Video)", "Lia", "Mar", "Lia");
        row("official music video in brackets", "Lia - Mar [Official Music Video]", "Lia", "Mar", "Lia");
        row("clipe oficial", "Lia - Mar (Clipe Oficial)", "Lia", "Mar", "Lia");
        row("video with accent", "Lia - Mar (Vídeo Oficial) [4K]", "Lia", "Mar", "Lia");
        row("lyric video", "Lia - Mar (Lyric Video)", "Lia", "Mar", "Lia");
        row("cjk brackets", "Lia - Mar【MV】", "Lia", "Mar", "Lia");
        row("noise after a bar", "Lia - Mar | Official Video", "Lia", "Mar", "Lia");
        row("noise after a dash", "Lia - Mar - Clipe Oficial", "Lia", "Mar", "Lia");
        row("only noise after the dash", "Mar - Official Video", "Lia Campos", "Mar", "Lia Campos");
        row("one common word is a song", "Madonna - Music", "Madonna", "Music", "Madonna");
        row("one word after the song", "Lia - Mar - Lyrics", "Lia", "Mar", "Lia");
        row("loose trailing noise", "Lia - Mar Official Video", "Lia", "Mar", "Lia");
        row("live version stays", "Lia - Mar (Ao Vivo)", "Lia", "Mar (Ao Vivo)", "Lia");
        row("mixed bracket stays", "Lia - Mar (Official Live Video)", "Lia", "Mar (Official Live Video)", "Lia");
        row("remix and feat stay", "Lia - Mar (feat. Rui) [Remix]", "Lia", "Mar (feat. Rui) [Remix]", "Lia");
        row("quotes around the song", "Lia - “Mar”", "Lia", "Mar", "Lia");
        row("topic channel", "Mar - Remastered 2011", "Lia Campos - Topic", "Mar - Remastered 2011", "Lia Campos");
        row("vevo channel", "Mar", "LiaCamposVEVO", "Mar", "LiaCampos");
        row("official channel", "Mar", "Lia Campos Oficial", "Mar", "Lia Campos");
        row("no channel", "Mar", "", "Mar", "");
        row("title that is only noise stays", "Official Video", "Lia", "Official Video", "Lia");
        row("loose spaces", "  Lia   -  Mar  ", " Lia ", "Mar", "Lia");
        row("nothing before the dash", "- Mar", "Lia", "Mar", "Lia");
    }
    void guesses() {
        QFETCH(QString, title);
        QFETCH(QString, channel);
        QFETCH(QString, music);
        QFETCH(QString, artist);
        const auto guess = youtubeTrackName(title, channel);
        QCOMPARE(guess.music, music);
        QCOMPARE(guess.artist, artist);
    }
};
QTEST_GUILESS_MAIN(YoutubeTrackNameTests)
#include "YoutubeTrackNameTests.moc"
