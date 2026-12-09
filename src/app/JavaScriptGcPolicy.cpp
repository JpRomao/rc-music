#include "JavaScriptGcPolicy.hpp"

#include <QByteArray>
#include <QtGlobal>

namespace music_player::m0::experiment {

void applyJavaScriptGcPolicy() {
    // Qt 6.11.2's incremental JavaScript GC can destroy the JavaScript wrapper of a QML object that is still
    // attached to a live tree between two GC steps; the object stays alive but its QML-declared properties and
    // functions read undefined (no confirmed Qt bug report was found). Running each cycle to completion avoids
    // it, at the cost of possibly longer GC pauses.
    // Removal trigger: after a Qt upgrade, remove this when tst_aurora_pages runs 20 times without this variable
    // and without the "Cannot find member data" abort.
    if (!qEnvironmentVariableIsSet("QV4_GC_TIMELIMIT"))
        qputenv("QV4_GC_TIMELIMIT", "0");
}

} // namespace music_player::m0::experiment
