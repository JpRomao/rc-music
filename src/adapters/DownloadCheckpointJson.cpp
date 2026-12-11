#include "adapters/DownloadCheckpointJson.hpp"
#include "adapters/DirectMediaPolicy.hpp"
#include "adapters/YoutubeAudioCodec.hpp"

#include <QCryptographicHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QSet>
#include <QString>

#include <algorithm>
#include <array>
#include <cmath>
#include <limits>
#include <string_view>

namespace music_player::m0 {
namespace {

constexpr std::string_view owner = "rc-music-download-checkpoint";
constexpr int archive_schema_version = 2;
constexpr int resume_schema_version = 3;
constexpr int removal_schema_version = 4;
constexpr std::string_view resume_youtube_request_id = "00000000-0000-4000-8000-000000000000";
constexpr std::array<std::string_view, 2> media_kind_names{"audio", "video"};
constexpr std::array<std::string_view, 12> state_names{"queued",        "downloading", "converting", "publishing",
                                                       "cancelling",    "completed",   "cancelled",  "failed",
                                                       "import-failed", "interrupted", "importing",  "imported"};
constexpr std::array<std::string_view, 14> error_names{
    "none",           "unavailable", "network",     "expired", "restricted", "unsupported-media", "no-audio",
    "limit-exceeded", "conversion",  "publication", "import",  "timeout",    "invalid-result",    "source-rejected"};

QString latin(const std::string_view text) {
    return QString::fromLatin1(text.data(), static_cast<qsizetype>(text.size()));
}

bool scalarString(const QString& text) { return QString::fromUtf8(text.toUtf8()) == text; }

std::optional<QString> utf8Text(const std::string& text) {
    const auto encoded = QString::fromUtf8(text.data(), static_cast<qsizetype>(text.size()));
    if (encoded.toUtf8().toStdString() != text)
        return std::nullopt;
    return encoded;
}

std::optional<QString> pathText(const std::filesystem::path& path) {
#ifdef _WIN32
    const auto encoded = QString::fromStdWString(path.native());
    if (encoded.toStdWString() != path.native() || !scalarString(encoded))
        return std::nullopt;
    return encoded;
#else
    return utf8Text(path.native());
#endif
}

std::optional<std::filesystem::path> nativePath(const QJsonValue& value) {
    if (!value.isString())
        return std::nullopt;
    const auto text = value.toString();
    if (!scalarString(text))
        return std::nullopt;
#ifdef _WIN32
    return std::filesystem::path{text.toStdWString()};
#else
    return std::filesystem::path{text.toUtf8().toStdString()};
#endif
}

bool exactKeys(const QJsonObject& object, const std::initializer_list<QString> required) {
    if (object.size() != static_cast<qsizetype>(required.size()))
        return false;
    for (const auto& key : required) {
        if (!object.contains(key))
            return false;
    }
    return true;
}

QString decimal(const std::uint64_t value) { return QString::number(static_cast<qulonglong>(value)); }

std::optional<std::uint64_t> unsignedDecimal(const QJsonValue& value) {
    if (!value.isString())
        return std::nullopt;
    const auto text = value.toString();
    if (text.isEmpty() || text.size() > 20 || (text.size() > 1 && text.front() == QLatin1Char{'0'}))
        return std::nullopt;
    std::uint64_t result = 0;
    for (const auto character : text) {
        const auto unit = character.unicode();
        if (unit < u'0' || unit > u'9')
            return std::nullopt;
        const auto digit = static_cast<std::uint64_t>(unit - u'0');
        if (result > (std::numeric_limits<std::uint64_t>::max() - digit) / 10)
            return std::nullopt;
        result = result * 10 + digit;
    }
    return result;
}

template <typename Enum, std::size_t Size>
QString enumText(const Enum value, const std::array<std::string_view, Size>& names) {
    const auto index = static_cast<std::size_t>(value);
    return index < names.size() ? latin(names[index]) : QString{};
}

template <typename Enum, std::size_t Size>
std::optional<Enum> enumValue(const QJsonValue& value, const std::array<std::string_view, Size>& names) {
    if (!value.isString())
        return std::nullopt;
    const auto text = value.toString();
    for (std::size_t index = 0; index < names.size(); ++index) {
        if (text == latin(names[index]))
            return static_cast<Enum>(index);
    }
    return std::nullopt;
}

// Qt's object representation has already lost duplicate keys. This bounded
// lexical preflight checks decoded key equality and scalar Unicode before the
// real Qt JSON parse; syntax/number validity remains Qt's responsibility.
class JsonPreflight final {
  public:
    explicit JsonPreflight(const QByteArrayView bytes) : bytes_(bytes) {}
    bool valid() {
        if (!value(0))
            return false;
        whitespace();
        return position_ == bytes_.size();
    }

