#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>

#include "LuaEngine.h"
#include "RbxOffsets.h"
#include "DeltaCrashGuard.h"
#include "DeltaUI.h"

// Forward declare — implementation at bottom
@interface DeltaHook : NSObject
+ (void)installLuauHook;
@end

__attribute__((constructor))
static void delta_init(void) {
    CrashGuard::OnLoad();

    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW,
                      (int64_t)(CrashGuard::g_initDelay * NSEC_PER_SEC)),
        dispatch_get_main_queue(),
        ^{
            bool luaOk = Luau::Initialize();

            if (luaOk) {
                [DeltaHook installLuauHook];
            }

            [DeltaUI showFloatingButton];

            [NSTimer scheduledTimerWithTimeInterval:2.0
                                            repeats:YES
                                              block:^(NSTimer *t) {
                CrashGuard::Heartbeat();
            }];

            NSLog(@"[delta] init complete (lua=%s)",
                  luaOk ? "OK" : "FAILED");
        });
}

// ============================================================
// Inline ARM64 hook — long branch (16 bytes)
// ============================================================

static void* g_trampoline = nullptr;
static Luau::luau_load_t g_orig_luau_load = nullptr;
static bool g_captured = false;

static void install_hook(void* target, void* replacement, void** origOut) {
    uint32_t* t = (uint32_t*)target;
    uint32_t saved[4];
    memcpy(saved, t, 16);

    vm_address_t page = 0;
    if (vm_allocate(mach_task_self(), &page, 0x1000, VM_FLAGS_ANYWHERE) != KERN_SUCCESS)
        return;
    vm_protect(mach_task_self(), page, 0x1000, false,
               VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE);

    uint32_t* tramp = (uint32_t*)page;
    memcpy(tramp, saved, 16);

    // ldr x16, #8 ; br x16 ; <target+16 as u64>
    tramp[4] = 0x58000050;
    tramp[5] = 0xD61F0200;
    *(uint64_t*)&tramp[6] = (uintptr_t)target + 16;
    __builtin___clear_cache((char*)page, (char*)page + 32);

    *origOut = (void*)tramp;

    // Patch target
    vm_protect(mach_task_self(),
               (vm_address_t)((uintptr_t)target & ~0xFFF),
               0x2000, false,
               VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE);

    t[0] = 0x58000050;
    t[1] = 0xD61F0200;
    *(uint64_t*)&t[2] = (uintptr_t)replacement;
    __builtin___clear_cache((char*)target, (char*)target + 16);
}

extern "C" int hooked_luau_load(lua_State* L, const char* chunkname,
                                 const char* data, size_t size, int env) {
    if (!g_captured && L) {
        g_captured = true;
        Luau::SetMainState(L);
        NSLog(@"[delta] captured main lua_State: %p", L);
    }
    return g_orig_luau_load(L, chunkname, data, size, env);
}

@implementation DeltaHook

+ (void)installLuauHook {
    uintptr_t addr = scan_pattern(
        Patterns::LUAU_LOAD,
        Patterns::LUAU_LOAD_MASK,
        sizeof(Patterns::LUAU_LOAD),
        "Roblox"
    );

    if (!addr) {
        NSLog(@"[delta] luau_load pattern not found — offsets need update");
        return;
    }

    void* orig = nullptr;
    install_hook((void*)addr, (void*)&hooked_luau_load, &orig);
    if (!orig) {
        NSLog(@"[delta] hook install failed");
        return;
    }
    g_orig_luau_load = (Luau::luau_load_t)orig;
    NSLog(@"[delta] hooked luau_load at %p -> trampoline %p",
          (void*)addr, orig);
}

@end
