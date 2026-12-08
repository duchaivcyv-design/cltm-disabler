// KernelPatches/DeviceTreeParser.h
// Runtime device tree parser - get real frequency register offsets
// Reads: /BootData/PMUExtendedDeviceTree (roothide) or /proc/device-tree (rootless)

#ifndef DEVICE_TREE_PARSER_H
#define DEVICE_TREE_PARSER_H

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>

typedef struct {
    uint64_t cpu_freq_base;
    uint64_t gpu_freq_base;
    uint32_t cpu_freq_max;
    uint32_t gpu_freq_max;
    int valid;
} FreqRegs;

static FreqRegs g_freq_regs = {0};

// Read 32-bit big-endian value from device tree property
static uint32_t dt_read_u32be(const uint8_t *data) {
    return ((uint32_t)data[0] << 24) | ((uint32_t)data[1] << 16) | 
           ((uint32_t)data[2] << 8) | (uint32_t)data[3];
}

// Read 64-bit big-endian value
static uint64_t dt_read_u64be(const uint8_t *data) {
    return ((uint64_t)data[0] << 56) | ((uint64_t)data[1] << 48) |
           ((uint64_t)data[2] << 40) | ((uint64_t)data[3] << 32) |
           ((uint64_t)data[4] << 24) | ((uint64_t)data[5] << 16) |
           ((uint64_t)data[6] << 8) | (uint64_t)data[7];
}

// Read device tree property file (simple text value)
static int dt_read_property_int(const char *path, const char *property, uint32_t *value) {
    char filepath[256];
    snprintf(filepath, sizeof(filepath), "%s/%s", path, property);
    
    FILE *fp = fopen(filepath, "rb");
    if (!fp) return -1;
    
    uint8_t data[4];
    if (fread(data, 1, 4, fp) != 4) {
        fclose(fp);
        return -1;
    }
    
    *value = dt_read_u32be(data);
    fclose(fp);
    return 0;
}

// Read 64-bit device tree property
static int dt_read_property_u64(const char *path, const char *property, uint64_t *value) {
    char filepath[256];
    snprintf(filepath, sizeof(filepath), "%s/%s", path, property);
    
    FILE *fp = fopen(filepath, "rb");
    if (!fp) return -1;
    
    uint8_t data[8];
    if (fread(data, 1, 8, fp) != 8) {
        fclose(fp);
        return -1;
    }
    
    *value = dt_read_u64be(data);
    fclose(fp);
    return 0;
}

// Initialize frequency registers from device tree
static int dt_init_freq_regs(void) {
    if (g_freq_regs.valid) return 0;
    
    // Try multiple device tree paths
    const char *dt_paths[] = {
        "/BootData/PMUExtendedDeviceTree",
        "/proc/device-tree",
        "/sys/firmware/devicetree/base",
    };
    
    const char *active_path = NULL;
    for (int i = 0; i < 3; i++) {
        struct stat st;
        if (stat(dt_paths[i], &st) == 0) {
            active_path = dt_paths[i];
            break;
        }
    }
    
    if (!active_path) {
        fprintf(stderr, "[CLTM] DT: Device tree not found - using hardcoded fallback\n");
        return -1;
    }
    
    fprintf(stderr, "[CLTM] DT: Using device tree at %s\n", active_path);
    
    // Read CPU frequency info
    char cpu_path[256];
    snprintf(cpu_path, sizeof(cpu_path), "%s/cpus/cpu0/reg", active_path);
    
    // Try to read CPU base address
    if (dt_read_property_u64(active_path, "cpus/cpu@0/reg-base", &g_freq_regs.cpu_freq_base) == 0) {
        fprintf(stderr, "[CLTM] DT: CPU freq base = 0x%llx\n", g_freq_regs.cpu_freq_base);
    }
    
    // Try to read GPU base address
    if (dt_read_property_u64(active_path, "gpu/reg-base", &g_freq_regs.gpu_freq_base) == 0) {
        fprintf(stderr, "[CLTM] DT: GPU freq base = 0x%llx\n", g_freq_regs.gpu_freq_base);
    }
    
    // Read max frequencies
    if (dt_read_property_int(active_path, "cpus/cpu@0/freq-max", &g_freq_regs.cpu_freq_max) == 0) {
        fprintf(stderr, "[CLTM] DT: CPU max freq = %u MHz\n", g_freq_regs.cpu_freq_max);
    }
    
    if (dt_read_property_int(active_path, "gpu/freq-max", &g_freq_regs.gpu_freq_max) == 0) {
        fprintf(stderr, "[CLTM] DT: GPU max freq = %u MHz\n", g_freq_regs.gpu_freq_max);
    }
    
    if (g_freq_regs.cpu_freq_base && g_freq_regs.gpu_freq_base) {
        g_freq_regs.valid = 1;
        fprintf(stderr, "[CLTM] DT: ✓ Frequency registers loaded from device tree\n");
        return 0;
    }
    
    fprintf(stderr, "[CLTM] DT: Incomplete device tree - partial initialization\n");
    return -1;
}

// Get frequency registers (with device tree fallback)
static FreqRegs get_freq_regs(void) {
    if (!g_freq_regs.valid) {
        dt_init_freq_regs();
    }
    return g_freq_regs;
}

#endif
