#!/usr/bin/env python3
"""Generates Preferences/Resources/{Root,Normal,Warning,Danger}.plist and
vi.lproj/*.strings from ONE source of truth (this file).

Edit the PAGES below, then run:  python3 tools/gen_prefs.py
Each label is a (English, Tiếng Việt) pair. English is the base text;
vi.lproj supplies Vietnamese, so Settings shows the language of the device.
"""
import os
import plistlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "Preferences", "Resources")
DEFAULTS = "com.thermal.cltm.disabler"
RELOAD = "com.thermal.cltm.disabler/reload"
KILL = "com.thermal.cltm.disabler/kill-daemon"
CTRL = "CLTMDisabler"


# ---------- item constructors ----------
def G(label, footer=None):
    return {"t": "group", "label": label, "footer": footer}

def SW(key, label, post=RELOAD):
    return {"t": "switch", "key": key, "label": label, "post": post}

def SL(key, label, lo, hi, default):
    return {"t": "slider", "key": key, "label": label, "min": lo, "max": hi, "default": default}

def LL(key, label, options):
    # options: list of (label_pair, value)
    return {"t": "linklist", "key": key, "label": label, "options": options}

def BTN(label, action):
    return {"t": "button", "label": label, "action": action}

def LINK(label, cls):
    return {"t": "link", "label": label, "cls": cls}


