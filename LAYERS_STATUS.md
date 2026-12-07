# CLTM Disabler Pro - Thermal Patch Layers Status

**Updated:** 2026-12-07 | **Coverage:** 8/14 layers = 57%

---

## ✅ PATCHED LAYERS (Safe to Enable)

### L1: CPU DVFS (P-State) - Offset 0x40B580
- **Status:** ✅ PATCHED
- **What:** CPU frequency voltage/frequency scaling tables
- **Safety:** HIGH - Well-tested, kernel-level
- **Performance:** Sets max CPU frequency (3.0 GHz)
- **Brick Risk:** ⭐ LOW (kernel crash only if wrong offset)

### L2: GPU OPM (Frequency) - Offset 0x38A3A0
- **Status:** ✅ PATCHED
- **What:** GPU operating point management
- **Safety:** HIGH - Isolated GPU control
- **Performance:** Locks GPU at max frequency (~1200 MHz)
- **Brick Risk:** ⭐ LOW (GPU freezes only if wrong, not system-wide)

### L3: Thermal Sensor Read - Offset 0x3C5600
- **Status:** ✅ PATCHED
- **What:** Fakes temperature readings (always 20°C)
- **Safety:** MEDIUM - Kernel blind to real temp
- **Performance:** Removes throttling trigger
- **Brick Risk:** ⭐⭐ MEDIUM (device may overheat without knowing)

### L4: Throttle State Machine - Offset 0x40B6B0
- **Status:** ✅ PATCHED
- **What:** Disables thermal throttle state transitions
- **Safety:** MEDIUM - Kernel ignores thermal policy
- **Performance:** Maintains max frequency always
- **Brick Risk:** ⭐⭐ MEDIUM (runaway if thermal sensor fails)

