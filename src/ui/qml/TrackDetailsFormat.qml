import QtQml

// Turns the track details values into the text both details surfaces show.
QtObject {
    required property TrackDetailsText labels
    // The frozen fixture keeps the texts of the M0 shell.
    property bool legacy: false

    function pick(current, legacyText) {
        return legacy ? legacyText : current;
    }

    function formatInteger(value) {
        const digits = String(value);
        let grouped = "";
        for (let index = 0; index < digits.length; ++index) {
            if (index > 0 && (digits.length - index) % 3 === 0)
                grouped += labels.groupSeparator;
            grouped += digits.charAt(index);
        }
        return grouped;
    }

    function formatText(template, replacements) {
        let result = template;
        for (const key in replacements)
            result = result.replace("{" + key + "}", replacements[key]);
        return result;
    }

    function formatDuration(milliseconds) {
        const totalSeconds = Math.floor(Number(milliseconds) / 1000);
        const hours = Math.floor(totalSeconds / 3600);
        const minutes = Math.floor((totalSeconds % 3600) / 60);
        const seconds = totalSeconds % 60;
        const twoDigits = value => value < 10 ? "0" + value : value.toString();
        return hours > 0 ? hours + ":" + twoDigits(minutes) + ":" + twoDigits(seconds) : twoDigits(minutes) + ":" + twoDigits(seconds);
    }

    function formatBitrate(bitsPerSecond) {
        return formatText(labels.kilobitsPerSecondValue, {
            value: formatInteger(Math.round(Number(bitsPerSecond) / 1000))
        });
    }

    function formatSampleRate(hertz) {
        return formatText(labels.hertzValue, {
            value: formatInteger(hertz)
        });
    }

    function formatBitDepth(bits) {
        return formatText(labels.bitsValue, {
            value: formatInteger(bits)
        });
    }

    function formatFileSize(bytesText) {
        return formatText(labels.bytesValue, {
            value: formatInteger(bytesText)
        });
    }

    function metadataFieldName(field) {
        switch (field) {
        case "title":
            return labels.title;
        case "artist":
            return labels.artist;
        case "album":
            return labels.album;
        case "track_number":
            return labels.trackNumber;
        case "year":
            return labels.year;
        default:
            return labels.unknownField;
        }
    }

    function metadataReadFailure(errorCode) {
        switch (errorCode) {
        case "source_unavailable":
            return pick(labels.metadataSourceUnavailable, labels.legacyMetadataSourceUnavailable);
        case "unsupported_format":
            return pick(labels.metadataUnsupportedFormat, labels.legacyMetadataUnsupportedFormat);
        case "invalid_data":
            return pick(labels.metadataInvalidData, labels.legacyMetadataInvalidData);
        default:
            return pick(labels.metadataReadFailed, labels.legacyMetadataReadFailed);
        }
    }

    function formatDiagnostic(diagnostic) {
        switch (diagnostic.code) {
        case "metadata_text_sanitized":
            return formatText(labels.metadataTextSanitized, {
                field: metadataFieldName(diagnostic.field)
            });
        case "metadata_invalid_value":
            return formatText(labels.metadataInvalidValue, {
                field: metadataFieldName(diagnostic.field)
            });
        case "metadata_field_too_large":
            return formatText(labels.metadataFieldTooLarge, {
                field: metadataFieldName(diagnostic.field),
                observed: formatInteger(diagnostic.observedBytesText),
                limit: formatInteger(diagnostic.limitBytesText)
            });
        case "metadata_total_too_large":
            return formatText(labels.metadataTotalTooLarge, {
                field: metadataFieldName(diagnostic.field),
                observed: formatInteger(diagnostic.observedBytesText),
                limit: formatInteger(diagnostic.limitBytesText)
            });
        case "artwork_encoded_bytes_exceeded":
            return formatText(pick(labels.artworkEncodedBytesExceeded, labels.legacyArtworkEncodedBytesExceeded), {
                bytes: formatInteger(diagnostic.encodedBytesText)
            });
        case "artwork_axis_pixels_exceeded":
            return formatText(pick(labels.artworkAxisPixelsExceeded, labels.legacyArtworkAxisPixelsExceeded), {
                width: formatInteger(diagnostic.widthPixels),
                height: formatInteger(diagnostic.heightPixels)
            });
        case "artwork_pixel_count_exceeded":
            return pick(labels.artworkPixelCountExceeded, labels.legacyArtworkPixelCountExceeded);
        case "artwork_invalid_data":
            return pick(labels.artworkInvalidData, labels.legacyArtworkInvalidData);
        case "metadata_read_failed":
            return metadataReadFailure(diagnostic.errorCode);
        case "metadata_read_cancelled":
            return pick(labels.metadataReadCancelled, labels.legacyMetadataReadCancelled);
        case "metadata_read_expired":
            return pick(labels.metadataReadExpired, labels.legacyMetadataReadExpired);
        case "playback_error":
            switch (diagnostic.errorCode) {
            case "source_unavailable":
                return labels.playbackSourceUnavailable;
            case "invalid_media":
                return labels.playbackInvalidMedia;
            case "access_denied":
                return labels.playbackAccessDenied;
            default:
                return labels.playbackFailed;
            }
        default:
            return labels.unknownDiagnostic;
        }
    }

    function formatDiagnostics(diagnostics) {
        const messages = [];
        for (const diagnostic of diagnostics)
            messages.push(formatDiagnostic(diagnostic));
        return messages.join("\n");
    }
}
