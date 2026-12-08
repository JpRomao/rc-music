.pragma library

// One row of a recordings list: title, artist and album; the time on the right; chips for the synchronized
// formats, a duration more than 3 s away from the query (only when queryDuration is above zero) and an
// instrumental recording. The texts and chip tones come from the caller, as a library script has no access to them.
function recordingRow(recording, key, queryDuration, texts, tones) {
    const chips = [];
    if ((recording.formats ?? []).some(format => format.synchronized === true))
        chips.push({
            text: texts.synced,
            tone: tones.neutral
        });
    let time = "";
    const seconds = Math.round((recording.durationMs ?? 0) / 1000);
    if (seconds > 0) {
        time = texts.time.arg(Math.floor(seconds / 60)).arg(String(seconds % 60).padStart(2, "0"));
        if (queryDuration > 0 && Math.abs(seconds - queryDuration) > 3)
            chips.push({
                text: texts.differentDuration,
                tone: tones.warning
            });
    }
    if (recording.instrumental)
        chips.push({
            text: texts.instrumental,
            tone: tones.neutral
        });
    return {
        key: String(key),
        title: [recording.title, recording.artist, recording.album].filter(value => !!value).join(" · "),
        detail: "",
        chips: chips,
        trailingText: time,
        hasMore: false
    };
}
