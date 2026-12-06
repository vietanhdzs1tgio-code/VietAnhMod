#import <UIKit/UIKit.h>
#import <Security/Security.h>
#import <mach-o/dyld.h>
#import <mach-o/getsect.h>
#import <sys/mman.h>
#import <sys/sysctl.h>
#import <unistd.h>
#import <libkern/OSCacheControl.h>
#import <stdint.h>
#import <string.h>
#import <math.h>

// ============================================================================
// VIETANH MENU DYLIB v5 (Objective-C++ / C / C++)
// - Có định vị địch trên vòng ESP + thanh trượt chỉnh to/nhỏ bán kính
// - Có tính năng TD (Tự Động / Tự Động Khoá & Theo Dõi Mục Tiêu trên radar/vòng ESP)
// - Tăng cường lớp Guard / Anti-Ban phía client (kiểm tra vùng nhớ & con trỏ,
//   khôi phục byte gốc, phát hiện trình gỡ lỗi, dọn log/cache tạm)
// - Chạm 3 ngón tay vào màn hình để bật/tắt menu + chạm xuyên qua khi ngoài menu
// ============================================================================

#define VA_ADDR_BASE_SAMPLE         0x100000000ULL
#define VA_OFFSET_ESP_CIRCLE_RADAR  0x00110008ULL
#define VA_OFFSET_ESP_BOX           0x00110010ULL
#define VA_OFFSET_ESP_LINE          0x00110020ULL
#define VA_OFFSET_ESP_HP            0x00110030ULL
#define VA_OFFSET_ESP_SKELETON      0x00110040ULL
#define VA_OFFSET_ESP_DISTANCE      0x00110050ULL

#define VA_OFFSET_AIM_ASSIST        0x00220010ULL
#define VA_OFFSET_AIM_FOV_RING      0x00220020ULL
#define VA_OFFSET_AIM_SMOOTH        0x00220030ULL
#define VA_OFFSET_AIM_TARGET_LOCK   0x00220040ULL
#define VA_OFFSET_RECOIL_CTRL       0x00220050ULL
#define VA_OFFSET_TD_AUTO_TRACK     0x00220060ULL

#define VA_OFFSET_CAMERA_FOV        0x00330010ULL
#define VA_OFFSET_FPS_UNLOCK        0x00330020ULL
#define VA_OFFSET_SHADER_GLOW       0x00330030ULL
#define VA_OFFSET_TOUCH_BOOST       0x00330040ULL

// Cấu hình offset/stride để đọc danh sách địch thật khi bạn đã dump/tìm đúng địa chỉ:
static uint64_t g_entity_list_ptr_offset = 0x0ULL;
static uint64_t g_entity_count_offset    = 0x0ULL;
static uint64_t g_entity_stride_bytes    = 0x0ULL;
static uint64_t g_entity_rel_x_offset    = 0x0ULL;
static uint64_t g_entity_rel_y_offset    = 0x0ULL;
static uint64_t g_entity_rel_hp_offset   = 0x0ULL;

typedef struct {
    CGFloat normX;      // [-1.0 .. 1.0] tương đối so với tâm vòng ESP
    CGFloat normY;      // [-1.0 .. 1.0] tương đối so với tâm vòng ESP
    float hp;           // [0 .. 100]
    float distance;     // mét
    BOOL isEnemy;
} VA_TrackedTarget;

#define VA_MAX_PATCH_SLOTS 32
#define VA_MAX_TRACKED_TARGETS 24

typedef struct {
    uintptr_t offset;
    uint32_t original_val;
    uint32_t patched_val;
    BOOL has_backup;
    BOOL is_active;
} VA_PatchSlot;

static NSString *const kGitHubConfigRawURL = @"";

static VA_PatchSlot g_patch_slots[VA_MAX_PATCH_SLOTS];
static int g_patch_slot_count = 0;

static BOOL g_esp_circle       = YES;
static BOOL g_esp_demo_targets = YES;
static BOOL g_live_entity_scan = NO;
static BOOL g_esp_box          = NO;
static BOOL g_esp_line         = NO;
static BOOL g_esp_hp           = YES;
static BOOL g_esp_skeleton     = NO;
static BOOL g_esp_distance     = YES;

static BOOL g_td_enabled       = YES;   // TD: Tự Động theo dõi & khoá mục tiêu gần tâm nhất
static BOOL g_aim_assist       = NO;
static BOOL g_aim_fov_ring     = NO;
static BOOL g_aim_smooth       = NO;
static BOOL g_aim_lock         = NO;
static BOOL g_recoil_ctrl      = NO;

static BOOL g_camera_fov       = NO;
static BOOL g_fps_unlock       = NO;
static BOOL g_shader_glow      = NO;
static BOOL g_touch_boost      = NO;

static BOOL g_raw_mem_patch_enabled = NO;
static BOOL g_safe_guard_on         = YES;
static BOOL g_stealth_scrub_on      = YES;
static BOOL g_three_finger_cooldown = NO;
static NSInteger g_wallpaper_theme_idx = 0;
static CGFloat g_esp_circle_radius = 76.0;
static NSTimeInterval g_radar_tick_phase = 0.0;

// ============================================================================
// LỚP KIỂM TRA & BẢO VỆ AN TOÀN PHÍA CLIENT (ANTI-BAN / ANTI-CRASH GUARD)
// ============================================================================
static uintptr_t va_get_base(const char *img_name) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *name = _dyld_get_image_name(i);
        if (name && (!img_name || strstr(name, img_name))) {
            return (uintptr_t)_dyld_get_image_header(i);
        }
    }
    return (uintptr_t)_dyld_get_image_header(0);
}

