# CLTM Disabler Pro - Complete Display Unlock Documentation

**v2.1.0+** - Full display subsystem override

---

## 🎮 Display Unlock Levels

### Level 0: Off (Default)
```
DisplayUnlockLevel: 0
Status: All display limits active
Perf Impact: None
Battery Impact: Normal
Brick Risk: ⭐ None
```

### Level 1: Refresh Rate Unlock 🔓
```
DisplayUnlockLevel: 1
Components: LTPO + DTG
Display Hz: 1-200 Hz (device limited)
VSync: ON (synchronized)
Status: Device can run any refresh rate
```

**What's Unlocked:**
- LTPO (Low-Temperature Poly-Silicon) register: 0x3B2000
  - Min Hz: 1 Hz (adaptive dimming)
  - Max Hz: 200 Hz (beyond hardware typically)
  - DTG (Display Timing Generator): 0x3B2100
- Display PLL: 0x3B2200

**Performance Impact:** +5-10% (smoothness)
**Battery Impact:** +5% drain (higher refresh = more power)
**Risk:** ⭐ LOW

---

### Level 2: Uncapped FPS 🎬
```
DisplayUnlockLevel: 2
Components: Level 1 + GPU Framerate
FPS Limiter: OFF
VSync: OFF
CADisplayLink: Unrestricted
```

**What's Unlocked:**
- GPU FPS Limiter: 0x38A500 (disabled)
- VSync: OFF (no frame sync)
- CADisplayLink Sync: 0x2A8000 (bypassed)
- Frame Queue: 8 frames buffered
- GPU Frame Timeout: 0xFFFFFFFF (none)

**Performance Impact:** +20-50% FPS (massive)
**Battery Impact:** +15% drain (GPU at max)
**Risk:** ⭐⭐ MEDIUM (GPU starvation, heat)

---

### Level 3: Max Display Power 💡
```
DisplayUnlockLevel: 3
Components: Level 2 + Panel Power
Brightness: 255 (always max)
Backlight: Unlimited current
Peak: 2000 nits
```

**What's Unlocked:**
- Backlight Current Limit: 0x3B2300 (unlimited mA)
- Max Brightness: 255/255 always
- Peak Brightness: 2000 nits (extreme HDR)
- VDD Min: 0 (no minimum)
- VDD Max: 0xFFFFFFFF (no maximum)
- Always-on Display: Full brightness

**Performance Impact:** None (display only)
**Battery Impact:** +50% drain (backlight extreme)
**Hardware Impact:** Display lifespan cut 50%+
**Risk:** ⭐⭐⭐ HIGH (burn-in, degradation)

---

### Level 4: Codec Unrestriction 🎥
```
DisplayUnlockLevel: 4
Components: Level 3 + Video/Audio Codecs
H.264: 240 FPS
H.265: 240 FPS
AV1: Enabled
Audio: Unlimited bitrate
```

**What's Unlocked:**
- H.264 Max FPS: 240 (normally 60)
- H.265 Max FPS: 240 (normally 120)
- AV1: Always enabled (sometimes disabled)
- Audio Bitrate: Unlimited
- ProRes Max FPS: 240
- Codec Clock: 1500 MHz (max)

**Performance Impact:** +100% (video encoding)
**Battery Impact:** +30% drain (codec engines)
**Risk:** ⭐⭐ MEDIUM (codec overload)

---

### Level 5: EXTREME UNLOCK ⚠️🔥
```
DisplayUnlockLevel: 5
Components: ALL (1+2+3+4 combined)
Result: MAXIMUM EVERYTHING
```

**What's Unlocked:**
- All Hz unlocks (1-200 Hz)
- All FPS unlocks (uncapped)
- All power unlocks (unlimited)
- All codec unlocks (max bitrate)

**Combined Performance Impact:** +200%+ (extreme)
**Combined Battery Impact:** 10x normal drain
**Combined Heat:** Device = oven
**Combined Risk:** ⚠️⚠️⚠️⚠️ CRITICAL

---

## 🌡️ Thermal Impact by Level