# ---------- pages ----------
PAGES = {
    "Root": {
        "title": ("CLTM Disabler Pro Advanced", "CLTM Disabler Pro Advanced"),
        "items": [
            G(("Userspace", "Không gian người dùng"),
              ("Turn off Wi-Fi and mobile data before rebooting userspace to avoid revocation.",
               "Hãy tắt Wi-Fi và dữ liệu di động trước khi khởi động lại không gian người dùng để tránh bị thu hồi.")),
            BTN(("Reboot userspace", "Khởi động lại không gian người dùng"), "confirmUserspaceReboot"),
            G(("Language", "Ngôn ngữ"),
              ("Follow device uses the phone's language.",
               "Theo máy dùng ngôn ngữ của điện thoại.")),
            LL("CLTMLanguage", ("Language", "Ngôn ngữ"), [
                (("Follow device", "Theo máy"), 0),
                (("Tiếng Việt", "Tiếng Việt"), 1),
                (("English", "English"), 2),
                (("简体中文", "Tiếng Trung giản thể"), 3),
                (("繁體中文", "Tiếng Trung phồn thể"), 4),
                (("Bahasa Melayu", "Bahasa Melayu"), 5),
            ]),
            G(("Settings", "Cài đặt"),
              ("Choose a group. Dangerous settings can damage the device and ask for confirmation first.",
               "Chọn một nhóm. Nhóm Nguy hiểm có thể làm hỏng máy và sẽ yêu cầu xác nhận trước khi mở.")),
            LINK(("Normal", "Bình thường"), "CLTMDisablerNormalController"),
            LINK(("Warning", "Cảnh báo"), "CLTMDisablerWarningController"),
            LINK(("Dangerous", "Nguy hiểm"), "CLTMDisablerDangerController"),
            G(("Credits", "Thông tin"),
              ("Author: TaoJB\nThanks: NoNo, jb, iPhone, pelona",
               "Tác giả: TaoJB\nCảm ơn: NoNo, jb, iPhone, pelona")),
        ],
    },

    "Normal": {
        "title": ("Normal", "Bình thường"),
        "items": [
            G(("Core", "Cơ bản"),
              ("Lower-risk options: state display, logging, monitoring and protection.",
               "Nhóm rủi ro thấp: hiển thị trạng thái, ghi log, theo dõi và bảo vệ.")),
            SW("CLTMDisabled", ("Disable CLTM (Comfort Long-Term Monitoring) state",
                                "Tắt trạng thái CLTM (Comfort Long-Term Monitoring)")),
            SW("EnableDetailedLogging", ("Detailed logging", "Ghi log chi tiết")),
            SW("MonitorCPUTemp", ("Monitor CPU temperature", "Theo dõi nhiệt độ CPU")),
            SW("MonitorMemory", ("Monitor memory", "Theo dõi bộ nhớ")),
            G(("Protection", "Bảo vệ"),
              ("These features help protect the device from overheating.",
               "Các tính năng này giúp bảo vệ máy khỏi quá nhiệt.")),
            SW("FireProtectionEnable", ("Extreme fire protection (10 safety levels)",
                                        "Bảo vệ chống cháy nâng cao (10 mức an toàn)")),
            SW("TripleRedundantMonitoring", ("Triple redundant temperature monitoring",
                                             "Theo dõi nhiệt độ dự phòng 3 lớp")),
            SW("AggressiveFanControl", ("Aggressive fan control (100% at 60°C)",
                                        "Điều khiển quạt mạnh (100% ở 60°C)")),
            SW("EmergencyShutdown95C", ("Emergency shutdown at 95°C", "Tự tắt khẩn cấp ở 95°C")),
            SW("CLTMEmergencyNetSafety", ("CLTM emergency safety net (90°C fallback)",
                                          "Lưới an toàn CLTM khẩn cấp (dự phòng 90°C)")),
            G(("Media", "Đa phương tiện"),
              ("Video codecs and frame rate limit.", "Codec video và giới hạn khung hình.")),
            SW("CodecsUnlock", ("Unlock video codecs (H.264/H.265 240 FPS)",
                                "Mở khóa codec video (H.264/H.265 240 FPS)")),
            SW("GPUFramerate", ("Remove FPS cap (uncapped)", "Bỏ giới hạn FPS (không giới hạn)")),
        ],
    },

    "Warning": {
        "title": ("Warning", "Cảnh báo"),
        "items": [
            G(("CLTM control", "Điều khiển CLTM"),
              ("May make the device run hotter and reduce battery life.",
               "Có thể làm máy nóng hơn và giảm thời lượng pin.")),
            SW("CLTMHardKill", ("Force hard-kill CLTM", "Ép tắt mạnh CLTM")),
            SW("CLTMBlockInit", ("Block CLTM initialization", "Chặn khởi tạo CLTM")),
            SW("CLTMBlockMethods", ("Hook all CLTM methods", "Hook tất cả hàm CLTM")),
            SW("CLTMForceFalse", ("Force all CLTM checks to NO", "Ép mọi kiểm tra CLTM thành NO")),
            G(("CPU", "CPU"), ("Lock and boost CPU frequency.", "Khóa và tăng tốc xung CPU.")),
            SW("CPULocked", ("Lock CPU frequency", "Khóa xung nhịp CPU")),
            LL("CPUFrequency", ("CPU frequency", "Tần số CPU"), [
                (("Low (1.2 GHz)", "Thấp (1.2 GHz)"), 0),
                (("Medium (1.8 GHz)", "Trung bình (1.8 GHz)"), 1),
                (("High (2.4 GHz)", "Cao (2.4 GHz)"), 2),
                (("Max (3.0 GHz)", "Tối đa (3.0 GHz)"), 3),
            ]),
            SW("CPUBoostEnabled", ("CPU boost", "Tăng tốc CPU (Boost)")),
            SW("CPUMinFreqLock", ("Lock minimum CPU frequency", "Khóa xung tối thiểu CPU")),
            SW("CPUPerfBiasHigh", ("Prioritize CPU performance", "Ưu tiên hiệu năng CPU")),
            G(("GPU", "GPU"), ("Lock and boost GPU frequency.", "Khóa và tăng tốc xung GPU.")),
            SW("GPULocked", ("Lock GPU frequency", "Khóa xung nhịp GPU")),
            LL("GPUFrequency", ("GPU frequency", "Tần số GPU"), [
                (("Low (500 MHz)", "Thấp (500 MHz)"), 0),
                (("Medium (800 MHz)", "Trung bình (800 MHz)"), 1),
                (("High (1200 MHz)", "Cao (1200 MHz)"), 2),
                (("Max (1600 MHz)", "Tối đa (1600 MHz)"), 3),
            ]),
            SW("GPUBoostEnabled", ("GPU boost", "Tăng tốc GPU (Boost)")),
            SW("GPUMinFreqLock", ("Lock minimum GPU frequency", "Khóa xung tối thiểu GPU")),
            G(("Auto boost", "Tự động tăng tốc"),
              ("Raises frequency automatically when lag is detected.",
               "Tự động tăng xung khi phát hiện giật lag.")),
            SW("AutoBoost", ("Auto boost on lag", "Tự tăng tốc khi lag")),
            SW("AutoBoostAggressive", ("Aggressive auto boost", "Tự tăng tốc mạnh (Aggressive)")),
            SL("BoostDuration", ("Boost duration (ms)", "Thời gian tăng tốc (ms)"), 1000, 30000, 5000),
            G(("Display", "Màn hình"),
              ("Refresh rate and panel frequency changes.",
               "Thay đổi tần số làm mới và tần số panel.")),
            SW("DisplayBoostEnable", ("Enable display frequency boost", "Bật tăng tốc tần số màn hình")),
            SL("DisplayRefreshRate", ("Refresh rate (Hz)", "Tần số làm mới (Hz)"), 30, 144, 60),
            SW("DisplayHz", ("Unlock refresh rate (1–200 Hz)", "Mở khóa tần số làm mới (1–200 Hz)")),
            SW("LockDisplayHz", ("Lock display at target Hz", "Khóa màn hình ở tần số mục tiêu")),
            SW("BoostPixelFreq", ("Boost pixel frequency", "Tăng tần số điểm ảnh")),
            SW("Unlock120Hz", ("Unlock 120 Hz mode", "Mở khóa chế độ 120 Hz")),
            SW("Unlock144Hz", ("Unlock 144 Hz mode", "Mở khóa chế độ 144 Hz")),
            SL("DisplayUnlockLevel", ("Display unlock level (0–5)", "Mức mở khóa màn hình (0–5)"), 0, 5, 0),
            SW("PanelPowerMax", ("Max backlight power", "Công suất đèn nền tối đa")),
            G(("Other", "Khác"), ("Keeps the disk from spinning down.", "Giữ ổ đĩa không dừng quay.")),
            SW("PreventSpindown", ("Prevent disk spin-down", "Chặn ổ đĩa dừng quay")),
        ],
    },

    "Danger": {
        "title": ("Dangerous", "Nguy hiểm"),
        "items": [
            G(("Daemons", "Daemon"),
              ("Stopping these services removes thermal management.",
               "Tắt các dịch vụ này sẽ gỡ bỏ quản lý nhiệt.")),
            SW("KillThermalDaemon", ("Kill thermalmonitord", "Tắt thermalmonitord"), post=KILL),
            SW("KillThermalMonitor", ("Kill ThermalMonitor", "Tắt ThermalMonitor"), post=KILL),
            SW("KillPowerManagement", ("Kill power management", "Tắt quản lý nguồn"), post=KILL),
            SW("PreventRestartDaemon", ("Stop daemons from restarting", "Cấm daemon khởi động lại")),
            G(("Throttling", "Giảm hiệu năng"),
              ("Turns off the system's built-in throttling.",
               "Tắt cơ chế giảm hiệu năng có sẵn của hệ thống.")),
            SW("DisablePowerThrottle", ("Disable power throttling", "Tắt giảm hiệu năng theo nguồn")),
            SW("DisableThermalThrottle", ("Disable thermal throttling", "Tắt giảm hiệu năng theo nhiệt")),
            G(("Extreme", "Cực đoan"),
              ("Pins clock speeds and ignores temperature limits.",
               "Ghim xung nhịp và bỏ qua giới hạn nhiệt độ.")),
            SW("CLTMNukeFromOrbit", ("Nuke CLTM", "Xóa toàn bộ CLTM")),
            SW("CPUPinToMax", ("Pin CPU to max (constant)", "Ghim CPU ở mức tối đa (liên tục)")),
            SW("GPUPinToMax", ("Pin GPU to max (constant)", "Ghim GPU ở mức tối đa (liên tục)")),
            SW("KernelDirectControl", ("Kernel direct control", "Điều khiển trực tiếp kernel")),
            SW("ThermalCompletelyDisable", ("Thermal system nuke", "Vô hiệu hóa toàn bộ hệ thống nhiệt")),
            SW("PerfIgnoreTemperature", ("Ignore all temperature limits", "Bỏ qua mọi giới hạn nhiệt độ")),
            G(("Kernel thermal layer", "Lớp nhiệt kernel"),
              ("L0 off · L1–L4 core thermal (safe) · L5 policy (moderate) · L6 shutdown (dangerous)",
               "L0 tắt · L1–L4 nhiệt lõi (an toàn) · L5 chính sách (vừa phải) · L6 tắt máy (nguy hiểm)")),
            SL("cltmKernelLevel", ("Kernel thermal layer (0–8)", "Lớp nhiệt kernel (0–8)"), 0, 8, 0),
        ],
    },
}