static uint64_t va_get_text_segment_size(const struct mach_header_64 *hdr) {
    if (!hdr || hdr->magic != MH_MAGIC_64) return 0;
    const struct load_command *cmd = (const struct load_command *)((const uint8_t *)hdr + sizeof(struct mach_header_64));
    for (uint32_t i = 0; i < hdr->ncmds; i++) {
        if (cmd->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *seg = (const struct segment_command_64 *)cmd;
            if (strcmp(seg->segname, "__TEXT") == 0) {
                return (uint64_t)seg->vmsize;
            }
        }
        cmd = (const struct load_command *)((const uint8_t *)cmd + cmd->cmdsize);
    }
    return 0;
}

static BOOL va_is_pointer_readable_aligned(uintptr_t ptr, size_t align) {
    if (ptr < 0x100000000ULL || ptr > 0x00007FFFFFFFF000ULL) return NO;
    if (align > 1 && (ptr & (align - 1)) != 0) return NO;
    return YES;
}

static BOOL va_is_debugger_present(void) {
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    struct kinfo_proc info;
    memset(&info, 0, sizeof(info));
    size_t sz = sizeof(info);
    if (sysctl(mib, 4, &info, &sz, NULL, 0) != 0) return NO;
    return ((info.kp_proc.p_flag & P_TRACED) != 0);
}

static void va_flush_icache(void *addr, size_t len) {
#if defined(__APPLE__)
    sys_icache_invalidate(addr, len);
#endif
}

static VA_PatchSlot *va_find_or_create_slot(uintptr_t offset) {
    for (int i = 0; i < g_patch_slot_count; i++) {
        if (g_patch_slots[i].offset == offset) {
            return &g_patch_slots[i];
        }
    }
    if (g_patch_slot_count < VA_MAX_PATCH_SLOTS) {
        VA_PatchSlot *slot = &g_patch_slots[g_patch_slot_count++];
        memset(slot, 0, sizeof(VA_PatchSlot));
        slot->offset = offset;
        return slot;
    }
    return NULL;
}

static BOOL va_is_safe_target_offset(uintptr_t offset, uintptr_t base_addr) {
    if (!g_raw_mem_patch_enabled || !g_safe_guard_on) return NO;
    if (va_is_debugger_present()) return NO;
    if (offset == 0 || (offset & 0x3ULL) != 0) return NO;
    const struct mach_header_64 *hdr = (const struct mach_header_64 *)base_addr;
    uint64_t text_sz = va_get_text_segment_size(hdr);
    if (text_sz == 0 || (uint64_t)offset >= (text_sz - sizeof(uint32_t))) {
        return NO;
    }
    return YES;
}

static BOOL va_write_u32_safe(uintptr_t addr, uint32_t value) {
    if (!va_is_pointer_readable_aligned(addr, 4)) return NO;
    uintptr_t page_sz = (uintptr_t)sysconf(_SC_PAGESIZE);
    if (page_sz == 0) page_sz = 16384;
    uintptr_t page = addr & ~(page_sz - 1);

    if (mprotect((void *)page, page_sz, PROT_READ | PROT_WRITE | PROT_EXEC) != 0) {
        return NO;
    }
    *(volatile uint32_t *)addr = value;
    mprotect((void *)page, page_sz, PROT_READ | PROT_EXEC);
    va_flush_icache((void *)addr, sizeof(uint32_t));
    return YES;
}

static BOOL va_set_patch_state(uintptr_t offset, uint32_t enable_val, BOOL enable) {
    if (!g_safe_guard_on) return NO;
    uintptr_t base = va_get_base(NULL);
    if (base == 0) return NO;

    VA_PatchSlot *slot = va_find_or_create_slot(offset);
    if (!slot) return NO;

    if (!va_is_safe_target_offset(offset, base)) {
        slot->is_active = enable;
        return YES;
    }

    uintptr_t addr = base + offset;
    if (enable) {
        if (!slot->has_backup) {
            slot->original_val = *(volatile uint32_t *)addr;
            slot->has_backup = YES;
        }
        slot->patched_val = enable_val;
        BOOL ok = va_write_u32_safe(addr, enable_val);
        slot->is_active = ok;
        return ok;
    } else {
        if (slot->has_backup && slot->is_active) {
            BOOL ok = va_write_u32_safe(addr, slot->original_val);
            slot->is_active = !ok;
            return ok;
        }
        slot->is_active = NO;
        return YES;
    }
}

static void va_restore_all_patches(void) {
    uintptr_t base = va_get_base(NULL);
    if (base == 0) return;
    for (int i = 0; i < g_patch_slot_count; i++) {
        VA_PatchSlot *slot = &g_patch_slots[i];
        if (slot->has_backup && slot->is_active && va_is_safe_target_offset(slot->offset, base)) {
            va_write_u32_safe(base + slot->offset, slot->original_val);
        }
        slot->is_active = NO;
    }
}

static void va_clean_temp_cache_files(void) {
    if (!g_stealth_scrub_on) return;
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *tmpDir = NSTemporaryDirectory();
    if (tmpDir.length > 0) {
        NSArray<NSString *> *tmpItems = [fm contentsOfDirectoryAtPath:tmpDir error:nil];
        for (NSString *item in tmpItems) {
            [fm removeItemAtPath:[tmpDir stringByAppendingPathComponent:item] error:nil];
        }
    }
    NSString *cacheDir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    if (cacheDir.length > 0) {
        NSArray<NSString *> *cItems = [fm contentsOfDirectoryAtPath:cacheDir error:nil];
        for (NSString *item in cItems) {
            NSString *lower = item.lowercaseString;
            if ([lower containsString:@"log"] || [lower containsString:@"crash"] || [lower containsString:@"analytics"] || [lower containsString:@"tmp"]) {
                [fm removeItemAtPath:[cacheDir stringByAppendingPathComponent:item] error:nil];
            }
        }
    }
}

static void va_clear_keychain_class(CFTypeRef secClass) {
    NSDictionary *query = @{ (__bridge id)kSecClass: (__bridge id)secClass };
    SecItemDelete((__bridge CFDictionaryRef)query);
}

