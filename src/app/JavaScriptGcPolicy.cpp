#include "JavaScriptGcPolicy.hpp"

#include <QByteArray>
#include <QtGlobal>

namespace music_player::m0::experiment {

void applyJavaScriptGcPolicy() {
    // Qt 6.11.2's incremental JavaScript GC can destroy the JavaScript wrapper of a QML object that is still
    // attached to a live tree between two GC steps; the object stays alive but its QML-declared properties and
    // functions read undefined (related upstream report: QTBUG-130767). Running each cycle to completion avoids
    // it, at the cost of possibly longer GC pauses.
    // TODO: remove this when Qt is upgraded to a version that fixes it.
    if (!qEnvironmentVariableIsSet("QV4_GC_TIMELIMIT"))
        qputenv("QV4_GC_TIMELIMIT", "0");
}

} // namespace music_player::m0::experiment
