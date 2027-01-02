#ifndef LUA_ENGINE_H
#define LUA_ENGINE_H

#include <cstdint>
#include <string>

typedef struct lua_State lua_State;

namespace Luau {

    typedef lua_State* (*lua_newthread_t)(lua_State* L);
    typedef int (*luau_load_t)(lua_State* L, const char* chunkname,
                                const char* data, size_t size, int env);
    typedef int (*lua_pcall_t)(lua_State* L, int nargs, int nresults, int errfunc);
    typedef void (*lua_settop_t)(lua_State* L, int idx);
    typedef const char* (*lua_tolstring_t)(lua_State* L, int idx, size_t* len);
    typedef void (*lua_close_t)(lua_State* L);

    struct API {
        lua_newthread_t  newthread  = nullptr;
        luau_load_t      load       = nullptr;
        lua_pcall_t      pcall      = nullptr;
        lua_settop_t     settop     = nullptr;
        lua_tolstring_t  tolstring  = nullptr;
        lua_close_t      close      = nullptr;
    };

    extern API g_api;
    extern bool g_ready;

    bool Initialize();
    bool Execute(const std::string& script, std::string* errorOut = nullptr);

    void SetMainState(lua_State* L);
    lua_State* GetMainState();
}

#endif