static void va_reset_guest_account(void) {
    NSString *bundleId = NSBundle.mainBundle.bundleIdentifier;
    if (bundleId) {
        [NSUserDefaults.standardUserDefaults removePersistentDomainForName:bundleId];
        [NSUserDefaults.standardUserDefaults synchronize];
    }
    va_clear_keychain_class(kSecClassGenericPassword);
    va_clear_keychain_class(kSecClassInternetPassword);

    NSFileManager *fm = NSFileManager.defaultManager;
    NSArray<NSNumber *> *dirs = @[ @(NSDocumentDirectory), @(NSCachesDirectory) ];
    for (NSNumber *d in dirs) {
        NSString *dirPath = NSSearchPathForDirectoriesInDomains((NSSearchPathDirectory)[d unsignedIntegerValue], NSUserDomainMask, YES).firstObject;
        if (!dirPath) continue;
        NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dirPath error:nil];
        for (NSString *item in items) {
            if ([item isEqualToString:@"vietanh_menu_bg.png"]) continue;
            [fm removeItemAtPath:[dirPath stringByAppendingPathComponent:item] error:nil];
        }
    }
    va_clean_temp_cache_files();
}

// ============================================================================
// QUÉT DANH SÁCH ĐỊCH ĐỂ ĐỊNH VỊ TRÊN VÒNG ESP + TÍNH NĂNG TD (TỰ ĐỘNG)
// ============================================================================
static int va_collect_targets(VA_TrackedTarget *outArr, int maxCount, NSTimeInterval phase) {
    if (!outArr || maxCount <= 0) return 0;
    int count = 0;

    if (g_live_entity_scan && g_entity_list_ptr_offset != 0 && g_entity_stride_bytes >= 12) {
        uintptr_t base = va_get_base(NULL);
        if (base != 0) {
            uintptr_t listAddr = base + (uintptr_t)g_entity_list_ptr_offset;
            if (va_is_pointer_readable_aligned(listAddr, 8)) {
                uintptr_t arrayBase = *(uintptr_t *)listAddr;
                int rawCount = 0;
                if (g_entity_count_offset != 0) {
                    uintptr_t cntAddr = base + (uintptr_t)g_entity_count_offset;
                    if (va_is_pointer_readable_aligned(cntAddr, 4)) {
                        rawCount = *(int *)cntAddr;
                    }
                }
                if (rawCount > 0 && rawCount <= 64 && va_is_pointer_readable_aligned(arrayBase, 4)) {
                    for (int i = 0; i < rawCount && count < maxCount; i++) {
                        uintptr_t itemPtr = arrayBase + (uintptr_t)(i * g_entity_stride_bytes);
                        if (!va_is_pointer_readable_aligned(itemPtr, 4)) continue;
                        float rx = *(float *)(itemPtr + (uintptr_t)g_entity_rel_x_offset);
                        float ry = *(float *)(itemPtr + (uintptr_t)g_entity_rel_y_offset);
                        float hp = (g_entity_rel_hp_offset > 0) ? *(float *)(itemPtr + (uintptr_t)g_entity_rel_hp_offset) : 100.0f;
                        if (isnan(rx) || isnan(ry) || isinf(rx) || isinf(ry)) continue;
                        float dist = sqrtf(rx * rx + ry * ry);
                        float maxRange = 80.0f;
                        CGFloat nx = MAX(-0.92, MIN(0.92, (CGFloat)(rx / maxRange)));
                        CGFloat ny = MAX(-0.92, MIN(0.92, (CGFloat)(ry / maxRange)));
                        outArr[count++] = (VA_TrackedTarget){ nx, ny, MAX(0.0f, MIN(100.0f, hp)), dist, YES };
                    }
                }
            }
        }
    }

    if (count == 0 && g_esp_demo_targets) {
        struct DemoSpec { double baseAngle; double speed; double radiusFrac; float hp; float dist; };
        static const struct DemoSpec demos[] = {
            { 0.45,  0.55, 0.62,  92.0f, 34.0f },
            { 2.15, -0.38, 0.78,  58.0f, 52.0f },
            { 4.05,  0.48, 0.42, 100.0f, 19.0f },
            { 5.30, -0.62, 0.86,  35.0f, 67.0f }
        };
        int nDemo = (int)(sizeof(demos) / sizeof(demos[0]));
        for (int i = 0; i < nDemo && count < maxCount; i++) {
            double ang = demos[i].baseAngle + phase * demos[i].speed;
            double rFrac = demos[i].radiusFrac + 0.06 * sin(phase * 1.4 + i);
            rFrac = MAX(0.18, MIN(0.92, rFrac));
            CGFloat nx = (CGFloat)(cos(ang) * rFrac);
            CGFloat ny = (CGFloat)(sin(ang) * rFrac);
            outArr[count++] = (VA_TrackedTarget){ nx, ny, demos[i].hp, demos[i].dist, YES };
        }
    }

    return count;
}

static int va_find_td_best_target_index(const VA_TrackedTarget *targets, int count) {
    if (!targets || count <= 0) return -1;
    int bestIdx = 0;
    CGFloat bestScore = hypot(targets[0].normX, targets[0].normY);
    for (int i = 1; i < count; i++) {
        CGFloat d = hypot(targets[i].normX, targets[i].normY);
        if (d < bestScore) {
            bestScore = d;
            bestIdx = i;
        }
    }
    return bestIdx;
}

// ============================================================================
// OVERLAY ĐỊNH VỊ ĐỊCH VÒNG TRÒN + TD (TỰ ĐỘNG THEO DÕI MỤC TIÊU)
// ============================================================================
@interface VA_EspCircleOverlayView : UIView
@property (nonatomic, assign) CGFloat circleRadius;
@property (nonatomic, assign) NSTimeInterval radarPhase;
@property (nonatomic, assign) BOOL showDemoTargets;
@property (nonatomic, assign) BOOL tdEnabled;
@property (nonatomic, assign) BOOL showBox;
@property (nonatomic, assign) BOOL showLine;
@property (nonatomic, assign) BOOL showHP;
@property (nonatomic, assign) BOOL showDistance;
@property (nonatomic, assign) BOOL showAimRing;
@end

