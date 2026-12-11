#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <thread>
#include <chrono>
#include <atomic>
#include <mutex>
#include <random>

#if defined(__APPLE__)
#include <sys/sysctl.h>
#include <unistd.h>
#endif

namespace unc_bf {

enum class SeaId : uint8_t {
    Sea1 = 1,
    Sea2 = 2,
    Sea3 = 3
};

struct QuestSpec {
    uint32_t id;
    SeaId sea;
    const char* giver_npc;
    const char* mob_target;
    uint16_t min_level;
    uint16_t max_level;
    uint8_t required_count;
    bool is_boss;
    bool is_sea_gate;
};

struct RuntimeConfig {
    std::atomic<bool> running{true};
    std::atomic<bool> auto_farm{true};
    std::atomic<bool> auto_quest{true};
    std::atomic<bool> auto_fruit{true};
    std::atomic<bool> auto_sea{true};
    std::atomic<bool> anti_ban{true};
    std::atomic<int> level{1};
    std::atomic<SeaId> sea{SeaId::Sea1};
    std::atomic<float> farm_radius{45.0f};
    std::atomic<int> tick_min_ms{140};
    std::atomic<int> tick_max_ms{290};
};

static RuntimeConfig g_cfg;
static std::mutex g_io_mtx;
static std::mutex g_worker_mtx;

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

static double rand_jitter(double amp) {
    if (amp <= 0.0) return 0.0;
    static thread_local std::mt19937 rng{std::random_device{}()};
    std::uniform_real_distribution<double> dist(-amp, amp);
    return dist(rng);
}

static const std::vector<QuestSpec>& quest_table() {
    static const std::vector<QuestSpec> table = {
        {101, SeaId::Sea1, "BanditQuestGiver", "Bandit", 1, 9, 5, false, false},
        {102, SeaId::Sea1, "JungleQuestGiver", "Monkey", 10, 14, 6, false, false},
        {103, SeaId::Sea1, "JungleQuestGiver", "Gorilla", 15, 29, 8, false, false},
        {104, SeaId::Sea1, "JungleQuestGiver", "Bobby", 20, 29, 1, true, false},
        {105, SeaId::Sea1, "DesertQuestGiver", "DesertBandit", 30, 59, 8, false, false},
        {106, SeaId::Sea1, "DesertQuestGiver", "DesertOfficer", 60, 74, 8, false, false},
        {107, SeaId::Sea1, "FrozenQuestGiver", "SnowBandit", 90, 104, 8, false, false},
        {108, SeaId::Sea1, "FrozenQuestGiver", "Snowman", 105, 119, 8, false, false},
        {109, SeaId::Sea1, "MarineQuestGiver", "ChiefDeputy", 120, 149, 1, true, false},
        {110, SeaId::Sea1, "PrisonQuestGiver", "Warden", 220, 249, 1, true, false},
        {111, SeaId::Sea1, "ColosseumQuestGiver", "TogaWarrior", 250, 299, 8, false, false},
        {112, SeaId::Sea1, "MagmaQuestGiver", "MagmaNinja", 300, 329, 8, false, false},
        {113, SeaId::Sea1, "UnderwaterQuestGiver", "FishmanRaider", 375, 399, 8, false, false},
        {114, SeaId::Sea1, "UnderwaterQuestGiver", "FishmanCaptain", 400, 449, 8, false, false},
        {115, SeaId::Sea1, "SkyQuestGiver", "GodEnel", 450, 499, 1, true, false},
        {116, SeaId::Sea1, "FountainQuestGiver", "GalleyCaptain", 625, 699, 8, false, false},
        {117, SeaId::Sea1, "FountainQuestGiver", "Cyborg", 675, 700, 8, false, true},

        {201, SeaId::Sea2, "Area1QuestGiver", "Raider", 700, 724, 8, false, false},
        {202, SeaId::Sea2, "Area1QuestGiver", "Mercenary", 725, 774, 8, false, false},
        {203, SeaId::Sea2, "Area1QuestGiver", "Diamond", 750, 774, 1, true, false},
        {204, SeaId::Sea2, "Area2QuestGiver", "SwanPirate", 775, 799, 8, false, false},
        {205, SeaId::Sea2, "Area2QuestGiver", "FactoryStaff", 800, 874, 8, false, false},
        {206, SeaId::Sea2, "Area2QuestGiver", "Jeremy", 850, 874, 1, true, false},
        {207, SeaId::Sea2, "MarineQuest2Giver", "MarineLieutenant", 875, 899, 8, false, false},
        {208, SeaId::Sea2, "MarineQuest2Giver", "Fajita", 925, 949, 1, true, false},
        {209, SeaId::Sea2, "ZombieQuestGiver", "Zombie", 950, 974, 8, false, false},
        {210, SeaId::Sea2, "ZombieQuestGiver", "Vampire", 975, 999, 8, false, false},
        {211, SeaId::Sea2, "SnowMountainQuestGiver", "SnowTrooper", 1000, 1049, 8, false, false},
        {212, SeaId::Sea2, "HotColdQuestGiver", "LabSubordinate", 1100, 1124, 8, false, false},
        {213, SeaId::Sea2, "HotColdQuestGiver", "SmokeAdmiral", 1150, 1199, 1, true, false},
        {214, SeaId::Sea2, "CursedShipQuestGiver", "ShipDeckhand", 1250, 1299, 8, false, false},
        {215, SeaId::Sea2, "CursedShipQuestGiver", "ShipSteward", 1300, 1349, 8, false, false},
        {216, SeaId::Sea2, "IceCastleQuestGiver", "AwakenedIceAdmiral", 1400, 1449, 1, true, false},
        {217, SeaId::Sea2, "ForgottenQuestGiver", "TideKeeper", 1475, 1500, 8, false, true},

        {301, SeaId::Sea3, "PortQuestGiver", "PirateMillionaire", 1500, 1524, 8, false, false},
        {302, SeaId::Sea3, "PortQuestGiver", "Stone", 1550, 1574, 1, true, false},
        {303, SeaId::Sea3, "HydraQuestGiver", "DragonCrewWarrior", 1575, 1599, 8, false, false},
        {304, SeaId::Sea3, "HydraQuestGiver", "HydraLeader", 1650, 1699, 1, true, false},
        {305, SeaId::Sea3, "GreatTreeQuestGiver", "MarineCommodore", 1750, 1774, 8, false, false},
        {306, SeaId::Sea3, "GreatTreeQuestGiver", "KiloAdmiral", 1750, 1774, 1, true, false},
        {307, SeaId::Sea3, "TurtleQuestGiver", "FishmanCrewMember", 1775, 1799, 8, false, false},
        {308, SeaId::Sea3, "TurtleQuestGiver", "CaptainElephant", 1875, 1899, 1, true, false},
        {309, SeaId::Sea3, "HauntedQuestGiver", "RebornSkeleton", 1975, 1999, 8, false, false},
        {310, SeaId::Sea3, "HauntedQuestGiver", "CakePrince", 2275, 2299, 1, true, false},
        {311, SeaId::Sea3, "CakeQuestGiver", "CookieCrafter", 2200, 2249, 8, false, false},
        {312, SeaId::Sea3, "CakeQuestGiver", "BakingStaff", 2250, 2299, 8, false, false},
        {313, SeaId::Sea3, "ChocolatQuestGiver", "CandyRebel", 2300, 2349, 8, false, false},
        {314, SeaId::Sea3, "ChocolatQuestGiver", "SweetThief", 2350, 2399, 8, false, false},
        {315, SeaId::Sea3, "TikiQuestGiver", "IsleOutlaw", 2450, 2474, 8, false, false},
        {316, SeaId::Sea3, "TikiQuestGiver", "IslandEmpress", 2525, 2600, 1, true, false}
    };
    return table;
}

struct BridgeHooks {
    void (*move_to)(double x, double y, double z) = nullptr;
    void (*equip_slot)(int slot) = nullptr;
    void (*trigger_attack)(const char* target_name) = nullptr;
    void (*accept_quest)(const char* npc_name, uint32_t quest_id) = nullptr;
    void (*collect_fruit)(const char* fruit_name, double x, double y, double z) = nullptr;
    void (*travel_sea)(SeaId target_sea) = nullptr;
    bool (*has_active_quest)() = nullptr;
    bool (*find_spawned_fruit)(char* out_name, size_t out_cap, double* x, double* y, double* z) = nullptr;
    int (*read_level)() = nullptr;
    SeaId (*read_sea)() = nullptr;
};

static BridgeHooks g_bridge;
static std::mutex g_bridge_mtx;
static std::thread g_worker;

static BridgeHooks snapshot_bridge() {
    std::lock_guard<std::mutex> lk(g_bridge_mtx);
    return g_bridge;
}

extern "C" void unc_register_bridge(const BridgeHooks* hooks) {
    std::lock_guard<std::mutex> lk(g_bridge_mtx);
    if (hooks) {
        g_bridge = *hooks;
    } else {
        g_bridge = BridgeHooks{};
    }
}

extern "C" void unc_set_option(const char* key, int value) {
    if (!key) return;
    if (std::strcmp(key, "auto_farm") == 0) g_cfg.auto_farm.store(value != 0);
    else if (std::strcmp(key, "auto_quest") == 0) g_cfg.auto_quest.store(value != 0);
    else if (std::strcmp(key, "auto_fruit") == 0) g_cfg.auto_fruit.store(value != 0);
    else if (std::strcmp(key, "auto_sea") == 0) g_cfg.auto_sea.store(value != 0);
    else if (std::strcmp(key, "anti_ban") == 0) g_cfg.anti_ban.store(value != 0);
    else if (std::strcmp(key, "level") == 0 && value > 0) g_cfg.level.store(value);
    else if (std::strcmp(key, "farm_radius") == 0 && value >= 5) g_cfg.farm_radius.store(static_cast<float>(value));
    else if (std::strcmp(key, "tick_min_ms") == 0 && value >= 50) g_cfg.tick_min_ms.store(value);
    else if (std::strcmp(key, "tick_max_ms") == 0 && value >= 100) g_cfg.tick_max_ms.store(value);
}

static void log_line(const char* tag, const std::string& msg) {
    std::lock_guard<std::mutex> lk(g_io_mtx);
    std::fprintf(stderr, "[unc:%s] %s\n", tag, msg.c_str());
}

static void human_pace() {
    int lo = g_cfg.tick_min_ms.load();
    int hi = g_cfg.tick_max_ms.load();
    if (hi < lo) hi = lo + 40;
    int base = rand_range(lo, hi);
    if (g_cfg.anti_ban.load() && rand_range(1, 100) <= 7) {
        base += rand_range(180, 520);
    }
    std::this_thread::sleep_for(std::chrono::milliseconds(base));
}

#if defined(__APPLE__)
static bool is_debugger_present() {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc info {};
    size_t len = sizeof(info);
    if (sysctl(mib, 4, &info, &len, nullptr, 0) != 0) return false;
    return (info.kp_proc.p_flag & P_TRACED) != 0;
}

static void scrub_env_vars() {
    const char* bad_vars[] = {
        "DYLD_INSERT_LIBRARIES",
        "DYLD_FORCE_FLAT_NAMESPACE",
        "_MSS",
        "FRIDA"
    };
    for (const char* v : bad_vars) {
        unsetenv(v);
    }
}
#endif

static void run_anti_ban_guard() {
    if (!g_cfg.anti_ban.load()) return;
#if defined(__APPLE__)
    scrub_env_vars();
    if (is_debugger_present()) {
        g_cfg.auto_farm.store(false);
        g_cfg.auto_fruit.store(false);
        log_line("guard", "traced process detected; throttled actions");
    }
#endif
}

static const QuestSpec* pick_quest(SeaId sea, int lvl) {
    const QuestSpec* best = nullptr;
    for (const auto& q : quest_table()) {
        if (q.sea != sea) continue;
        if (lvl >= q.min_level && lvl <= q.max_level) {
            best = &q;
            if (!q.is_boss) break;
        }
    }
    if (!best) {
        for (const auto& q : quest_table()) {
            if (q.sea == sea && lvl >= q.min_level) {
                best = &q;
            }
        }
    }
    return best;
}

static void step_fruit() {
    if (!g_cfg.auto_fruit.load()) return;
    BridgeHooks h = snapshot_bridge();
    if (!h.find_spawned_fruit || !h.move_to || !h.collect_fruit) return;

    char name_buf[128] = {0};
    double fx = 0.0, fy = 0.0, fz = 0.0;
    if (h.find_spawned_fruit(name_buf, sizeof(name_buf), &fx, &fy, &fz)) {
        name_buf[sizeof(name_buf) - 1] = '\0';
        if (name_buf[0] == '\0') return;
        double jx = g_cfg.anti_ban.load() ? rand_jitter(1.5) : 0.0;
        double jz = g_cfg.anti_ban.load() ? rand_jitter(1.5) : 0.0;
        h.move_to(fx + jx, fy + 2.0, fz + jz);
        human_pace();
        h.collect_fruit(name_buf, fx, fy, fz);
        log_line("fruit", std::string("collected ") + name_buf);
    }
}

static void step_sea_progression(SeaId cur_sea, int lvl) {
    if (!g_cfg.auto_sea.load()) return;
    BridgeHooks h = snapshot_bridge();
    if (!h.travel_sea) return;

    if (cur_sea == SeaId::Sea1 && lvl >= 700) {
        log_line("sea", "advancing sea 1 -> sea 2");
        human_pace();
        h.travel_sea(SeaId::Sea2);
    } else if (cur_sea == SeaId::Sea2 && lvl >= 1500) {
        log_line("sea", "advancing sea 2 -> sea 3");
        human_pace();
        h.travel_sea(SeaId::Sea3);
    }
}

static void step_quest_and_farm() {
    BridgeHooks h = snapshot_bridge();
    int lvl = h.read_level ? h.read_level() : g_cfg.level.load();
    SeaId sea = h.read_sea ? h.read_sea() : g_cfg.sea.load();
    if (lvl < 1) lvl = 1;
    g_cfg.level.store(lvl);
    g_cfg.sea.store(sea);

    step_sea_progression(sea, lvl);

    const QuestSpec* q = pick_quest(sea, lvl);
    if (!q) return;

    if (g_cfg.auto_quest.load() && h.accept_quest) {
        bool active = h.has_active_quest ? h.has_active_quest() : false;
        if (!active) {
            h.accept_quest(q->giver_npc, q->id);
            human_pace();
        }
    }

    if (g_cfg.auto_farm.load()) {
        if (h.equip_slot) {
            h.equip_slot(1);
        }
        float rad = g_cfg.farm_radius.load();
        double ox = g_cfg.anti_ban.load() ? rand_jitter(2.2) : 0.0;
        double oz = g_cfg.anti_ban.load() ? rand_jitter(2.2) : 0.0;
        if (h.move_to) {
            h.move_to(ox, static_cast<double>(rad) * 0.2, oz);
        }
        if (h.trigger_attack) {
            h.trigger_attack(q->mob_target);
        }
    }
}

static void worker_loop() {
    uint64_t ticks = 0;
    while (g_cfg.running.load()) {
        ++ticks;
        if (ticks % 25 == 1) {
            run_anti_ban_guard();
        }
        step_fruit();
        step_quest_and_farm();
        human_pace();
    }
}

static void start_worker_locked() {
    if (!g_worker.joinable()) {
        g_cfg.running.store(true);
        g_worker = std::thread(worker_loop);
    }
}

static void stop_worker_locked() {
    g_cfg.running.store(false);
    if (g_worker.joinable()) {
        g_worker.join();
    }
}

#if defined(__APPLE__)
__attribute__((constructor))
static void unc_dylib_init() {
    std::lock_guard<std::mutex> lk(g_worker_mtx);
    start_worker_locked();
}

__attribute__((destructor))
static void unc_dylib_fini() {
    std::lock_guard<std::mutex> lk(g_worker_mtx);
    stop_worker_locked();
}
#endif

} // namespace unc_bf
