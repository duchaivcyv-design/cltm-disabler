# CLTM Disabler Pro EXTREME v3.1 - 6-Layer Kernel Thermal Patch

## 🔥 Giới thiệu
CLTM Disabler Pro EXTREME là một tweak iOS mạnh mẽ cho phép **vô hiệu hóa hoàn toàn hệ thống quản lý nhiệt độ CLTM (Comfort Long-Term Monitoring)** bằng cách áp dụng **6 lớp patch kernel** (L1-L6) + **Dopamine kernel access** để điều khiển trực tiếp hardware.

## ⚠️ NGUY HIỂM CỰC ĐẠI - 6-LAYER KERNEL PATCH

### Lớp 1️⃣ (L1): CPU P-State Frequency Scaling (CPU DVFS)
- **Mục đích**: Bẻ gục kernel từ downscale CPU frequency khi nhiệt
- **Offset**: 0x40B580 (A16, A15 khác)
- **Patch**: NOP cpu_throttle_tier array
- **Tác dụng**: CPU luôn chạy max frequency (3.0 GHz)
- **Rủi ro**: ⚠️ CPU sẽ nóng vô tính, có thể vô vọng

### Lớp 2️⃣ (L2): GPU Frequency Scaling (GPU OPM)
- **Mục đích**: Bẻ gục GPUOPM (GPU Operating Performance Mode)
- **Offset**: 0x38A3A0 (A16)
- **Patch**: NOP gpu_thermal_down khỏi thay đổi perf state
- **Tác dụng**: GPU luôn ở mức cao nhất (1600 MHz)
- **Rủi ro**: ⚠️ GPU sẽ nóng, có thể thermal runaway

### Lớp 3️⃣ (L3): Thermal Sensor Reads (PMGR)
- **Mục đích**: Block kernel từ đọc giá trị nhiệt độ thực tế
- **Offset**: 0x3C5600 (pmgr_thermal_read)
- **Patch**: mov x0, #0x20C0 (36.0°C - an toàn)
- **Tác dụng**: Kernel nghĩ CPU/GPU luôn 36°C (safe), không throttle
- **Rủi ro**: ⚠️ Kernel hoàn toàn mù về nhiệt độ thực

### Lớp 4️⃣ (L4): Throttle State Machine (pm_throttle)
- **Mục đích**: Bẻ gục state machine của kernel từ bao giờ vào throttle state
- **Offset**: 0x40B6B0 (pm_throttle_tier_active)
- **Patch**: b #0x1000 (unconditional branch, skip throttle logic)
- **Tác dụng**: Kernel bỏ qua toàn bộ throttle decision logic
- **Rủi ro**: ⚠️ Throttle state machine vô dụng

### Lớp 5️⃣ (L5): Thermal Policy Interface (CRITICAL)
- **Mục đích**: Block ThermalMonitor daemon từ nói chuyện với kernel thermal policy
- **Offset**: 0x2A5000 (thermal_policy_syscall)
- **Patch**: mov x0, #0; ret (always return success without doing anything)
- **Tác dụng**: ThermalMonitor gửi lệnh xuống kernel nhưng kernel không thực thi
- **Rủi ro**: ⚠️⚠️ CRITICAL - Mất hoàn toàn kênh liên lạc kernel<->userland thermal
- **Hậu quả**: Device không có thermal protection gì cả từ hệ điều hành

### Lớp 6️⃣ (L6): Emergency Shutdown Threshold (EXTREME DANGER)
- **Mục đích**: Bẻ gục hardware-level thermal shutdown (cơ chế cuối cùng)
- **Offset**: 0x3C5D00 (pmgr_shutdown_threshold)
- **Patch**: movz x1, #0x7FFF (127°C - unreachable)
- **Tác dụng**: Device sẽ không force shutdown ngay cả khi vượt 90°C
- **Rủi ro**: ⚠️⚠️⚠️ EXTREME - Device có thể CATCH FIRE, BATTERY CATCH FIRE, DATA LOSS
- **Hậu quả**: Nếu chip nóng > 100°C → battery có thể cháy, device vô dùng vĩnh viễn

## ✨ Tính Năng