@implementation VA_EspCircleOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.userInteractionEnabled = NO;
        self.circleRadius = 76.0;
        self.showDemoTargets = YES;
        self.tdEnabled = YES;
        self.showHP = YES;
        self.showDistance = YES;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGPoint center = CGPointMake(rect.size.width * 0.5, rect.size.height * 0.5);
    CGFloat r = MAX(28.0, MIN(self.circleRadius, MIN(rect.size.width, rect.size.height) * 0.45));

    CGContextSetLineWidth(ctx, 2.2);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.98 blue:1.0 alpha:0.94].CGColor);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - r, center.y - r, r * 2.0, r * 2.0));

    CGFloat midR = r * 0.52;
    CGContextSetLineWidth(ctx, 1.1);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.95 green:0.25 blue:1.0 alpha:0.55].CGColor);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - midR, center.y - midR, midR * 2.0, midR * 2.0));

    CGFloat cross = 7.0;
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.92 blue:0.28 alpha:0.85].CGColor);
    CGContextMoveToPoint(ctx, center.x - cross, center.y);
    CGContextAddLineToPoint(ctx, center.x + cross, center.y);
    CGContextMoveToPoint(ctx, center.x, center.y - cross);
    CGContextAddLineToPoint(ctx, center.x, center.y + cross);
    CGContextStrokePath(ctx);

    VA_TrackedTarget targets[VA_MAX_TRACKED_TARGETS];
    int nTargets = va_collect_targets(targets, VA_MAX_TRACKED_TARGETS, self.radarPhase);
    int tdIdx = self.tdEnabled ? va_find_td_best_target_index(targets, nTargets) : -1;

    // Nếu bật TD: tia quét tự hướng theo mục tiêu gần tâm nhất; nếu tắt TD: quét xoay tròn đều
    double sweepAng = self.radarPhase * 1.8;
    if (tdIdx >= 0 && tdIdx < nTargets) {
        sweepAng = atan2((double)targets[tdIdx].normY, (double)targets[tdIdx].normX);
    }
    CGPoint sweepEnd = CGPointMake(center.x + cos(sweepAng) * r, center.y + sin(sweepAng) * r);
    CGContextSetLineWidth(ctx, 1.6);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:1.0 blue:0.65 alpha:0.80].CGColor);
    CGContextMoveToPoint(ctx, center.x, center.y);
    CGContextAddLineToPoint(ctx, sweepEnd.x, sweepEnd.y);
    CGContextStrokePath(ctx);

    if (self.showAimRing) {
        CGFloat aimR = r * 0.28;
        CGContextSetLineWidth(ctx, 1.4);
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.30 blue:0.45 alpha:0.85].CGColor);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - aimR, center.y - aimR, aimR * 2.0, aimR * 2.0));
    }

    for (int i = 0; i < nTargets; i++) {
        VA_TrackedTarget t = targets[i];
        BOOL isTdTarget = (i == tdIdx);
        CGPoint pt = CGPointMake(center.x + t.normX * (r - 6.0), center.y + t.normY * (r - 6.0));

        if (self.showLine || isTdTarget) {
            CGContextSetLineWidth(ctx, isTdTarget ? 1.5 : 1.0);
            CGContextSetStrokeColorWithColor(ctx, isTdTarget
                ? [UIColor colorWithRed:1.0 green:0.88 blue:0.20 alpha:0.90].CGColor
                : [UIColor colorWithRed:1.0 green:0.25 blue:0.38 alpha:0.60].CGColor);
            CGContextMoveToPoint(ctx, center.x, center.y);
            CGContextAddLineToPoint(ctx, pt.x, pt.y);
            CGContextStrokePath(ctx);
        }

        CGFloat dotR = isTdTarget ? 5.2 : 4.2;
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.20 blue:0.32 alpha:0.98].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(pt.x - dotR, pt.y - dotR, dotR * 2.0, dotR * 2.0));

        CGFloat ringR = dotR + (isTdTarget ? 4.2 : 2.2);
        CGContextSetLineWidth(ctx, isTdTarget ? 1.8 : 1.2);
        CGContextSetStrokeColorWithColor(ctx, isTdTarget
            ? [UIColor colorWithRed:0.25 green:1.0 blue:0.65 alpha:0.98].CGColor
            : [UIColor colorWithRed:1.0 green:0.85 blue:0.25 alpha:0.85].CGColor);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(pt.x - ringR, pt.y - ringR, ringR * 2.0, ringR * 2.0));

        if (isTdTarget) {
            NSString *tdTag = @"TD";
            [tdTag drawAtPoint:CGPointMake(pt.x - 7.0, pt.y - 22.0) withAttributes:@{
                NSFontAttributeName: [UIFont boldSystemFontOfSize:9.0],
                NSForegroundColorAttributeName: [UIColor colorWithRed:0.25 green:1.0 blue:0.65 alpha:1.0]
            }];
        }

        if (self.showBox) {
            CGFloat boxSz = 14.0;
            CGContextSetLineWidth(ctx, 1.2);
            CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:0.85].CGColor);
            CGContextStrokeRect(ctx, CGRectMake(pt.x - boxSz * 0.5, pt.y - boxSz * 0.5, boxSz, boxSz));
        }

        if (self.showHP) {
            CGFloat barW = 18.0;
            CGFloat barH = 3.0;
            CGFloat bx = pt.x - barW * 0.5;
            CGFloat by = pt.y - 12.0;
            CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.0 alpha:0.65].CGColor);
            CGContextFillRect(ctx, CGRectMake(bx, by, barW, barH));

            CGFloat frac = MAX(0.05, MIN(1.0, t.hp / 100.0f));
            UIColor *hpCol = frac > 0.5 ? [UIColor colorWithRed:0.25 green:0.95 blue:0.45 alpha:0.95]
                                        : [UIColor colorWithRed:1.0 green:0.35 blue:0.25 alpha:0.95];
            CGContextSetFillColorWithColor(ctx, hpCol.CGColor);
            CGContextFillRect(ctx, CGRectMake(bx, by, barW * frac, barH));
        }

        if (self.showDistance) {
            NSString *distStr = [NSString stringWithFormat:@"%.0fm", t.distance];
            NSDictionary *attrs = @{
                NSFontAttributeName: [UIFont boldSystemFontOfSize:9.0],
                NSForegroundColorAttributeName: UIColor.whiteColor
            };
            [distStr drawAtPoint:CGPointMake(pt.x + 6.0, pt.y - 5.0) withAttributes:attrs];
        }
    }
}

