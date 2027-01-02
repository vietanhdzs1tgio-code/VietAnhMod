#ifndef RBX_OFFSETS_H
#define RBX_OFFSETS_H

#include <cstdint>
#include <cstring>
#include <mach/mach.h>
#include <mach-o/dyld.h>
#include <mach/vm_region.h>

namespace Patterns {

    static const uint8_t LUAU_LOAD[] = {
        0xFD, 0x7B, 0xBF, 0xA9,
        0xFD, 0x03, 0x00, 0x91,
        0xF3, 0x53, 0xBF, 0xA9,
        0xF5, 0x7B, 0xBF, 0xA9,
        0xF7, 0x03, 0x00, 0xAA
    };
    static const uint8_t LUAU_LOAD_MASK[] = {
        1,1,1,1, 1,0,0,1, 1,1,1,1, 1,1,1,1, 1,1,1,0
    };

    static const uint8_t LUA_NEWTHREAD[] = {
        0xFD, 0x7B, 0xBF, 0xA9,
        0xFD, 0x03, 0x00, 0x91,
        0xF3, 0x53, 0xBF, 0xA9,
        0xF5, 0x7B, 0xBF, 0xA9
    };
    static const uint8_t LUA_NEWTHREAD_MASK[] = {
        1,1,1,1, 1,0,0,1, 1,1,1,1, 1,1,1,1
    };
}

// Scan loaded Mach-O image for a byte pattern. Returns address or 0.
static inline uintptr_t scan_pattern(const uint8_t* pattern,
                                     const uint8_t* mask,
                                     size_t len,
                                     const char* imageName) {
    uint32_t count = _dyld_image_count();
    uintptr_t base = 0;

    for (uint32_t i = 0; i < count; i++) {
        const char* name = _dyld_get_image_name(i);
        if (name && strstr(name, imageName)) {
            base = (uintptr_t)_dyld_get_image_header(i);
            break;
        }
    }
    if (!base) return 0;

    // Check region protections — only scan executable segments.
    const uint8_t* p = (const uint8_t*)base;
    size_t scanLen = 0x2000000;

    for (size_t i = 0; i < scanLen - len; i += 4) {
        bool match = true;
        for (size_t j = 0; j < len; j++) {
            if (mask[j] && p[i + j] != pattern[j]) {
                match = false;
                break;
            }
        }
        if (match) return (uintptr_t)(p + i);
    }
    return 0;
}

#endif