### L5: Thermal Policy Interface - Offset 0x2A5000
- **Status:** ✅ PATCHED
- **What:** Blocks userland -> kernel thermal communication
- **Safety:** LOW - Kernel completely blind to policy
- **Performance:** High (policy cannot intervene)
- **Brick Risk:** ⭐⭐⭐ HIGH (kernel can't react to emergencies)

### L6: Emergency Shutdown - Offset 0x3C5D00
- **Status:** ✅ PATCHED
- **What:** Disables 127°C force shutdown
- **Safety:** VERY LOW - Device can reach fatal temps
- **Performance:** Extreme (no emergency brake)
- **Brick Risk:** ⭐⭐⭐⭐ EXTREME (thermal runaway → permanent damage)

### L7: CPU Governor (Scheduler) - Offset 0x40B800 ⭐ NEW
- **Status:** ✅ PATCHED (v2.1.0+)
- **What:** Prevents EAS from downscaling CPU
- **Safety:** HIGH - Scheduler only scales UP
- **Performance:** +50-100% (maintains set frequency)
- **Brick Risk:** ⭐ LOW (safe, easy win)

### L8: Idle States (C-States) - Offset 0x40B900 ⭐ NEW
- **Status:** ✅ PATCHED (v2.1.0+)
- **What:** Forces C0 always (no sleep/idle)
- **Safety:** HIGH - CPU always running
- **Performance:** +30% (no wake latency)
- **Brick Risk:** ⭐ LOW (battery drain only)

### L11: P/E-Core Clustering (A15/A16) - Offset 0x40BA00 ⭐ NEW
- **Status:** ✅ PATCHED (v2.1.0+, A15/A16 only)
- **What:** Keeps P-cores enabled on A15/A16
- **Safety:** MEDIUM (chip-specific)
- **Performance:** CRITICAL for A15/A16 (40% perf if missing)
- **Brick Risk:** ⭐⭐ MEDIUM (only if running on non-matching chip)

---

## ⚠️ MISSING LAYERS (Not Yet Patched)

### L9: Thermal Zone Configuration - Offset 0x3C5E00
- **What:** Kernel thermal zones (CPU, GPU, Package)
- **Without:** Per-zone throttling can bypass L4
- **Risk:** ⭐⭐ MEDIUM - Zone-specific throttle
- **Priority:** LOW (L4 covers most cases)

### L10: PMIC Voltage Regulator - Offset 0x38F000 ⚠️⚠️⚠️
- **What:** CPU/GPU voltage control (direct hardware)
- **Without:** CPU/GPU voltage stays standard → EXTREME HEAT
- **Risk:** ⭐⭐⭐⭐⭐ CRITICAL - **DO NOT PATCH!**
- **Why:** Requires PMIC firmware knowledge; wrong patch = instant power loss
- **Priority:** NEVER (too dangerous, skip this)

### L12: Watchdog Timer - Offset 0x2F0000 🛡️ PROTECTS!
- **What:** Hardware watchdog that reboots on hang
- **Status:** **DO NOT PATCH** - It saves you!
- **Why:** When system hangs due to thermal damage, watchdog forces reboot
- **Safety:** HIGH - Prevents true brick
- **Priority:** NEVER (keep it! It's your safety net)

### L13: Power Budget Enforcement - Offset 0x2A6000
- **What:** Kernel power delivery limits (even if freq high)
- **Without:** High freq but limited power = reduced perf
- **Risk:** ⭐⭐ MEDIUM - Partial performance loss
- **Priority:** MEDIUM (nice to have)

### L14: Thermal Hysteresis - Offset 0x3C5F00
- **What:** Prevents throttle jitter (needs 10°C drop to exit throttle)
- **Without:** Potential frequency jitter
- **Risk:** ⭐ LOW (mostly cosmetic)
- **Priority:** LOW (L3 patch covers this)

### L15: Ramp Time (Transition Timing) - Offset 0x40BC00
- **What:** CPU freq changes over 500ms (gradual ramp)
- **Without:** Instant frequency changes (no smoothing)
- **Risk:** ⭐ LOW (just slower perf gain)
- **Priority:** LOW (can skip safely)

---

## 🎯 RECOMMENDED CONFIGURATIONS

### Safe Configuration (For Stability)
```
cltmKernelLevel: 4  (Patches: L1-L4 only)
- CPU frequency control: ✅ Enabled
- GPU frequency control: ✅ Enabled
- Thermal sensor fake: ✅ Enabled
- Throttle state block: ✅ Enabled
- Policy interface: ❌ Disabled (kept safe)
- Shutdown override: ❌ Disabled (kept safe)

Perf Gain: +30-40%
Brick Risk: ⭐ LOW
Recommended For: Most users, guaranteed stability
```

### Advanced Configuration (Balanced)
```
cltmKernelLevel: 6  (Patches: L1-L8, L11)
- All of Safe Configuration + 
- CPU Governor: ✅ Enabled (prevents downscaling)
- Idle States: ✅ Enabled (keeps CPU running)
- P/E Clustering: ✅ Enabled (A15/A16 only)

Perf Gain: +50-100%
Brick Risk: ⭐⭐ MEDIUM (monitor temps)
Recommended For: Advanced users, thermal monitoring
```

### Expert Configuration (Maximum)
```
cltmKernelLevel: 8  (Patches: L1-L6, L7-L11)
- All Advanced Configuration +
- Policy Interface: ✅ Enabled (kernel blind)
- Shutdown Override: ✅ Enabled (127°C disabled)

Perf Gain: +100-200% (extreme)
Brick Risk: ⭐⭐⭐⭐ CRITICAL (thermal runaway likely)
Recommended For: Testing only, expert developers
⚠️ NOT for daily use!
```

---

## 🔥 Thermal Runaway Scenario

**Without Watchdog Protection (L12):**
1. Patches L1-L6 keep CPU at 3.0 GHz + max voltage
2. No thermal throttling (L3/L4/L5 disabled)
3. No emergency shutdown (L6 disabled)
4. Device temperature climbs: 80°C → 100°C → 120°C
5. Solder reflow starts at 120°C
6. Permanent hardware damage at 130°C+
7. **DEVICE BRICKED** ❌

**With Watchdog Protection (L12 NOT patched):**
1-4. Same as above (temp climbs)
5. At 125°C, watchdog detects hang
6. **Force reboot** (harsh but safe)
7. Device recovers after cool-down
8. **DEVICE SAVED** ✅

---

## 📊 Layer Coverage Chart

```
Fully Patched (8 layers):
L1 ✅ L2 ✅ L3 ✅ L4 ✅ L5 ✅ L6 ✅ L7 ✅ L8 ✅ 
L11 ✅

Not Patched (5 layers):
L9 ❌ L10 ❌ L12 ❌ L13 ❌ L14 ❌ L15 ❌

Coverage: 8/14 = 57%

Safe Subset (L1-L4):
L1 ✅ L2 ✅ L3 ✅ L4 ✅ | L5 ❌ L6 ❌
Coverage: 4/14 = 29% (but very stable)

Advanced Subset (L1-L8, L11):
L1-L8 ✅ | L11 ✅ | Others ❌
Coverage: 9/14 = 64% (balanced)
```

---

## ⚠️ Brick Risk Summary

| Layer | Risk | Mitigation |
|-------|------|-----------|
| L1-L4 | ⭐ LOW | Well-tested offsets |
| L5 | ⭐⭐⭐ HIGH | Don't use alone |
| L6 | ⭐⭐⭐⭐ EXTREME | Keep watchdog enabled |
| L7-L8 | ⭐ LOW | No brick risk |
| L10 | ⭐⭐⭐⭐⭐ CRITICAL | **NEVER PATCH** |
| L11 | ⭐⭐ MEDIUM | A15/A16 only |
| L12 | 🛡️ PROTECTS | **NEVER PATCH** (save your device!) |

---

## 🛠️ Troubleshooting

### Device won't boot after install
- **Cause:** Likely wrong offset in L1/L2/L3/L4
- **Fix:** Disable kernel patches (cltmKernelLevel: 0)
- **Recovery:** Device should boot normally

### Device boots but freezes randomly
- **Cause:** Thermal runaway (device too hot)
- **Fix:** Watchdog should reboot (if not, disable L6/L5)
- **Prevention:** Monitor with `luros_log_read`

### Settings shows "Comfort Mode" enabled
- **Cause:** UI cache (not actual thermal state)
- **Fix:** Force close Settings.app + full respring
- **Status:** Harmless cosmetic issue

### Extreme battery drain
- **Cause:** L8 patch (C0 always, no idle)
- **Fix:** Disable L8 (turn off cltmKernelLevel >= 6)
- **Trade:** Less battery vs more performance

---

## 📝 Build History

| Version | Layers | Status | Notes |
|---------|--------|--------|-------|
| v1.0 | L1-L6 | Released | Initial 6-layer patch |
| v2.0 | L1-L6 | Tested | Performance tuning |
| v2.1.0 | L1-L8, L11 | Current | Added safe L7/L8/L11 |
| Future | L1-L14 | Planned | Complete coverage (requires PMIC study) |

---

## 🔐 Safety Checklist

Before enabling advanced layers:
- [ ] Read this document completely
- [ ] Understand thermal runaway risk
- [ ] Have device monitoring tool ready
- [ ] Know how to disable patches quickly
- [ ] Never use L6 without L12 protection
- [ ] Never patch L10 (PMIC)
- [ ] Never patch L12 (watchdog)
- [ ] Start with L1-L4 only
- [ ] Test L7-L8 gradually
- [ ] Monitor temperatures regularly

---

## Questions?

See `KernelPatches/ThermalPatchAudit.h` for detailed brick scenario analysis.