@end

@interface VA_PassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *activePanel;
@property (nonatomic, weak) UIView *toggleBtn;
@property (nonatomic, copy) void (^onThreeFingerTrigger)(void);
@end

@implementation VA_PassThroughWindow

- (BOOL)canBecomeKeyWindow {
    return NO;
}

- (void)sendEvent:(UIEvent *)event {
    if (event.type == UIEventTypeTouches) {
        NSSet<UITouch *> *allTouches = [event allTouches];
        if (allTouches.count >= 3 && !g_three_finger_cooldown) {
            BOOL anyBegan = NO;
            for (UITouch *t in allTouches) {
                if (t.phase == UITouchPhaseBegan) {
                    anyBegan = YES;
                    break;
                }
            }
            if (anyBegan) {
                g_three_finger_cooldown = YES;
                if (self.onThreeFingerTrigger) {
                    self.onThreeFingerTrigger();
                }
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    g_three_finger_cooldown = NO;
                });
            }
        }
    }
    [super sendEvent:event];
}

- (BOOL)pointModeHit:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.toggleBtn && !self.toggleBtn.hidden) {
        CGPoint pBtn = [self.toggleBtn convertPoint:point fromView:self];
        if ([self.toggleBtn pointInside:pBtn withEvent:event]) return YES;
    }
    if (self.activePanel && !self.activePanel.hidden && self.activePanel.alpha > 0.01) {
        CGPoint pPanel = [self.activePanel convertPoint:point fromView:self];
        if ([self.activePanel pointInside:pPanel withEvent:event]) return YES;
    }
    return NO;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (![self pointModeHit:point withEvent:event]) {
        return nil;
    }
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}
@end

@interface VA_MenuController : NSObject
@property (nonatomic, strong) VA_PassThroughWindow *overlayWin;
@property (nonatomic, strong) VA_EspCircleOverlayView *espCircleView;
@property (nonatomic, strong) NSTimer *radarTimer;
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIScrollView *scrollBody;
@property (nonatomic, strong) UIImageView *bgImageView;
@property (nonatomic, strong) UILabel *statusLbl;
@property (nonatomic, strong) UILabel *radiusValLbl;
@end

@implementation VA_MenuController

+ (instancetype)shared {
    static VA_MenuController *inst;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [VA_MenuController new];
    });
    return inst;
}

- (void)startRadarTimerIfNeeded {
    if (self.radarTimer) return;
    __weak typeof(self) weakSelf = self;
    self.radarTimer = [NSTimer scheduledTimerWithTimeInterval:0.06 repeats:YES block:^(NSTimer * _Nonnull timer) {
        g_radar_tick_phase += 0.06;
        if (g_esp_circle && weakSelf.espCircleView && !weakSelf.espCircleView.hidden) {
            weakSelf.espCircleView.radarPhase = g_radar_tick_phase;
            [weakSelf.espCircleView setNeedsDisplay];
        }
    }];
}

- (UIImage *)generateArtWallpaperWithIndex:(NSInteger)idx {
    CGSize sz = CGSizeMake(400, 520);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();

    NSArray *palettes = @[
        @[
            (id)[UIColor colorWithRed:0.06 green:0.02 blue:0.18 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.32 green:0.05 blue:0.46 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.02 green:0.22 blue:0.36 alpha:1.0].CGColor
        ],
        @[
            (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.14 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.78 green:0.12 blue:0.38 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.95 green:0.55 blue:0.12 alpha:1.0].CGColor
        ],
        @[
            (id)[UIColor colorWithRed:0.02 green:0.06 blue:0.16 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.05 green:0.48 blue:0.65 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.45 green:0.12 blue:0.75 alpha:1.0].CGColor
        ]
    ];

    NSArray *colors = palettes[labs(idx) % palettes.count];
    CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(sz.width, sz.height), kCGGradientDrawsAfterEndLocation);

    CGContextSetLineWidth(ctx, 2.0);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.38 green:0.98 blue:1.0 alpha:0.28].CGColor);
    for (int i = 1; i <= 4; i++) {
        CGFloat r = i * 56.0;
        CGRect oval = CGRectMake(sz.width * 0.72 - r * 0.5, sz.height * 0.25 - r * 0.5, r, r);
        CGContextStrokeEllipseInRect(ctx, oval);
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    UIGraphicsEndImageContext();
    return img;
}

- (UIWindowScene *)findBestScene {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            if (ws.activationState == UISceneActivationStateForegroundActive) {
                return ws;
            }
            if (!fallback) fallback = ws;
        }
    }
    return fallback;
}

