#import <Foundation/Foundation.h>
#import <dlfcn.h>
#include "LuaEngine.h"
#include "RbxOffsets.h"
#include "DeltaCrashGuard.h"

namespace Luau {
    API g_api;
    bool g_ready = false;

    static lua_State* g_mainState = nullptr;

    void SetMainState(lua_State* L) { g_mainState = L; }
    lua_State* GetMainState() { return g_mainState; }

    bool Initialize() {
        if (g_ready) return true;

        g_api.newthread = (lua_newthread_t)dlsym(RTLD_DEFAULT, "lua_newthread");
        if (!g_api.newthread) {
            g_api.newthread = (lua_newthread_t)scan_pattern(
                Patterns::LUA_NEWTHREAD, Patterns::LUA_NEWTHREAD_MASK,
                sizeof(Patterns::LUA_NEWTHREAD), "Roblox");
        }

        g_api.load = (luau_load_t)dlsym(RTLD_DEFAULT, "luau_load");
        if (!g_api.load) {
            g_api.load = (luau_load_t)scan_pattern(
                Patterns::LUAU_LOAD, Patterns::LUAU_LOAD_MASK,
                sizeof(Patterns::LUAU_LOAD), "Roblox");
        }

        g_api.pcall = (lua_pcall_t)dlsym(RTLD_DEFAULT, "lua_pcall");
        g_api.settop = (lua_settop_t)dlsym(RTLD_DEFAULT, "lua_settop");
        g_api.tolstring = (lua_tolstring_t)dlsym(RTLD_DEFAULT, "lua_tolstring");
        g_api.close = (lua_close_t)dlsym(RTLD_DEFAULT, "lua_close");

        bool ok = (g_api.newthread && g_api.load && g_api.pcall && g_api.settop);
        g_ready = ok;

        NSLog(@"[delta] Luau init: %s (newthread=%p load=%p pcall=%p settop=%p)",
              ok ? "OK" : "FAILED",
              (void*)g_api.newthread, (void*)g_api.load,
              (void*)g_api.pcall, (void*)g_api.settop);
        return ok;
    }

    bool Execute(const std::string& script, std::string* errorOut) {
        if (!g_ready || !g_mainState) {
            if (errorOut) *errorOut = "Luau not initialized or state not captured";
            return false;
        }
        if (CrashGuard::IsSafeMode()) {
            if (errorOut) *errorOut = "Safe mode active — disable in panel";
            return false;
        }

        CrashGuard::OnScriptStart();

        lua_State* L = g_api.newthread(g_mainState);
        if (!L) {
            CrashGuard::OnScriptEnd();
            if (errorOut) *errorOut = "lua_newthread failed";
            return false;
        }

        int status = g_api.load(L, "=delta", script.c_str(), script.size(), 0);
        if (status != 0) {
            size_t len = 0;
            const char* err = g_api.tolstring(L, -1, &len);
            if (errorOut && err) *errorOut = std::string(err, len);
            g_api.settop(L, 0);
            CrashGuard::OnScriptEnd();
            return false;
        }

        status = g_api.pcall(L, 0, 0, 0);
        if (status != 0) {
            size_t len = 0;
            const char* err = g_api.tolstring(L, -1, &len);
            if (errorOut && err) *errorOut = std::string(err, len);
        }

        g_api.settop(L, 0);
        CrashGuard::OnScriptEnd();
        return status == 0;
    }
}

namespace CrashGuard {
    double g_initDelay = 3.0;

    static NSString* kCrashFlag   = @"delta_scripts_active";
    static NSString* kSafeModeKey = @"delta_safe_mode";
    static int g_activeScripts = 0;
    static bool g_safeMode = false;

    void OnLoad() {
        NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
        bool crashedLastLaunch = [d boolForKey:kCrashFlag];
        if (crashedLastLaunch) {
            g_safeMode = true;
            [d setBool:true forKey:kSafeModeKey];
        } else {
            g_safeMode = [d boolForKey:kSafeModeKey];
        }
        [d setBool:false forKey:kCrashFlag];
        [d synchronize];
    }

    void OnScriptStart() {
        g_activeScripts++;
        NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
        [d setBool:true forKey:kCrashFlag];
        [d synchronize];
    }

    void OnScriptEnd() {
        if (g_activeScripts > 0) g_activeScripts--;
        if (g_activeScripts == 0) {
            NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
            [d setBool:false forKey:kCrashFlag];
            [d synchronize];
        }
    }

    void Heartbeat() {
        if (g_activeScripts > 0) {
            NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
            [d setBool:true forKey:kCrashFlag];
        }
    }

    bool IsSafeMode() { return g_safeMode; }

    void SetSafeMode(bool enabled) {
        g_safeMode = enabled;
        NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
        [d setBool:enabled forKey:kSafeModeKey];
        [d setBool:false forKey:kCrashFlag];
        [d synchronize];
    }
}
