#pragma once

namespace music_player::m0::experiment {

// Makes Qt's JavaScript garbage collector run each cycle to completion (QV4_GC_TIMELIMIT=0) unless the
// variable is already set, so a developer can still override it. Call it before the QML engine exists.
void applyJavaScriptGcPolicy();

} // namespace music_player::m0::experiment