# Strings used by code (UIAlertController), not by a plist label. Live in Root table.
ALERT_STRINGS = [
    ("Reboot userspace?", "Khởi động lại không gian người dùng?"),
    ("Turn off Wi-Fi and mobile data first to avoid revocation. Continue?",
     "Hãy tắt Wi-Fi và dữ liệu di động trước để tránh bị thu hồi. Tiếp tục?"),
    ("Cancel", "Hủy"),
    ("Continue", "Tiếp tục"),
    ("Dangerous settings", "Nhóm nguy hiểm"),
    ("These settings can overheat the device, damage hardware, or swell the battery. Continue only if you understand the risk.",
     "Các mục này có thể làm máy quá nóng, hỏng phần cứng hoặc phồng pin. Chỉ tiếp tục khi bạn hiểu rõ rủi ro."),
    ("Go back", "Quay lại"),
    ("I understand, continue", "Tôi hiểu, tiếp tục"),
]


# ---------- builders ----------
def pair_en(p):
    return p[0]

def add_pair(table, pair, page):
    en, vi = pair
    if en in table and table[en] != vi:
        raise SystemExit(f"[{page}] conflicting translation for {en!r}")
    table[en] = vi


def build_page(name, page, strings):
    items = []
    for it in page["items"]:
        t = it["t"]
        if t == "group":
            d = {"cell": "PSGroupCell", "label": pair_en(it["label"])}
            add_pair(strings, it["label"], name)
            if it["footer"]:
                d["footerText"] = it["footer"][0]
                add_pair(strings, it["footer"], name)
        elif t == "switch":
            d = {"cell": "PSSwitchCell", "label": pair_en(it["label"]), "defaults": DEFAULTS,
                 "key": it["key"], "default": False, "postNotification": it["post"]}
            add_pair(strings, it["label"], name)
        elif t == "slider":
            d = {"cell": "PSSliderCell", "label": pair_en(it["label"]), "defaults": DEFAULTS,
                 "key": it["key"], "min": it["min"], "max": it["max"],
                 "default": it["default"], "showValue": True, "postNotification": RELOAD}
            add_pair(strings, it["label"], name)
        elif t == "linklist":
            titles = [pair_en(lbl) for lbl, _ in it["options"]]
            values = [v for _, v in it["options"]]
            for lbl, _ in it["options"]:
                add_pair(strings, lbl, name)
            d = {"cell": "PSLinkListCell", "label": pair_en(it["label"]), "defaults": DEFAULTS,
                 "key": it["key"], "detail": "PSListItemsController",
                 "validTitles": titles, "validValues": values}
            add_pair(strings, it["label"], name)
        elif t == "button":
            d = {"cell": "PSButtonCell", "label": pair_en(it["label"]), "action": it["action"]}
            add_pair(strings, it["label"], name)
        elif t == "link":
            d = {"cell": "PSLinkCell", "label": pair_en(it["label"]), "detail": it["cls"]}
            add_pair(strings, it["label"], name)
        else:
            raise SystemExit(f"unknown item type {t}")
        items.append(d)
    add_pair(strings, page["title"], name)
    return {"title": pair_en(page["title"]), "items": items}


def write_strings(path, mapping):
    def esc(s):
        return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("/* Generated by tools/gen_prefs.py. Do not edit by hand. */\n")
        for en, vi in mapping.items():
            f.write(f'"{esc(en)}" = "{esc(vi)}";\n')


def main():
    all_strings = {}
    for name, page in PAGES.items():
        strings = {}
        plist = build_page(name, page, strings)
        if name == "Root":
            for en, vi in ALERT_STRINGS:
                add_pair(strings, (en, vi), "Root-alerts")
        with open(os.path.join(RES, f"{name}.plist"), "wb") as f:
            plistlib.dump(plist, f, fmt=plistlib.FMT_XML, sort_keys=False)
        write_strings(os.path.join(RES, "vi.lproj", f"{name}.strings"), strings)
        all_strings[name] = len(strings)
        print(f"{name}: {len(plist['items'])} items, {len(strings)} strings")
    print("done")


if __name__ == "__main__":
    main()