- (void)syncEspCircleOverlay {
    if (!self.espCircleView) return;
    self.espCircleView.hidden = !g_esp_circle;
    self.espCircleView.circleRadius = g_esp_circle_radius;
    self.espCircleView.radarPhase = g_radar_tick_phase;
    self.espCircleView.showDemoTargets = g_esp_demo_targets;
    self.espCircleView.tdEnabled = g_td_enabled;
    self.espCircleView.showBox = g_esp_box;
    self.espCircleView.showLine = g_esp_line;
    self.espCircleView.showHP = g_esp_hp;
    self.espCircleView.showDistance = g_esp_distance;
    self.espCircleView.showAimRing = g_aim_fov_ring;
    [self.espCircleView setNeedsDisplay];
}

- (void)showMenu {
    [self startRadarTimerIfNeeded];

    if (self.overlayWin) {
        self.overlayWin.hidden = NO;
        [self syncEspCircleOverlay];
        return;
    }

    UIWindowScene *activeScene = [self findBestScene];
    CGRect bounds = activeScene ? activeScene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;

    self.overlayWin = activeScene
        ? [[VA_PassThroughWindow alloc] initWithWindowScene:activeScene]
        : [[VA_PassThroughWindow alloc] initWithFrame:bounds];

    self.overlayWin.frame = bounds;
    self.overlayWin.windowLevel = UIWindowLevelAlert + 200;
    self.overlayWin.backgroundColor = UIColor.clearColor;
    self.overlayWin.userInteractionEnabled = YES;
    self.overlayWin.hidden = NO;

    __weak typeof(self) weakSelf = self;
    self.overlayWin.onThreeFingerTrigger = ^{
        [weakSelf togglePanel];
    };

    UIViewController *rootVC = [UIViewController new];
    rootVC.view.backgroundColor = UIColor.clearColor;
    rootVC.view.frame = bounds;
    self.overlayWin.rootViewController = rootVC;

    CGFloat boxSide = MIN(bounds.size.width, bounds.size.height) * 0.76;
    self.espCircleView = [[VA_EspCircleOverlayView alloc] initWithFrame:CGRectMake((bounds.size.width - boxSide) * 0.5, (bounds.size.height - boxSide) * 0.5, boxSide, boxSide)];
    [self syncEspCircleOverlay];
    [rootVC.view addSubview:self.espCircleView];

    self.floatingBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.floatingBtn.frame = CGRectMake(18, 110, 82, 36);
    self.floatingBtn.backgroundColor = [UIColor colorWithRed:0.08 green:0.06 blue:0.16 alpha:0.94];
    [self.floatingBtn setTitle:@"VIETANH" forState:UIControlStateNormal];
    [self.floatingBtn setTitleColor:[UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.floatingBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    self.floatingBtn.layer.cornerRadius = 12;
    self.floatingBtn.layer.borderWidth = 1.5;
    self.floatingBtn.layer.borderColor = [UIColor colorWithRed:0.92 green:0.25 blue:1.0 alpha:0.95].CGColor;
    [self.floatingBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingBtn addGestureRecognizer:pan];
    [rootVC.view addSubview:self.floatingBtn];
    self.overlayWin.toggleBtn = self.floatingBtn;

    CGFloat w = MIN(364, bounds.size.width - 20);
    CGFloat h = MIN(412, bounds.size.height - 56);
    self.panelView = [[UIView alloc] initWithFrame:CGRectMake((bounds.size.width - w) / 2.0, 42, w, h)];
    self.panelView.layer.cornerRadius = 18;
    self.panelView.clipsToBounds = YES;
    self.panelView.layer.borderWidth = 1.6;
    self.panelView.layer.borderColor = [UIColor colorWithRed:0.38 green:0.98 blue:1.0 alpha:0.95].CGColor;
    self.panelView.hidden = YES;

    self.bgImageView = [[UIImageView alloc] initWithFrame:self.panelView.bounds];
    self.bgImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.bgImageView.image = [self loadSavedWallpaper] ?: [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    [self.panelView addSubview:self.bgImageView];

    UIView *scrim = [[UIView alloc] initWithFrame:self.panelView.bounds];
    scrim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.48];
    [self.panelView addSubview:scrim];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, w - 122, 24)];
    titleLbl.text = @"VIETANH PRO MENU v5";
    titleLbl.textColor = UIColor.whiteColor;
    titleLbl.font = [UIFont boldSystemFontOfSize:14];
    [self.panelView addSubview:titleLbl];

    UIButton *bgBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    bgBtn.frame = CGRectMake(w - 104, 10, 90, 24);
    [bgBtn setTitle:@"Đổi Ảnh Nền" forState:UIControlStateNormal];
    [bgBtn setTitleColor:[UIColor colorWithRed:1.0 green:0.88 blue:0.25 alpha:1.0] forState:UIControlStateNormal];
    bgBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    [bgBtn addTarget:self action:@selector(pickWallpaper) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:bgBtn];

    self.scrollBody = [[UIScrollView alloc] initWithFrame:CGRectMake(10, 40, w - 20, h - 116)];
    self.scrollBody.showsVerticalScrollIndicator = YES;
    [self.panelView addSubview:self.scrollBody];

    CGFloat rowW = self.scrollBody.bounds.size.width;
    CGFloat y = 0;

    [self addSectionHeaderAtY:y text:@"ĐỊNH VỊ ĐỊCH & TD (TỰ ĐỘNG)" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"ESP Vòng Tròn Định Vị" tag:199 state:g_esp_circle width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"TD Tự Động Khoá & Theo Dõi" tag:196 state:g_td_enabled width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Mục Tiêu Địch Demo (Radar)" tag:198 state:g_esp_demo_targets width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Quét Entity Thật (Cần Offset)" tag:197 state:g_live_entity_scan width:rowW]; y += 36;
    [self addCircleSizeSliderAtY:y width:rowW]; y += 44;

    [self addSectionHeaderAtY:y text:@"ESP HIỂN THỊ MỤC TIÊU" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Khung Địch ESP Box" tag:201 state:g_esp_box width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Đường Nối Tâm ESP Line" tag:202 state:g_esp_line width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Thanh Máu HP Trên Địch" tag:203 state:g_esp_hp width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"ESP Skeleton" tag:204 state:g_esp_skeleton width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Khoảng Cách (m) Trên Địch" tag:205 state:g_esp_distance width:rowW]; y += 40;

    [self addSectionHeaderAtY:y text:@"AIM & COMBAT" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Aim Assist" tag:301 state:g_aim_assist width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Aim FOV Ring" tag:302 state:g_aim_fov_ring width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Aim Smooth" tag:303 state:g_aim_smooth width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Target Lock" tag:304 state:g_aim_lock width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Recoil Control" tag:305 state:g_recoil_ctrl width:rowW]; y += 40;

    [self addSectionHeaderAtY:y text:@"ANTI-BAN & SAFETY GUARD" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Camera FOV" tag:401 state:g_camera_fov width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"FPS Unlock" tag:402 state:g_fps_unlock width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Shader Glow" tag:403 state:g_shader_glow width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Touch Boost" tag:404 state:g_touch_boost width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Xóa Log/Cache Dấu Vết" tag:407 state:g_stealth_scrub_on width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Raw Mem Patch (Kiểm tra __TEXT)" tag:406 state:g_raw_mem_patch_enabled width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Safe Guard & Restore" tag:405 state:g_safe_guard_on width:rowW]; y += 40;

    self.scrollBody.contentSize = CGSizeMake(rowW, y);

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(14, h - 68, (w - 36) / 2.0, 32);
    resetBtn.backgroundColor = [UIColor colorWithRed:0.12 green:0.58 blue:0.92 alpha:0.94];
    [resetBtn setTitle:@"RESET ACC KHÁCH" forState:UIControlStateNormal];
    [resetBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    resetBtn.layer.cornerRadius = 9;
    [resetBtn addTarget:self action:@selector(onResetGuestTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:resetBtn];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(14 + (w - 36) / 2.0 + 8, h - 68, (w - 36) / 2.0, 32);
    closeBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.18 blue:0.45 alpha:0.94];
    [closeBtn setTitle:@"ẨN MENU" forState:UIControlStateNormal];
    [closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    closeBtn.layer.cornerRadius = 9;
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:closeBtn];

    self.statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, h - 32, w - 28, 22)];
    self.statusLbl.text = @"3 ngón: Bật/Tắt | TD & Định vị địch: ON";
    self.statusLbl.textColor = [UIColor colorWithRed:0.75 green:0.98 blue:1.0 alpha:0.95];
    self.statusLbl.font = [UIFont systemFontOfSize:10];
    self.statusLbl.textAlignment = NSTextAlignmentCenter;
    [self.panelView addSubview:self.statusLbl];

    [rootVC.view addSubview:self.panelView];
    self.overlayWin.activePanel = self.panelView;

    [self fetchGitHubConfigIfNeeded];
}

