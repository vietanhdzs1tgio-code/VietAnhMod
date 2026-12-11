#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>
#include <string>
#include <thread>
#include <chrono>
#include <atomic>
#include <mutex>
#include <random>

#if defined(__APPLE__)
#include <mach/mach.h>
#include <mach/vm_map.h>
#include <mach-o/dyld.h>
#include <sys/sysctl.h>
#include <unistd.h>
#endif

namespace unc_ff_dylib {

enum FeatureId : uint32_t {
    FEAT_AIMBOT = 0,
    FEAT_AIMLOCK = 1,
    FEAT_RECOIL = 2,
    FEAT_SPEED = 3,
    FEAT_GHOST = 4,
    FEAT_WHITE_BODY = 5,
    FEAT_DARK_SKY = 6,
    FEAT_ANTIBAN = 7,
    FEAT_COUNT = 8
};

struct FeaturePatch {
    FeatureId id;
    const char* name;
    uint64_t rva;
    std::vector<uint8_t> on_bytes;
    std::vector<uint8_t> off_bytes;
    bool applied_state;
    bool has_backup;
};

struct RuntimeState {
    std::atomic<bool> running{false};
    std::atomic<bool> toggles[FEAT_COUNT];
    std::atomic<int> tick_min_ms{18};
    std::atomic<int> tick_max_ms{42};
    std::atomic<float> aim_fov{45.0f};
    std::atomic<float> aim_smooth{0.25f};