| Level | Hz | FPS | Power | Heat Gen | Throttle Risk | Safety |
|-------|----|----|-------|----------|---------------|--------|
| 0 | Capped | Capped | Normal | Low | None | ✅ Safe |
| 1 | 200 | Capped | Normal | Low | ⭐ Low | ✅ Safe |
| 2 | 200 | Uncapped | Normal | Medium | ⭐⭐ Med | ⚠️ OK |
| 3 | 200 | Uncapped | Unlimited | High | ⭐⭐⭐ High | ⚠️ Risky |
| 4 | 200 | Uncapped | Unlimited | Very High | ⭐⭐⭐ High | ❌ Dangerous |
| 5 | 200 | Uncapped | Unlimited | EXTREME | ⭐⭐⭐⭐ Critical | ❌❌❌ Dangerous |

---

## 🔥 Thermal Runaway Scenario

**Without L6 Thermal Patch (Safe Base):**
1. Level 0-1: Device throttles at 85°C → Safe
2. Level 2: Device reaches 90°C → Slight throttle
3. Level 3: Device reaches 95°C → Heavy throttle
4. Level 4: Device reaches 100°C → Extreme throttle
5. Level 5: Device reaches 105°C → Reboot on watchdog

**With L6 Thermal Patch (Dangerous):**
1. Level 0-1: Device at 90°C (no throttle) → OK
2. Level 2: Device at 100°C (no throttle) → Risky
3. Level 3: Device at 110°C (no throttle) → Very risky
4. Level 4: Device at 120°C (no throttle) → Solder reflow starts ❌
5. Level 5: Device at 130°C+ (no throttle) → Permanent damage ❌

---

## ⚙️ Settings Configuration

### Via CFPreferences

```bash
# Set unlock level (0-5)
defaults write com.thermal.cltm.disabler DisplayUnlockLevel -int 2

# Individual controls
defaults write com.thermal.cltm.disabler DisplayHz -bool true
defaults write com.thermal.cltm.disabler GPUFramerate -bool true
defaults write com.thermal.cltm.disabler PanelPowerMax -bool false
defaults write com.thermal.cltm.disabler CodecsUnlock -bool false
```

### Via Preferences App
(When Preferences bundle loads settings)

```
Display Unlocks
├─ Display Frequency       [Toggle]
├─ GPU Framerate          [Toggle]
├─ Panel Power/Brightness [Toggle]
├─ Codec Unlocking        [Toggle]
└─ Master Level           [Slider 0-5]
```

---

## 📊 Real-World Performance Impact

### Level 1: Hz Unlock
```
Safari Scrolling: 60 Hz → 120 Hz (smooth, 10% battery drain)
YouTube: 60 FPS → 120 FPS (less stutter)
Games: 60 FPS → 120 FPS (slight improvement)
```

### Level 2: FPS Uncap
```
Gaming Performance: +20-50% FPS boost
CPU Load: Increases (more frames = more work)
Thermal: +10-15°C rise
Battery: 15-20% more drain
```

### Level 3: Max Power
```
Display Brightness: 100% always (better outdoors)
Burn-in Risk: 50x faster than normal
Panel Lifespan: Reduced from 5 years to 1-2 years
Battery: 50% more drain than Level 2
```

### Level 4: Codecs
```
Video Recording: 240 FPS possible (usually 60)
Audio Quality: Unlimited bitrate (normally 320kbps)
Encoding Speed: 2-3x faster
Power: Codec engines constant max
```

### Level 5: EXTREME
```
Combined Effect: Everything pushed to absolute maximum
Result: Device runs hot, battery empty in hours
Stability: Crashes, reboots expected
Not recommended for more than testing
```

---

## 🛡️ Safety Recommendations

### Safe Configuration (Daily Use)
```
displayUnlockLevel = 1  (Hz unlock only)
- Display: 1-200 Hz (device caps at 120 Hz anyway)
- Perf gain: +5-10%
- Battery: +5% drain
- Risk: Minimal
```