- (void)addCircleSizeSliderAtY:(CGFloat)y width:(CGFloat)w {
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 38)];
    box.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.68];
    box.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 2, 130, 16)];
    lbl.text = @"Kích thước vòng ESP:";
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    [box addSubview:lbl];

    self.radiusValLbl = [[UILabel alloc] initWithFrame:CGRectMake(w - 76, 2, 66, 16)];
    self.radiusValLbl.text = [NSString stringWithFormat:@"%.0f px", g_esp_circle_radius];
    self.radiusValLbl.textColor = [UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0];
    self.radiusValLbl.font = [UIFont boldSystemFontOfSize:10];
    self.radiusValLbl.textAlignment = NSTextAlignmentRight;
    [box addSubview:self.radiusValLbl];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(10, 18, w - 20, 18)];
    sl.minimumValue = 28.0;
    sl.maximumValue = 165.0;
    sl.value = (float)g_esp_circle_radius;
    sl.minimumTrackTintColor = [UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0];
    [sl addTarget:self action:@selector(circleSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [box addSubview:sl];

    [self.scrollBody addSubview:box];
}

- (void)circleSliderChanged:(UISlider *)sender {
    g_esp_circle_radius = sender.value;
    self.radiusValLbl.text = [NSString stringWithFormat:@"%.0f px", g_esp_circle_radius];
    [self syncEspCircleOverlay];
}

- (void)fetchGitHubConfigIfNeeded {
    if (!kGitHubConfigRawURL || kGitHubConfigRawURL.length == 0) return;
    NSURL *url = [NSURL URLWithString:kGitHubConfigRawURL];
    if (!url) return;
    [[NSURLSession.sharedSession dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err || !data) return;
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![obj isKindOfClass:[NSDictionary class]]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *notice = obj[@"notice"];
            if ([notice isKindOfClass:[NSString class]] && notice.length > 0) {
                self.statusLbl.text = notice;
            }
        });
    }] resume];
}

- (void)onResetGuestTapped {
    va_reset_guest_account();
    self.statusLbl.text = @"Đã xóa dữ liệu khách — hãy mở lại app";
}

- (void)addSectionHeaderAtY:(CGFloat)y text:(NSString *)text width:(CGFloat)w {
    UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 18)];
    hdr.text = text;
    hdr.textColor = [UIColor colorWithRed:0.45 green:0.98 blue:1.0 alpha:0.95];
    hdr.font = [UIFont boldSystemFontOfSize:11];
    [self.scrollBody addSubview:hdr];
}

- (void)addSwitchRowAtY:(CGFloat)y title:(NSString *)title tag:(NSInteger)tag state:(BOOL)state width:(CGFloat)w {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 32)];
    row.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.68];
    row.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, w - 68, 32)];
    lbl.text = title;
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 56, 1, 50, 30)];
    sw.transform = CGAffineTransformMakeScale(0.78, 0.78);
    sw.tag = tag;
    sw.on = state;
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    [self.scrollBody addSubview:row];
}