  private:
    QByteArrayView bytes_;
    qsizetype position_{0};

    void whitespace() {
        while (position_ < bytes_.size()) {
            const auto character = bytes_[position_];
            if (character != ' ' && character != '\t' && character != '\r' && character != '\n')
                break;
            ++position_;
        }
    }

    bool consume(const char expected) {
        whitespace();
        if (position_ == bytes_.size() || bytes_[position_] != expected)
            return false;
        ++position_;
        return true;
    }

    std::optional<QString> string() {
        whitespace();
        if (position_ == bytes_.size() || bytes_[position_] != '"')
            return std::nullopt;
        const auto begin = position_++;
        while (position_ < bytes_.size()) {
            const auto character = bytes_[position_++];
            if (character == '\\') {
                if (position_ == bytes_.size())
                    return std::nullopt;
                ++position_;
            } else if (character == '"') {
                QByteArray wrapped{"["};
                wrapped.append(bytes_.data() + begin, position_ - begin);
                wrapped.append(']');
                QJsonParseError error;
                const auto parsed = QJsonDocument::fromJson(wrapped, &error);
                if (error.error != QJsonParseError::NoError || !parsed.isArray() || parsed.array().size() != 1 ||
                    !parsed.array().at(0).isString())
                    return std::nullopt;
                const auto result = parsed.array().at(0).toString();
                return scalarString(result) ? std::optional<QString>{result} : std::nullopt;
            }
        }
        return std::nullopt;
    }

