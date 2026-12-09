#include "JavaScriptGcPolicy.hpp"

#include <QByteArray>
#include <QTest>

#include <optional>

using music_player::m0::experiment::applyJavaScriptGcPolicy;

namespace {

constexpr const char* kVariable = "QV4_GC_TIMELIMIT";

// Puts the process environment back after each case, so other cases and the harness see it untouched.
class EnvironmentGuard final {
  public:
    EnvironmentGuard() {
        if (qEnvironmentVariableIsSet(kVariable))
            saved_ = qgetenv(kVariable);
    }
    ~EnvironmentGuard() {
        if (saved_)
            qputenv(kVariable, *saved_);
        else
            qunsetenv(kVariable);
    }
    EnvironmentGuard(const EnvironmentGuard&) = delete;
    EnvironmentGuard& operator=(const EnvironmentGuard&) = delete;

  private:
    std::optional<QByteArray> saved_{};
};

} // namespace

class JavaScriptGcPolicyTests final : public QObject {
    Q_OBJECT

  private slots:
    void runsEachGcCycleToCompletionWhenUnset() {
        const EnvironmentGuard guard;
        qunsetenv(kVariable);
        applyJavaScriptGcPolicy();
        QVERIFY(qEnvironmentVariableIsSet(kVariable));
        QCOMPARE(qgetenv(kVariable), QByteArray{"0"});
    }

    void keepsAValueTheDeveloperAlreadySet() {
        const EnvironmentGuard guard;
        qputenv(kVariable, "50");
        applyJavaScriptGcPolicy();
        QCOMPARE(qgetenv(kVariable), QByteArray{"50"});
    }
};

QTEST_GUILESS_MAIN(JavaScriptGcPolicyTests)

#include "JavaScriptGcPolicyTests.moc"