    RuntimeState() {
        for (size_t i = 0; i < FEAT_COUNT; ++i) {
            toggles[i].store(i == FEAT_ANTIBAN);
        }
    }
};

struct GameBridge {
    bool (*get_aim_delta)(float fov, float smooth, float* out_dx, float* out_dy) = nullptr;
    void (*apply_aim_delta)(float dx, float dy) = nullptr;
    void (*set_recoil_factor)(float factor) = nullptr;
    void (*set_move_speed)(float mult) = nullptr;
    void (*set_ghost_state)(bool enabled) = nullptr;
    void (*set_white_body)(bool enabled) = nullptr;
    void (*set_dark_sky)(bool enabled) = nullptr;
};

static RuntimeState g_state;
static GameBridge g_bridge;
static std::mutex g_mtx;
static std::thread g_worker;

static std::vector<FeaturePatch> g_patches = {
    {FEAT_AIMBOT,     "aimbot",     0x0, {}, {}, false, false},
    {FEAT_AIMLOCK,    "aimlock",    0x0, {}, {}, false, false},
    {FEAT_RECOIL,     "recoil",     0x0, {}, {}, false, false},
    {FEAT_SPEED,      "speed",      0x0, {}, {}, false, false},
    {FEAT_GHOST,      "ghost",      0x0, {}, {}, false, false},
    {FEAT_WHITE_BODY, "white_body", 0x0, {}, {}, false, false},
    {FEAT_DARK_SKY,   "dark_sky",   0x0, {}, {}, false, false},
    {FEAT_ANTIBAN,    "antiban",    0x0, {}, {}, false, false}
};

static int rand_range(int lo, int hi) {
    if (lo > hi) {
        int tmp = lo;
        lo = hi;
        hi = tmp;
    }
    static thread_local std::mt19937 rng{std::random_device{}()};
    std::uniform_int_distribution<int> dist(lo, hi);
    return dist(rng);
}

static float rand_float(float lo, float hi) {
    if (lo > hi) {
        float tmp = lo;
        lo = hi;
        hi = tmp;
    }
    static thread_local std::mt19937 rng{std::random_device{}()};
    std::uniform_real_distribution<float> dist(lo, hi);
    return dist(rng);
}

#if defined(__APPLE__)
static uintptr_t find_main_base() {
    const struct mach_header* hdr = _dyld_get_image_header(0);
    if (!hdr) return 0;
    intptr_t slide = _dyld_get_image_vmaddr_slide(0);
    return static_cast<uintptr_t>(reinterpret_cast<uintptr_t>(hdr) + slide);
}

static bool write_vm_bytes(uintptr_t addr, const uint8_t* data, size_t size) {
    if (addr == 0 || !data || size == 0) return false;
    mach_port_t task = mach_task_self();
    vm_address_t page = static_cast<vm_address_t>(addr & ~static_cast<uintptr_t>(0x3FFF));
    vm_size_t len = static_cast<vm_size_t>(((addr + size + 0x3FFF) & ~static_cast<uintptr_t>(0x3FFF)) - page);

    if (vm_protect(task, page, len, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY) != KERN_SUCCESS) {
        return false;
    }

    kern_return_t kr = vm_write(task, static_cast<vm_address_t>(addr), reinterpret_cast<vm_offset_t>(const_cast<uint8_t*>(data)), static_cast<mach_msg_type_number_t>(size));
    vm_protect(task, page, len, FALSE, VM_PROT_READ | VM_PROT_EXECUTE);
    return kr == KERN_SUCCESS;
}

static bool read_vm_bytes(uintptr_t addr, uint8_t* out, size_t size) {
    if (addr == 0 || !out || size == 0) return false;
    mach_port_t task = mach_task_self();
    vm_size_t out_size = 0;
    kern_return_t kr = vm_read_overwrite(task, static_cast<vm_address_t>(addr), static_cast<vm_size_t>(size), reinterpret_cast<vm_address_t>(out), &out_size);
    return kr == KERN_SUCCESS && out_size == size;
}

static bool is_debugger_attached() {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc info {};
    size_t len = sizeof(info);
    if (sysctl(mib, 4, &info, &len, nullptr, 0) != 0) return false;
    return (info.kp_proc.p_flag & P_TRACED) != 0;
}

static void clean_env_markers() {
    const char* vars[] = {
        "DYLD_INSERT_LIBRARIES",
        "DYLD_FORCE_FLAT_NAMESPACE",
        "_MSS",
        "FRIDA"
    };
    for (const char* v : vars) {
        unsetenv(v);
    }
}
#endif

static void apply_antiban_measures() {
    if (!g_state.toggles[FEAT_ANTIBAN].load()) return;
#if defined(__APPLE__)
    clean_env_markers();
    if (is_debugger_attached()) {
        g_state.toggles[FEAT_AIMBOT].store(false);
        g_state.toggles[FEAT_AIMLOCK].store(false);
        g_state.toggles[FEAT_SPEED].store(false);
        g_state.toggles[FEAT_GHOST].store(false);
        g_state.tick_min_ms.store(35);
        g_state.tick_max_ms.store(80);
    }
#endif
}

static void sync_patch_locked(FeaturePatch& p, bool enable) {
    if (p.rva == 0 || p.on_bytes.empty()) return;
#if defined(__APPLE__)
    uintptr_t base = find_main_base();
    if (base == 0) return;
    uintptr_t target = base + static_cast<uintptr_t>(p.rva);

    if (enable) {
        if (!p.has_backup) {
            p.off_bytes.resize(p.on_bytes.size());
            if (read_vm_bytes(target, p.off_bytes.data(), p.off_bytes.size())) {
                p.has_backup = true;
            }
        }
        if (write_vm_bytes(target, p.on_bytes.data(), p.on_bytes.size())) {
            p.applied_state = true;
        }
    } else {
        if (p.has_backup && p.off_bytes.size() == p.on_bytes.size()) {
            if (write_vm_bytes(target, p.off_bytes.data(), p.off_bytes.size())) {
                p.applied_state = false;
            }
        }
    }
#else
    (void)enable;
#endif
}

static void execute_feature_step() {
    GameBridge br;
    bool on[FEAT_COUNT];
    float fov = g_state.aim_fov.load();
    float smooth = g_state.aim_smooth.load();
    bool guard = g_state.toggles[FEAT_ANTIBAN].load();

    {
        std::lock_guard<std::mutex> lk(g_mtx);
        br = g_bridge;
        for (size_t i = 0; i < FEAT_COUNT; ++i) {
            on[i] = g_state.toggles[i].load();
            if (g_patches[i].rva != 0 && g_patches[i].applied_state != on[i]) {
                sync_patch_locked(g_patches[i], on[i]);
            }
        }
    }

    if (br.set_recoil_factor) {
        float rec = on[FEAT_RECOIL] ? (guard ? rand_float(0.65f, 0.80f) : 0.65f) : 1.0f;
        br.set_recoil_factor(rec);
    }

    if (br.set_move_speed) {
        float spd = on[FEAT_SPEED] ? (guard ? rand_float(1.05f, 1.12f) : 1.10f) : 1.0f;
        br.set_move_speed(spd);
    }

    if (br.set_ghost_state) {
        br.set_ghost_state(on[FEAT_GHOST]);
    }

    if (br.set_white_body) {
        br.set_white_body(on[FEAT_WHITE_BODY]);
    }

    if (br.set_dark_sky) {
        br.set_dark_sky(on[FEAT_DARK_SKY]);
    }

    if ((on[FEAT_AIMBOT] || on[FEAT_AIMLOCK]) && br.get_aim_delta && br.apply_aim_delta) {
        float dx = 0.0f;
        float dy = 0.0f;
        float eff_smooth = on[FEAT_AIMLOCK] ? std::min(smooth * 1.4f, 0.85f) : smooth;
        if (br.get_aim_delta(fov, eff_smooth, &dx, &dy)) {
            if (guard) {
                dx += rand_float(-0.06f, 0.06f);
                dy += rand_float(-0.06f, 0.06f);
            }
            br.apply_aim_delta(dx, dy);
        }
    }
}

static void pace_sleep() {
    int lo = g_state.tick_min_ms.load();
    int hi = g_state.tick_max_ms.load();
    int delay = rand_range(lo, hi);
    if (g_state.toggles[FEAT_ANTIBAN].load() && rand_range(1, 100) <= 6) {
        delay += rand_range(15, 45);
    }
    std::this_thread::sleep_for(std::chrono::milliseconds(delay));
}

static void worker_main() {
    uint64_t step_num = 0;
    while (g_state.running.load()) {
        ++step_num;
        if (step_num % 50 == 1) {
            apply_antiban_measures();
        }
        execute_feature_step();
        pace_sleep();
    }
}

extern "C" void unc_ff_set_toggle(uint32_t feature_id, int enabled) {
    if (feature_id >= FEAT_COUNT) return;
    bool state_val = (enabled != 0);
    g_state.toggles[feature_id].store(state_val);
    if (feature_id == FEAT_ANTIBAN && state_val) {
        apply_antiban_measures();
    }
}

extern "C" int unc_ff_get_toggle(uint32_t feature_id) {
    if (feature_id >= FEAT_COUNT) return 0;
    return g_state.toggles[feature_id].load() ? 1 : 0;
}

extern "C" void unc_ff_set_aim_params(float fov, float smooth) {
    if (fov >= 1.0f && fov <= 180.0f) {
        g_state.aim_fov.store(fov);
    }
    if (smooth >= 0.01f && smooth <= 1.0f) {
        g_state.aim_smooth.store(smooth);
    }
}

extern "C" void unc_ff_set_patch_rva(uint32_t feature_id, uint64_t rva, const uint8_t* bytes, size_t len) {
    if (feature_id >= FEAT_COUNT || !bytes || len == 0 || len > 64) return;
    std::lock_guard<std::mutex> lk(g_mtx);
    FeaturePatch& p = g_patches[feature_id];
    p.rva = rva;
    p.on_bytes.assign(bytes, bytes + len);
    p.off_bytes.clear();
    p.has_backup = false;
    p.applied_state = false;
}

extern "C" void unc_ff_bind_bridge(const GameBridge* bridge) {
    std::lock_guard<std::mutex> lk(g_mtx);
    g_bridge = bridge ? *bridge : GameBridge{};
}

#if defined(__APPLE__)
__attribute__((constructor))
static void dylib_on_load() {
    std::lock_guard<std::mutex> lk(g_mtx);
    if (!g_worker.joinable()) {
        g_state.running.store(true);
        g_worker = std::thread(worker_main);
    }
}

__attribute__((destructor))
static void dylib_on_unload() {
    g_state.running.store(false);
    std::lock_guard<std::mutex> lk(g_mtx);
    for (auto& p : g_patches) {
        if (p.applied_state) {
            sync_patch_locked(p, false);
        }
    }
    if (g_worker.joinable()) {
        g_worker.join();
    }
}
#endif

} // namespace unc_ff_dylib
