#ifndef DELTA_CRASH_GUARD_H
#define DELTA_CRASH_GUARD_H

namespace CrashGuard {

    void OnLoad();
    void OnScriptStart();
    void OnScriptEnd();
    void Heartbeat();

    bool IsSafeMode();
    void SetSafeMode(bool enabled);

    extern double g_initDelay;
}

#endif