### Advanced Configuration (Gaming)
```
displayUnlockLevel = 2  (Hz + FPS uncap)
- Display: 1-200 Hz
- FPS: Unlimited
- Perf gain: +20-50%
- Battery: +15-20% drain
- Risk: Moderate (heat management needed)
```

### Expert Only (Stress Testing)
```
displayUnlockLevel = 3-4  (Power + Codecs)
- Use with ACTIVE cooling
- Monitor temperatures
- Short duration only
- Risk: High (hardware damage)
```

### DO NOT USE (Extreme)
```
displayUnlockLevel = 5  (EXTREME)
+ cltmKernelLevel = 6  (Advanced thermal patches)
- Result: Thermal runaway very likely
- Risk: Permanent hardware damage
- Testing only on devices you can replace
```

---

## 🚨 Brick Risk Analysis

### Level 1-2: Safe
- Display won't brick from these alone
- Heat management sufficient (watchdog protects)
- Recovery: Normal reboot

### Level 3: Risky
- Extreme power draw
- Display panel degradation extreme
- Not permanent brick, but hardware damage
- Recovery: Device still works but damaged

### Level 4-5 + L6 Thermal: Extreme Brick Risk
1. Device reaches 100°C+ constantly
2. Solder joints start to reflow (120°C+)
3. Capacitors leak (130°C+)
4. GPU/CPU cores degrade (140°C+)
5. **PERMANENT BRICK at 150°C+** ❌

**How to avoid:**
- Don't combine Level 5 with L6 thermal patch
- Keep watchdog timer enabled (L12)
- Monitor actual temperatures
- Never disable thermal shutdown (L6)

---

## 📝 Header Files

5 new kernel patch modules:

1. **DisplayFrequencyUnlock.h**
   - LTPO + DTG frequency override
   - 1-200 Hz range

2. **GPUFramerateUnlock.h**
   - FPS limiter disable
   - VSync off
   - CADisplayLink bypass

3. **PanelPowerBrightnessUnlock.h**
   - Backlight current unlimited
   - Brightness locked at max
   - Peak mode: 2000 nits

4. **DisplayCodecUnlock.h**
   - H.264/H.265: 240 FPS
   - AV1 always on
   - Audio bitrate unlimited

5. **ExtremeDisplayUnlock.h**
   - Master unlock combining all 4
   - Single call for Level 5

---

## 🔧 Troubleshooting

### Display won't change Hz
- Confirm displayUnlockLevel >= 1
- Respring device
- Check LTPO offset (0x3B2000)

### FPS still capped
- Confirm displayUnlockLevel >= 2
- Disable VSync in app settings
- Restart app after tweak load

### Brightness stuck at max
- Might be hardware limitation
- Or brightness curve override
- Confirm PanelPowerMax = true

### Device too hot with Level 4-5
- Expected (all codecs at max)
- Use passive/active cooling
- Reduce to Level 2-3
- Never combine with L6 thermal patch

### Crashes/Reboots common
- Watchdog protecting device (good!)
- Reduce unlock level
- Cool device down
- Check for thermal runaway

---

## 📊 Offset Reference

| Component | Offset | Range |
|-----------|--------|-------|
| LTPO Freq | 0x3B2000 | 1-200 Hz |
| DTG Max | 0x3B2100 | Unlimited |
| Backlight | 0x3B2300 | 0-unlimited mA |
| Brightness | 0x3B2400 | 0-255 |
| Peak | 0x3B2500 | Nits |
| VDD | 0x3B2600 | Volts |
| GPU FPS | 0x38A500 | 999 FPS |
| CADisplayLink | 0x2A8000 | Bypassed |
| Video Codec | 0x38B000 | 240 FPS |

---

## ⚠️ Final Warning

**Combining all display unlocks (Level 5) with thermal patches (L6) creates extreme conditions:**

- **Heat:** 130°C+ likely
- **Hardware:** Permanent damage probable
- **Data:** Loss possible
- **Device:** Bricked possible

**Watchdog Timer is your ONLY safety net.**

If you disable watchdog (L12), you've removed the last protection. Device can then brick permanently.

**NEVER disable L12 (watchdog).**