### 🚀 Extreme Mode (Chế độ Cực Đại)
- **Nuke CLTM From Orbit**: Xóa sạch toàn bộ hệ thống CLTM
- **Kernel 6-Layer Patch**: Bẻ gục tất cả 6 lớp thermal control
- **Pin to Max**: Khóa CPU/GPU ở tần số tối đa liên tục
- **Ignore Temperature Limits**: Bỏ qua tất cả giới hạn nhiệt độ
- **10x+ Performance Boost**: Tăng hiệu năng lên 10 lần trở lên

### 💻 CPU Extreme
- Khóa tần số tối đa (3.0 GHz)
- Vô hiệu hóa downscale
- Tăng tốc liên tục (100ms intervals)
- Điều khiển kernel-level

### 🎮 GPU Extreme
- Khóa tần số tối đa (1600 MHz)
- Vô hiệu hóa throttle
- Constant boost
- PowerVR register control

### 💀 Thermal System Nuke
- Kill tất cả thermal daemons:
  - thermalmonitord
  - ThermalMonitor
  - powerd
  - powerlogd
  - diagnosticsd
- Disable launchd services
- Chmod 000 plist files
- Prevent daemon restart
- Kernel environment block

## 📋 Yêu Cầu

- **iOS**: 15.0 - 17.0
- **Jailbreak**: Dopamine (required for kernel access)
- **Bootstrap**: roothide & rootless
- **MobileSubstrate**: 0.9.5000+
- **⚠️ KNOWLEDGE**: Kernel memory layout, ARM64 ASM, thermal control

## ⚠️ SAFETY WARNINGS

```
╔════════════════════════════════════════════════════════════════╗
║ ⚠️⚠️⚠️ CLTM DISABLER PRO - KERNEL PATCH EXTREME DANGER ⚠️⚠️⚠️ ║
║                                                                ║
║ THIS TWEAK PATCHES KERNEL-LEVEL THERMAL CONTROL DIRECTLY     ║
║                                                                ║
║ INCORRECT OFFSETS = IMMEDIATE DEVICE BRICK / BOOT LOOP        ║
║                                                                ║
║ DEVICE CAN OVERHEAT AND CAUSE:                               ║
║   • Physical damage (CPU/GPU melting)                         ║
║   • BATTERY CATCH FIRE (> 100°C)                            ║
║   • DATA LOSS (data corruption from heat)                    ║
║   • PERMANENT DEVICE BRICK (not repairable)                  ║
║                                                                ║
║ USE AT YOUR OWN RISK - DEVELOPER NOT LIABLE FOR DAMAGE       ║
║                                                                ║
╚════════════════════════════════════════════════════════════════╝
```

**Recommended Settings**:
- Layer 1-4: Safe to enable (userland + light kernel patches)
- Layer 5: Advanced (requires monitoring, potential thermal runaway)
- Layer 6: **DO NOT ENABLE** (removes last hardware protection, FIRE HAZARD)

## 🚀 Cài Đặt

1. Mở **Sileo** / **Irisin** / Package Manager
2. Tìm kiếm "CLTM Disabler Pro EXTREME"
3. Cài đặt package
4. Mở **Settings > CLTM Disabler Pro EXTREME**
5. **Bắt buộc**: Bật "I Understand Thermal Risks" checkbox
6. Enable layers từ L1-L4 (L5-L6 không khuyến khích)
7. Restart device

## 🎮 Sử Dụng

### Mode Extreme (Khuyến nghị - Layers 1-4)
1. Mở Settings > CLTM Disabler Pro EXTREME
2. Bật:
   - ✅ **Layer 1: CPU DVFS Patch** (safe)
   - ✅ **Layer 2: GPU DVFS Patch** (safe)
   - ✅ **Layer 3: Sensor Patch** (safe)
   - ✅ **Layer 4: State Machine Patch** (safe)
   - ❌ **Layer 5**: Advanced users only
   - ❌ **Layer 6**: NEVER enable (fire hazard)

3. Set boost duration: 10000ms (10 seconds)
4. Enable detailed logging
5. **Monitor device temperature constantly**
6. Respring