- (void)switchChanged:(UISwitch *)sender {
    switch (sender.tag) {
        case 199:
            g_esp_circle = sender.on;
            [self syncEspCircleOverlay];
            break;
        case 196:
            g_td_enabled = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_TD_AUTO_TRACK, 0xD65F03C0, g_td_enabled);
            self.statusLbl.text = g_td_enabled ? @"TD Tự Động: Đang khoá mục tiêu gần nhất" : @"TD Tự Động: Tắt";
            break;
        case 198:
            g_esp_demo_targets = sender.on;
            [self syncEspCircleOverlay];
            break;
        case 197:
            g_live_entity_scan = sender.on;
            self.statusLbl.text = g_live_entity_scan
                ? (g_entity_list_ptr_offset == 0 ? @"Chưa khai báo offset entity — dùng Demo Radar" : @"Đang đọc danh sách địch theo offset")
                : @"Đã tắt Live Entity Scan";
            [self syncEspCircleOverlay];
            break;
        case 201:
            g_esp_box = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_ESP_BOX, 0xD65F03C0, g_esp_box);
            break;
        case 202:
            g_esp_line = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_ESP_LINE, 0xD65F03C0, g_esp_line);
            break;
        case 203:
            g_esp_hp = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_ESP_HP, 0xD65F03C0, g_esp_hp);
            break;
        case 204:
            g_esp_skeleton = sender.on;
            va_set_patch_state(VA_OFFSET_ESP_SKELETON, 0xD65F03C0, g_esp_skeleton);
            break;
        case 205:
            g_esp_distance = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_ESP_DISTANCE, 0xD65F03C0, g_esp_distance);
            break;
        case 301: g_aim_assist   = sender.on; va_set_patch_state(VA_OFFSET_AIM_ASSIST,      0xD65F03C0, g_aim_assist); break;
        case 302:
            g_aim_fov_ring = sender.on;
            [self syncEspCircleOverlay];
            va_set_patch_state(VA_OFFSET_AIM_FOV_RING, 0xD65F03C0, g_aim_fov_ring);
            break;
        case 303: g_aim_smooth   = sender.on; va_set_patch_state(VA_OFFSET_AIM_SMOOTH,      0xD65F03C0, g_aim_smooth); break;
        case 304: g_aim_lock     = sender.on; va_set_patch_state(VA_OFFSET_AIM_TARGET_LOCK, 0xD65F03C0, g_aim_lock); break;
        case 305: g_recoil_ctrl  = sender.on; va_set_patch_state(VA_OFFSET_RECOIL_CTRL,     0xD65F03C0, g_recoil_ctrl); break;
        case 401: g_camera_fov   = sender.on; va_set_patch_state(VA_OFFSET_CAMERA_FOV,      0xD65F03C0, g_camera_fov); break;
        case 402: g_fps_unlock   = sender.on; va_set_patch_state(VA_OFFSET_FPS_UNLOCK,      0xD65F03C0, g_fps_unlock); break;
        case 403: g_shader_glow  = sender.on; va_set_patch_state(VA_OFFSET_SHADER_GLOW,     0xD65F03C0, g_shader_glow); break;
        case 404: g_touch_boost  = sender.on; va_set_patch_state(VA_OFFSET_TOUCH_BOOST,     0xD65F03C0, g_touch_boost); break;
        case 407:
            g_stealth_scrub_on = sender.on;
            if (g_stealth_scrub_on) {
                va_clean_temp_cache_files();
                self.statusLbl.text = @"Đã dọn log/cache tạm";
            } else {
                self.statusLbl.text = @"Đã tắt dọn log/cache tự động";
            }
            break;
        case 406:
            g_raw_mem_patch_enabled = sender.on;
            self.statusLbl.text = g_raw_mem_patch_enabled
                ? @"Raw Mem Patch ON (Kiểm tra vùng __TEXT)"
                : @"Raw Mem Patch OFF (Chống văng an toàn)";
            break;
        case 405:
            g_safe_guard_on = sender.on;
            if (!g_safe_guard_on) {
                va_restore_all_patches();
                self.statusLbl.text = @"Guard OFF — Đã khôi phục byte gốc";
            } else {
                va_clean_temp_cache_files();
                self.statusLbl.text = @"Guard ON — Đã dọn cache tạm";
            }
            break;
    }
}

- (void)togglePanel {
    self.panelView.hidden = !self.panelView.hidden;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:self.overlayWin];
    CGPoint center = self.floatingBtn.center;
    center.x += delta.x;
    center.y += delta.y;
    self.floatingBtn.center = center;
    [pan setTranslation:CGPointZero inView:self.overlayWin];
}

- (NSString *)wallpaperPath {
    NSString *doc = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [doc stringByAppendingPathComponent:@"vietanh_menu_bg.png"];
}

- (UIImage *)loadSavedWallpaper {
    return [UIImage imageWithContentsOfFile:[self wallpaperPath]];
}

- (void)pickWallpaper {
    UIImage *saved = [self loadSavedWallpaper];
    if (saved) {
        self.bgImageView.image = saved;
        self.statusLbl.text = @"Đã nạp ảnh nền tùy chỉnh";
        return;
    }
    g_wallpaper_theme_idx += 1;
    self.bgImageView.image = [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    self.statusLbl.text = [NSString stringWithFormat:@"Đã đổi theme nền #%ld", (long)(g_wallpaper_theme_idx % 3) + 1];
}
@end

static void va_watch_scene_notifications(void) {
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserverForName:UISceneWillEnterForegroundNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [[VA_MenuController shared] showMenu];
    }];
    [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [[VA_MenuController shared] showMenu];
    }];
}

__attribute__((constructor))
static void va_dylib_entry(void) {
    if (va_is_debugger_present()) {
        g_raw_mem_patch_enabled = NO;
    }
    va_clean_temp_cache_files();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        va_watch_scene_notifications();
        [[VA_MenuController shared] showMenu];
    });
}