    bool value(const unsigned int depth) {
        whitespace();
        if (position_ == bytes_.size())
            return false;
        const auto character = bytes_[position_];
        if ((character == '{' || character == '[') && depth >= 64)
            return false;
        if (character == '"')
            return string().has_value();
        if (character == '{') {
            ++position_;
            QSet<QString> keys;
            whitespace();
            if (consume('}'))
                return true;
            do {
                const auto key = string();
                if (!key || keys.contains(*key) || !consume(':'))
                    return false;
                keys.insert(*key);
                if (!value(depth + 1))
                    return false;
            } while (consume(','));
            return consume('}');
        }
        if (character == '[') {
            ++position_;
            whitespace();
            if (consume(']'))
                return true;
            do {
                if (!value(depth + 1))
                    return false;
            } while (consume(','));
            return consume(']');
        }
        const auto begin = position_;
        while (position_ < bytes_.size()) {
            const auto next = bytes_[position_];
            if (next == ',' || next == '}' || next == ']' || next == ' ' || next == '\t' || next == '\r' ||
                next == '\n')
                break;
            ++position_;
        }
        return position_ != begin;
    }
};

std::optional<std::vector<std::string>> jobIds(const QJsonValue& value, const qsizetype maximum = 20) {
    if (!value.isArray())
        return std::nullopt;
    const auto ids = value.toArray();
    if (ids.size() > maximum)
        return std::nullopt;
    std::vector<std::string> decoded;
    decoded.reserve(static_cast<std::size_t>(ids.size()));
    for (const auto& id : ids) {
        if (!id.isString())
            return std::nullopt;
        decoded.push_back(id.toString().toUtf8().toStdString());
    }
    return decoded;
}

template <typename Receipt> std::optional<Receipt> receiptIdentity(const QJsonObject& object) {
    if (!object.value(QStringLiteral("requestId")).isString() ||
        !object.value(QStringLiteral("fingerprint")).isString())
        return std::nullopt;
    auto ids = jobIds(object.value(QStringLiteral("jobIds")));
    if (!ids || ids->empty())
        return std::nullopt;
    Receipt decoded{
        .request_id = object.value(QStringLiteral("requestId")).toString().toUtf8().toStdString(),
        .fingerprint = object.value(QStringLiteral("fingerprint")).toString().toUtf8().toStdString(),
    };
    decoded.job_ids = std::move(*ids);
    return decoded;
}

std::optional<DownloadCheckpointReceipt> receipt(const QJsonValue& value, const bool with_removed) {
    if (!value.isObject())
        return std::nullopt;
    auto object = value.toObject();
    std::optional<std::vector<std::string>> removed{std::in_place};
    if (with_removed)
        removed = jobIds(object.take(QStringLiteral("removedJobIds")));
    if (!removed || !exactKeys(object, {QStringLiteral("requestId"), QStringLiteral("fingerprint"),
                                        QStringLiteral("jobIds"), QStringLiteral("retainedRequestBytes")}))
        return std::nullopt;
    const auto retained = unsignedDecimal(object.value(QStringLiteral("retainedRequestBytes")));
    if (!retained || *retained > download_checkpoint_max_bytes || *retained > std::numeric_limits<std::size_t>::max())
        return std::nullopt;
    auto decoded = receiptIdentity<DownloadCheckpointReceipt>(object);
    if (decoded) {
        decoded->retained_request_bytes = static_cast<std::size_t>(*retained);
        decoded->removed_job_ids = std::move(*removed);
    }
    return decoded;
}

std::optional<DownloadArchivedRequest> archivedReceipt(const QJsonValue& value) {
    if (!value.isObject())
        return std::nullopt;
    const auto object = value.toObject();
    if (!exactKeys(object, {QStringLiteral("requestId"), QStringLiteral("fingerprint"), QStringLiteral("jobIds")}))
        return std::nullopt;
    return receiptIdentity<DownloadArchivedRequest>(object);
}

QJsonArray jobIdsArray(const std::vector<std::string>& job_ids) {
    QJsonArray ids;
    for (const auto& id : job_ids)
        ids.append(latin(id));
    return ids;
}

template <typename Receipt> QJsonObject receiptIdentityObject(const Receipt& saved) {
    return {{QStringLiteral("requestId"), latin(saved.request_id)},
            {QStringLiteral("fingerprint"), latin(saved.fingerprint)},
            {QStringLiteral("jobIds"), jobIdsArray(saved.job_ids)}};
}

std::optional<DownloadJobSnapshot> job(const QJsonValue& value) {
    if (!value.isObject())
        return std::nullopt;
    const auto object = value.toObject();
    if (!exactKeys(object, {QStringLiteral("jobId"), QStringLiteral("title"), QStringLiteral("state"),
                            QStringLiteral("completedUnits"), QStringLiteral("totalUnits"),
                            QStringLiteral("completedMp3"), QStringLiteral("error")}) ||
        !object.value(QStringLiteral("jobId")).isString() || !object.value(QStringLiteral("title")).isString())
        return std::nullopt;
    const auto state = enumValue<DownloadJobState>(object.value(QStringLiteral("state")), state_names);
    const auto error = enumValue<DownloadFailure>(object.value(QStringLiteral("error")), error_names);
    const auto completed = unsignedDecimal(object.value(QStringLiteral("completedUnits")));
    const auto path = nativePath(object.value(QStringLiteral("completedMp3")));
    if (!state || !error || !completed || !path)
        return std::nullopt;
    std::optional<std::uint64_t> total;
    const auto total_value = object.value(QStringLiteral("totalUnits"));
    if (!total_value.isNull()) {
        total = unsignedDecimal(total_value);
        if (!total)
            return std::nullopt;
    }
    return DownloadJobSnapshot{
        .job_id = object.value(QStringLiteral("jobId")).toString().toUtf8().toStdString(),
        .title = object.value(QStringLiteral("title")).toString().toUtf8().toStdString(),
        .state = *state,
        .completed_units = *completed,
        .total_units = total,
        .completed_mp3 = *path,
        .error = *error,
    };
}

std::optional<DownloadResumeEntry> resumeEntry(const QJsonValue& value) {
    if (!value.isObject())
        return std::nullopt;
    const auto object = value.toObject();
    const auto id = object.value(QStringLiteral("jobId"));
    if (!id.isString())
        return std::nullopt;
    DownloadResumeEntry result{.job_id = id.toString().toUtf8().toStdString()};
    if (object.contains(QStringLiteral("youtube"))) {
        const auto youtube = object.value(QStringLiteral("youtube"));
        if (!exactKeys(object, {QStringLiteral("jobId"), QStringLiteral("youtube")}) || !youtube.isObject() ||
            youtube.toObject().contains(QStringLiteral("videoUrl")))
            return std::nullopt;
        const QJsonObject envelope{{QStringLiteral("schemaVersion"), 1},
                                   {QStringLiteral("type"), QStringLiteral("youtube.audio.request")},
                                   {QStringLiteral("requestId"), latin(resume_youtube_request_id)},
                                   {QStringLiteral("items"), QJsonArray{youtube}}};
        auto decoded = decodeYoutubeAudioRequest(QJsonDocument{envelope}.toJson(QJsonDocument::Compact));
        if (decoded.error != DownloadSubmissionError::None || decoded.request.items.size() != 1)
            return std::nullopt;
        auto& item = decoded.request.items.front();
        result.item = {.url = canonicalYoutubeWatchUrl(item.video_id).toUtf8().toStdString(),
                       .title = item.title,
                       .youtube = std::move(item)};
        return result;
    }
    const auto url = object.value(QStringLiteral("url"));
    const auto title = object.value(QStringLiteral("title"));
    const auto kind = enumValue<DownloadMediaKind>(object.value(QStringLiteral("kind")), media_kind_names);
    if (!exactKeys(object,
                   {QStringLiteral("jobId"), QStringLiteral("title"), QStringLiteral("kind"), QStringLiteral("url")}) ||
        !url.isString() || !title.isString() || !kind || !isAllowedDirectMediaUrl(url.toString()))
        return std::nullopt;
    result.item = {
        .url = url.toString().toUtf8().toStdString(), .title = title.toString().toUtf8().toStdString(), .kind = *kind};
    return result;
}

std::optional<QJsonObject> resumeObject(const DownloadResumeEntry& entry) {
    const auto& item = entry.item;
    QJsonObject object{{QStringLiteral("jobId"), latin(entry.job_id)}};
    if (item.youtube) {
        const auto typed =
            encodeYoutubeAudioRequest({.request_id = std::string{resume_youtube_request_id}, .items = {*item.youtube}});
        if (typed.isEmpty())
            return std::nullopt;
        const auto youtube = QJsonDocument::fromJson(typed).object().value(QStringLiteral("items")).toArray().at(0);
        object.insert(QStringLiteral("youtube"), youtube);
    } else {
        const auto url = utf8Text(item.url);
        const auto title = utf8Text(item.title);
        if (!url || !title || !isAllowedDirectMediaUrl(*url))
            return std::nullopt;
        object.insert(QStringLiteral("title"), *title);
        object.insert(QStringLiteral("kind"), enumText(item.kind, media_kind_names));
        object.insert(QStringLiteral("url"), *url);
    }
    return object;
}

void appendUnsigned(QCryptographicHash& hash, const std::uint64_t value) {
    std::array<char, 8> bytes{};
    for (std::size_t index = 0; index < bytes.size(); ++index)
        bytes[index] = static_cast<char>((value >> (56 - index * 8)) & 0xff);
    hash.addData(QByteArrayView{bytes.data(), static_cast<qsizetype>(bytes.size())});
}

void appendText(QCryptographicHash& hash, const std::string& text) {
    appendUnsigned(hash, static_cast<std::uint64_t>(text.size()));
    hash.addData(QByteArrayView{text.data(), static_cast<qsizetype>(text.size())});
}

} // namespace

QByteArray DownloadCheckpointJson::encode(const DownloadCheckpoint& checkpoint) {
    if (!validDownloadCheckpoint(checkpoint))
        return {};
    const bool has_released = !checkpoint.released_job_ids.empty();
    const bool has_removed = std::ranges::any_of(
        checkpoint.receipts, [](const DownloadCheckpointReceipt& saved) { return !saved.removed_job_ids.empty(); });
    const auto version = has_released                            ? schema_version
                         : has_removed                           ? removal_schema_version
                         : !checkpoint.resumable_jobs.empty()    ? resume_schema_version
                         : !checkpoint.archived_receipts.empty() ? archive_schema_version
                                                                 : 1;
    QJsonArray receipts;
    for (const auto& saved : checkpoint.receipts) {
        auto object = receiptIdentityObject(saved);
        object.insert(QStringLiteral("retainedRequestBytes"),
                      decimal(static_cast<std::uint64_t>(saved.retained_request_bytes)));
        if (version >= removal_schema_version)
            object.insert(QStringLiteral("removedJobIds"), jobIdsArray(saved.removed_job_ids));
        receipts.append(object);
    }
    QJsonArray jobs;
    for (const auto& saved : checkpoint.jobs) {
        const auto title = utf8Text(saved.title);
        const auto path = pathText(saved.completed_mp3);
        if (!title || !path)
            return {};
        jobs.append(QJsonObject{
            {QStringLiteral("jobId"), latin(saved.job_id)},
            {QStringLiteral("title"), *title},
            {QStringLiteral("state"), enumText(saved.state, state_names)},
            {QStringLiteral("completedUnits"), decimal(saved.completed_units)},
            {QStringLiteral("totalUnits"),
             saved.total_units ? QJsonValue{decimal(*saved.total_units)} : QJsonValue::Null},
            {QStringLiteral("completedMp3"), *path},
            {QStringLiteral("error"), enumText(saved.error, error_names)},
        });
    }
    QJsonObject object{
        {QStringLiteral("schemaVersion"), version},
        {QStringLiteral("owner"), latin(owner)},
        {QStringLiteral("receipts"), receipts},
        {QStringLiteral("jobs"), jobs},
    };
    if (version >= archive_schema_version) {
        QJsonArray archive;
        for (const auto& saved : checkpoint.archived_receipts)
            archive.append(receiptIdentityObject(saved));
        object.insert(QStringLiteral("archivedReceipts"), archive);
    }
    if (version >= resume_schema_version) {
        QJsonArray resumed;
        for (const auto& entry : checkpoint.resumable_jobs) {
            const auto source = resumeObject(entry);
            if (!source)
                return {};
            resumed.append(*source);
        }
        object.insert(QStringLiteral("resumableJobs"), resumed);
    }
    if (has_released)
        object.insert(QStringLiteral("releasedJobIds"), jobIdsArray(checkpoint.released_job_ids));
    const auto encoded = QJsonDocument{object}.toJson(QJsonDocument::Compact);
    return encoded.size() <= max_document_bytes ? encoded : QByteArray{};
}

bool strictDownloadJsonPreflight(const QByteArrayView bytes) {
    return !bytes.isEmpty() && bytes.size() <= DownloadCheckpointJson::max_document_bytes &&
           QString::fromUtf8(bytes.data(), bytes.size()).toUtf8() == QByteArray{bytes.data(), bytes.size()} &&
           JsonPreflight{bytes}.valid();
}

DownloadCheckpointJsonResult DownloadCheckpointJson::decode(const QByteArrayView bytes) {
    if (bytes.isEmpty() || bytes.size() > max_document_bytes)
        return {};
    const QByteArray document_bytes{bytes.data(), bytes.size()};
    if (!strictDownloadJsonPreflight(bytes))
        return {};
    QJsonParseError parse_error;
    const auto document = QJsonDocument::fromJson(document_bytes, &parse_error);
    if (parse_error.error != QJsonParseError::NoError || !document.isObject())
        return {};
    auto object = document.object();
    const auto version_value = object.value(QStringLiteral("schemaVersion"));
    if (!version_value.isDouble())
        return {};
    const auto version = version_value.toDouble();
    if (!std::isfinite(version) || version <= 0 || std::trunc(version) != version)
        return {};
    if (version > schema_version)
        return {.status = DownloadCheckpointJsonStatus::FutureVersion};
    QJsonArray archive;
    QJsonArray resume;
    std::optional<std::vector<std::string>> released{std::in_place};
    if (version == schema_version) {
        // This version exists only for released jobs; without any, it is malformed.
        released = jobIds(object.take(QStringLiteral("releasedJobIds")),
                          static_cast<qsizetype>(download_checkpoint_max_released_job_ids));
        if (!released || released->empty())
            return {};
    }
    if (version == 1) {
        if (!exactKeys(object, {QStringLiteral("schemaVersion"), QStringLiteral("owner"), QStringLiteral("receipts"),
                                QStringLiteral("jobs")}))
            return {};
    } else if (version == archive_schema_version) {
        const auto archive_value = object.value(QStringLiteral("archivedReceipts"));
        if (!exactKeys(object, {QStringLiteral("schemaVersion"), QStringLiteral("owner"), QStringLiteral("receipts"),
                                QStringLiteral("jobs"), QStringLiteral("archivedReceipts")}) ||
            !archive_value.isArray())
            return {};
        archive = archive_value.toArray();
    } else if (version >= resume_schema_version) {
        const auto archive_value = object.value(QStringLiteral("archivedReceipts"));
        const auto resume_value = object.value(QStringLiteral("resumableJobs"));
        if (!exactKeys(object,
                       {QStringLiteral("schemaVersion"), QStringLiteral("owner"), QStringLiteral("receipts"),
                        QStringLiteral("jobs"), QStringLiteral("archivedReceipts"), QStringLiteral("resumableJobs")}) ||
            !archive_value.isArray() || !resume_value.isArray())
            return {};
        archive = archive_value.toArray();
        resume = resume_value.toArray();
        if (version == resume_schema_version && resume.isEmpty())
            return {};
    } else
        return {};
    if (object.value(QStringLiteral("owner")) != QJsonValue{latin(owner)} ||
        !object.value(QStringLiteral("receipts")).isArray() || !object.value(QStringLiteral("jobs")).isArray())
        return {};
    const auto receipts = object.value(QStringLiteral("receipts")).toArray();
    const auto jobs = object.value(QStringLiteral("jobs")).toArray();
    if (receipts.size() > static_cast<qsizetype>(download_checkpoint_max_receipts) ||
        jobs.size() > static_cast<qsizetype>(download_checkpoint_max_jobs) ||
        archive.size() > static_cast<qsizetype>(download_checkpoint_max_archived_receipts) ||
        resume.size() > jobs.size())
        return {};
    DownloadCheckpoint checkpoint;
    checkpoint.receipts.reserve(static_cast<std::size_t>(receipts.size()));
    checkpoint.jobs.reserve(static_cast<std::size_t>(jobs.size()));
    checkpoint.archived_receipts.reserve(static_cast<std::size_t>(archive.size()));
    checkpoint.resumable_jobs.reserve(static_cast<std::size_t>(resume.size()));
    for (const auto& saved : receipts) {
        auto decoded = receipt(saved, version >= removal_schema_version);
        if (!decoded)
            return {};
        checkpoint.receipts.push_back(std::move(*decoded));
    }
    // This version exists only for removed items; without any, it is malformed.
    if (version == removal_schema_version &&
        std::ranges::all_of(checkpoint.receipts,
                            [](const DownloadCheckpointReceipt& saved) { return saved.removed_job_ids.empty(); }))
        return {};
    for (const auto& saved : jobs) {
        auto decoded = job(saved);
        if (!decoded)
            return {};
        checkpoint.jobs.push_back(std::move(*decoded));
    }
    for (const auto& saved : archive) {
        auto decoded = archivedReceipt(saved);
        if (!decoded)
            return {};
        checkpoint.archived_receipts.push_back(std::move(*decoded));
    }
    for (const auto& saved : resume) {
        auto decoded = resumeEntry(saved);
        if (!decoded)
            return {};
        checkpoint.resumable_jobs.push_back(std::move(*decoded));
    }
    checkpoint.released_job_ids = std::move(*released);
    if (!validDownloadCheckpoint(checkpoint))
        return {};
    return {.status = DownloadCheckpointJsonStatus::Valid, .checkpoint = std::move(checkpoint)};
}

std::string QtDownloadRequestIdentity::fingerprint(const DownloadRequest& request) {
    if (request.items.empty() || request.items.size() > 20)
        return {};
    for (const auto& item : request.items) {
        if ((item.kind != DownloadMediaKind::Audio && item.kind != DownloadMediaKind::Video) || item.url.empty() ||
            item.url.size() > 8192 || item.title.empty() || item.title.size() > 800 ||
            item.url.find('\0') != std::string::npos || item.title.find('\0') != std::string::npos ||
            !utf8Text(item.url) || !utf8Text(item.title))
            return {};
    }
    const bool youtube_request = std::any_of(request.items.begin(), request.items.end(),
                                             [](const DownloadItem& item) { return item.youtube.has_value(); });
    if (youtube_request) {
        for (const auto& item : request.items) {
            if (!item.youtube || item.kind != DownloadMediaKind::Audio)
                return {};
            const auto& youtube = *item.youtube;
            if (youtube.video_id.size() != 11 || youtube.title.size() > 512 || youtube.artist.size() > 512 ||
                youtube.lyrics_page.size() > 2048 || youtube.title != item.title || !utf8Text(youtube.video_id) ||
                !utf8Text(youtube.title) || !utf8Text(youtube.artist) || !utf8Text(youtube.lyrics_page) ||
                canonicalYoutubeWatchUrl(youtube.video_id).toUtf8().toStdString() != item.url)
                return {};
        }
        // Identity excludes the caller UUID. A fixed valid envelope lets the
        // strict codec validate typed metadata, duplicates and its wire budget
        // without making that unrelated transport field part of the identity.
        YoutubeAudioRequest typed{.request_id = "00000000-0000-4000-8000-000000000000"};
        typed.items.reserve(request.items.size());
        for (const auto& item : request.items)
            typed.items.push_back(*item.youtube);
        if (encodeYoutubeAudioRequest(typed).isEmpty())
            return {};
    }
    const bool named_request =
        youtube_request && std::any_of(request.items.begin(), request.items.end(),
                                       [](const auto& item) { return !item.youtube->file_name.empty(); });
    QCryptographicHash hash{QCryptographicHash::Sha256};
    constexpr char prefix[] = "RCMusic.DownloadRequest.v1";
    constexpr char youtube_prefix[] = "RCMusic.DownloadRequest.youtube.v1";
    constexpr char named_prefix[] = "RCMusic.DownloadRequest.youtube.filename.v1";
    // Keep the existing fingerprint bytes for receipts without an override.
    const auto domain = named_request     ? QByteArrayView{named_prefix, sizeof(named_prefix)}
                        : youtube_request ? QByteArrayView{youtube_prefix, sizeof(youtube_prefix)}
                                          : QByteArrayView{prefix, sizeof(prefix)};
    hash.addData(domain);
    appendUnsigned(hash, static_cast<std::uint64_t>(request.items.size()));
    for (const auto& item : request.items) {
        const char kind = item.kind == DownloadMediaKind::Audio ? 0 : 1;
        hash.addData(QByteArrayView{&kind, 1});
        appendText(hash, item.url);
        appendText(hash, item.title);
        if (youtube_request) {
            const auto& youtube = *item.youtube;
            appendText(hash, youtube.video_id);
            appendText(hash, youtube.title);
            appendText(hash, youtube.artist);
            appendText(hash, youtube.lyrics_page);
            const char fetch_lyrics = youtube.fetch_lyrics ? 1 : 0;
            hash.addData(QByteArrayView{&fetch_lyrics, 1});
            if (named_request)
                appendText(hash, youtube.file_name);
        }
    }
    return hash.result().toHex().toStdString();
}

} // namespace music_player::m0