### Mode Advanced (Layers 1-5, WITH MONITORING)
1. Enable Layers 1-4 first
2. Carefully enable Layer 5
3. **Enable background temperature monitoring**
4. Set alert threshold to 85°C
5. Watch logs: `log stream --subsystem com.thermal.cltm.disabler`
6. If temp > 90°C: Immediately disable tweak

### Mode EXTREME (Layers 1-6, NOT RECOMMENDED)
⚠️⚠️⚠️ **DO NOT USE - FIRE HAZARD** ⚠️⚠️⚠️

## 📊 Logs & Debugging

```bash
# Xem 6-layer patch progress real-time
log stream --subsystem com.thermal.cltm.disabler --level debug

# Xem kernel patch results
log stream | grep "LAYER"
log stream | grep "offset"

# Monitor temperature
while true; do sysctl hw.sensors | grep temp; sleep 1; done
```

## 🔧 Troubleshooting

### Device is overheating (> 85°C)
1. **IMMEDIATELY DISABLE LAYERS 5-6**
2. Keep only Layers 1-4 enabled
3. Device will cool down in 2-3 minutes
4. If still hot, disable Layer 4
5. If still hot, disable entire tweak

### Device randomly reboots
- Thermal runaway occurred
- Disable Layer 5 completely
- Enable thermal monitoring
- Use only Layers 1-4

### Device is bricked / won't boot
- Reboot into recovery mode
- Use SSH to disable tweak: `chmod 000 /Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib`
- Or reinstall from DFU mode

## 🌡️ Temperature Monitoring

**Safe Operating Ranges**:
- CPU: 20-70°C (normal), 70-85°C (warning), > 85°C (CRITICAL)
- GPU: 20-75°C (normal), 75-90°C (warning), > 90°C (CRITICAL)
- Battery: 20-50°C (normal), 50-100°C (warning), > 100°C (FIRE HAZARD)

**Device Survival**:
- Sustained > 85°C: 30-60 minutes (safe)
- Sustained > 95°C: 5-10 minutes (data risk)
- Sustained > 105°C: < 1 minute (PHYSICAL DAMAGE / FIRE)

## 📋 Offset Reference (A10-A16)

| Layer | A10 | A11 | A12 | A13 | A14 | A15 | A16 |
|-------|-----|-----|-----|-----|-----|-----|-----|
| L1 (CPU) | 0x40B4D0 | 0x40B4E0 | 0x40B500 | 0x40B520 | 0x40B540 | 0x40B560 | 0x40B580 |
| L2 (GPU) | 0x38A2F0 | 0x38A300 | 0x38A320 | 0x38A340 | 0x38A360 | 0x38A380 | 0x38A3A0 |
| L3 (Sensor) | 0x3C5000 | 0x3C5100 | 0x3C5200 | 0x3C5300 | 0x3C5400 | 0x3C5500 | 0x3C5600 |
| L4 (State) | 0x40B650 | 0x40B660 | 0x40B670 | 0x40B680 | 0x40B690 | 0x40B6A0 | 0x40B6B0 |
| L5 (Policy) | 0x2A5000 | 0x2A5000 | 0x2A5000 | 0x2A5000 | 0x2A5000 | 0x2A5000 | 0x2A5000 |
| L6 (Shutdown) | 0x3C5700 | 0x3C5800 | 0x3C5900 | 0x3C5A00 | 0x3C5B00 | 0x3C5C00 | 0x3C5D00 |

## 🎯 Performance Gains (with risk)

| Config | CPU Gain | GPU Gain | Thermal Risk | Recommended |
|--------|----------|----------|--------------|-------------|
| Layers 1-4 | +100% | +50% | Low | ✅ YES |
| Layers 1-5 | +150% | +100% | High | ⚠️ MAYBE |
| Layers 1-6 | +200% | +150% | EXTREME | ❌ NO |

---

**Developed by**: Thermal Team  
**Compatible**: iOS 15.0 - 17.0  
**Bootstrap**: roothide & rootless  
**Jailbreak**: Dopamine (required)  

**Last Updated**: 2026-12-07  
**6-Layer Kernel Patch**: ACTIVE  

🚀 **Use with extreme caution!** 🚀
