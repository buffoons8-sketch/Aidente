import Defaults
import Foundation

enum AidenteL10n {
    static var isEnglish: Bool {
        switch Defaults[.appLanguage] {
        case .simplifiedChinese:
            return false
        case .english:
            return true
        case .system:
            guard let preferredLanguage = Locale.preferredLanguages.first?
                .lowercased()
            else {
                return true
            }
            return !preferredLanguage.hasPrefix("zh")
        }
    }

    static func t(_ chinese: String) -> String {
        guard isEnglish else { return chinese }
        return english[chinese] ?? chinese
    }

    static func t(_ chinese: String, _ english: String) -> String {
        isEnglish ? english : chinese
    }

    static func controlError(_ text: String) -> String {
        if text.contains("FIRMWARE_ACCESS_DENIED") {
            return t(
                "系统固件拒绝充电控制权限。此限制不能通过重新安装后台服务解除，请导出诊断包以核查该机型与固件。",
                "System firmware denied charging-control access. Reinstalling the helper cannot remove this restriction. Export diagnostics for this model and firmware."
            )
        }
        if text.contains("Unsupported charging-control registers") {
            return t(
                "当前固件没有可用的充电或适配器控制接口。重新安装服务无法解除固件限制，请导出诊断包。",
                "This firmware exposes no usable charging or adapter-control interface. Reinstalling the service cannot remove firmware restrictions. Export diagnostics."
            )
        }
        if text.contains("后台控制服务未连接")
            || text.contains("Background control service is not connected")
        {
            return t(
                "后台控制服务未连接。请修复控制服务后重试。",
                "The background control service is not connected. Repair it and try again."
            )
        }
        if text.contains("充电暂停命令未生效")
            || text.contains("pause charging command did not take effect")
        {
            return t(
                "充电暂停命令未生效。请修复控制服务后重试。",
                "The pause charging command did not take effect. Repair the control service and try again."
            )
        }
        if text.contains("适配器控制未生效")
            || text.contains("Adapter control did not take effect")
        {
            return t(
                "适配器控制未生效。请修复控制服务后重试。",
                "Adapter control did not take effect. Repair the control service and try again."
            )
        }
        if text.contains("SMC") {
            return t(
                "底层电源控制失败，请导出诊断包检查寄存器访问及状态读回。",
                "Low-level power control failed. Export diagnostics to check register access and state readback."
            )
        }
        return text
    }

    private static let english: [String: String] = [
        "中文": "Chinese",
        "跟随系统": "System",
        "语言": "Language",
        "切换菜单栏和设置界面的显示语言。": "Follow macOS or choose the language used in the menu bar and settings.",
        "通用": "General",
        "仪表盘": "Dashboard",
        "充电管理": "Charging",
        "计划与自动化": "Schedules",
        "高级": "Advanced",
        "诊断": "Diagnostics",
        "关于": "About",
        "软件更新": "Software Update",
        "从 Aidente 的 GitHub 发布页获取正式版。": "Get stable releases from the Aidente GitHub repository.",
        "自动检查更新": "Automatically Check for Updates",
        "启动时检查，之后每 6 小时检查一次。": "Check at launch and every six hours.",
        "电池养护控制台": "Battery Care Console",
        "设置页面": "Settings Page",
        "界面材质": "Interface Material",
        "调整主菜单和设置窗口的透明度与模糊效果。": "Adjust transparency and blur in the dashboard and settings.",
        "清晰实体": "Solid",
        "毛玻璃": "Glass",
        "高斯柔化": "Frosted",
        "液态玻璃": "Liquid Glass",
        "最高文字对比度": "Maximum text contrast",
        "平衡透明度与清晰度": "Balanced transparency and clarity",
        "更明显的背景虚化": "Stronger background blur",
        "适配 macOS 26/27，旧系统自动使用兼容效果": "Adapts to macOS 26/27 with a compatible fallback on older systems",
        "启动": "Startup",
        "登录 Mac 时自动运行 Aidente。": "Start Aidente when you sign in to your Mac.",
        "登录时启动 Aidente": "Launch Aidente at Login",
        "启动后可从菜单栏打开主菜单。": "Open the dashboard from the menu bar after launch.",
        "主菜单窗口": "Dashboard Window",
        "看不到菜单栏图标时，可以单独打开主菜单。": "Open a separate dashboard window if the menu bar icon is hidden.",
        "再次从“应用程序”或聚焦搜索打开 Aidente 即可。": "Open Aidente again from Applications or Spotlight.",
        "打开主菜单": "Open Dashboard",
        "菜单栏实时读数": "Live Menu Bar Readout",
        "可显示电量、系统功率，或同时显示两者。": "Show battery level, system power, or both.",
        "菜单栏显示内容": "Menu Bar Content",
        "实时电量": "Battery Level",
        "实时功率": "Live Power",
        "电量与功率": "Battery & Power",
        "电量数字位置": "Battery Number Position",
        "不显示": "Hidden",
        "图标旁": "Next to Icon",
        "图标内": "Inside Icon",
        "用颜色显示电池状态": "Use Color for Battery State",
        "用不同颜色区分充电、接电和低电量状态。": "Distinguish charging, plugged in, and low battery with color.",
        "通知": "Notifications",
        "选择要接收的充电通知。": "Choose which charging notifications to receive.",
        "关闭全部通知": "Disable All Notifications",
        "充电状态变化时通知": "Notify on Charging Changes",
        "暂停或恢复充电时发送通知。": "Notify when charging pauses or resumes.",
        "状态信息": "Status Information",
        "选择要在主菜单中显示的信息。": "Choose what appears in the dashboard.",
        "供电来源": "Power Source",
        "接电且未充电时，显示电池功率。": "Shows battery power when plugged in and not charging.",
        "剩余使用时间": "Time Remaining",
        "系统运行时间": "System Uptime",
        "电池工作模式": "Battery Mode",
        "电池健康": "Battery Health",
        "选择要显示的电池健康指标。": "Choose which battery health readings to show.",
        "循环次数": "Cycle Count",
        "电池健康度": "Battery Health",
        "电池容量趋势": "Capacity History",
        "当前容量": "Current Capacity",
        "估算满充": "Estimated Full",
        "设计容量": "Design Capacity",
        "记录满两天后显示趋势。": "The chart appears after two days of readings.",
        "每日记录 · 今天开始": "Daily tracking · Starts today",
        "充电器规格": "Charger Specifications",
        "电池温度": "Battery Temperature",
        "在功率图中显示电压和电流。关闭功率图后，改用列表显示读数。": "Show voltage and current in the diagram, or list the readings when the diagram is off.",
        "电池功率数据": "Battery Power Data",
        "适配器功率数据": "Adapter Power Data",
        "功率流向": "Power Flow",
        "用箭头显示适配器、电池和 Mac 之间的供电方向。": "Show how power flows between the adapter, battery, and Mac.",
        "显示功率分配图": "Show Power Flow Diagram",
        "计划任务": "Scheduled Tasks",
        "按计划管理充电。错过的任务可在 Mac 唤醒后补做。": "Schedule charging actions and optionally run missed tasks after wake.",
        "还没有计划任务": "No Scheduled Tasks",
        "添加任务，指定执行时间和重复频率。": "Add a task and choose when and how often it runs.",
        "删除任务": "Delete Task",
        "添加计划任务": "Add Scheduled Task",
        "Apple 快捷指令": "Apple Shortcuts",
        "在“快捷指令”的“打开 URL”操作中填入以下任一地址。": "Use one of these addresses with the Open URLs action in Shortcuts.",
        "选择动作、执行时间和重复规则": "Choose an action, time, and repeat rule",
        "任务设置": "Task Settings",
        "执行动作": "Action",
        "充电上限": "Charge Limit",
        "放电目标": "Discharge Target",
        "首次执行": "First Run",
        "重复": "Repeat",
        "补做错过的任务": "Run Missed Tasks",
        "下次运行 Aidente 或唤醒 Mac 时执行。": "Run when Aidente next opens or your Mac wakes.",
        "取消": "Cancel",
        "添加任务": "Add Task",
        "设置充电上限": "Set Charge Limit",
        "开始电池校准": "Start Battery Calibration",
        "临时充至 100%": "Top Up to 100%",
        "暂停充电": "Pause Charging",
        "放电至": "Discharge To",
        "仅一次": "Once",
        "每天": "Daily",
        "工作日": "Weekdays",
        "每周": "Weekly",
        "每两周": "Every Two Weeks",
        "每月": "Monthly",
        "原生限充以 macOS 显示的电量为准。": "Native limits use the battery percentage shown by macOS.",
        "电量来源": "Reading Source",
        "电量读取方式": "Battery Level Source",
        "选择充电管理使用的电量读数。": "Choose the battery reading used for charging control.",
        "使用硬件电量百分比": "Use Hardware Battery Percentage",
        "开启后使用电池硬件报告的原始电量。": "Use the raw charge level reported by the battery.",
        "硬件读数与 macOS 显示的电量可能相差几个百分点。": "Hardware readings may differ from the macOS percentage by a few points.",
        "问题记录": "Issue Recording",
        "记录电池和充电状态，最长 2 小时。": "Record battery and charging status for up to two hours.",
        "问题编号": "Support ID",
        "复制编号": "Copy ID",
        "导出诊断包": "Export Diagnostics",
        "诊断包保存在本机，不会自动上传。": "Diagnostics are saved locally and never uploaded automatically.",
        "包含最近的崩溃报告": "Include Recent Crash Reports",
        "最多收集最近七天内的 5 份 Aidente 报告，并自动脱敏": "Collect up to five Aidente reports from the last seven days and redact them automatically",
        "包含耗电 App 名称": "Include Energy App Names",
        "默认关闭。开启后会包含导出时的 App 名称和活动估算。": "Off by default. Includes app names and activity estimates at export time.",
        "导出内容预览": "Export Preview",
        "Aidente 统一日志（最近 1 小时或本次记录）": "Aidente unified logs (last hour or current recording)",
        "软件、macOS、机型与后台服务状态": "App, macOS, Mac model, and helper status",
        "电池、适配器及充电控制快照": "Battery, adapter, and charging-control snapshot",
        "仅与充电相关的部分设置": "Selected charging preferences only",
        "用户名、路径、网络地址、序列号自动脱敏": "User names, paths, network addresses, and serial numbers are redacted",
        "在访达中显示": "Show in Finder",
        "隐私保护": "Privacy Protection",
        "你可以在分享前解压检查文件。": "Unzip and review the files before sharing.",
        "诊断包默认不含耗电 App 名称。Aidente 不会主动收集账户名、设备序列号或网络配置。": "App names are excluded by default. Aidente does not actively collect account names, device serial numbers, or network settings.",
        "命令行工具": "Command Line",
        "在终端中查看状态或管理充电，命令执行后自动退出。": "Check status or manage charging from Terminal. The tool exits after each command.",
        "复制 CLI 完整路径": "Copy Full CLI Path",
        "为 Apple 芯片 MacBook 打造的独立电池养护工具": "An independent battery care utility for Apple silicon MacBooks",
        "电池养护 · 充电管理 · 实时监测": "Battery Care · Charging Control · Live Monitoring",
        "安全说明": "Safety",
        "管理充电需要设备支持和管理员授权。": "Charging control requires a supported device and administrator approval.",
        "未启用“管理充电”时仍可查看电池状态。关闭此选项时，Aidente 会尝试恢复系统充电设置并移除后台服务。": "Battery monitoring works without Manage Charging. Turning it off attempts to restore system charging settings and remove the helper.",
        "开放源代码": "Open Source",
        "许可文本和第三方声明均随应用一同提供。": "License text and third-party notices are included with the app.",
        "Aidente 是基于开源 Stasis 项目修改的 GPL-3.0 软件，并使用 SMCKit 与 Defaults 开源组件。": "Aidente is GPL-3.0 software based on the open-source Stasis project and uses SMCKit and Defaults.",
        "查看开源许可证": "View Open-Source Licenses",
        "商标声明": "Trademark Notice",
        "独立开发，不包含其他商业软件的代码或授权机制。": "Independently developed without code or licensing mechanisms from other commercial software.",
        "Aidente 是独立项目，与 AppHouseKitchen 不存在隶属、授权或分发关系。AlDente 是其各自权利人的商标。": "Aidente is an independent project and is not affiliated with, authorized by, or distributed by AppHouseKitchen. AlDente is a trademark of its respective owner.",
        "只读监测": "Read-Only Monitoring",
        "正在充电": "Charging",
        "充电已暂停": "Charging Paused",
        "巡航中": "Sailing",
        "高温保护": "Heat Protection",
        "睡眠保护": "Sleep Protection",
        "充电控制未生效": "Charging Control Inactive",
        "电池": "Battery",
        "电源适配器": "Power Adapter",
        "电池与电源适配器": "Battery & Power Adapter",
        "未在充电": "Not Charging",
        "正在估算…": "Estimating…",
        "已接通电源（未充电）": "Plugged In (Not Charging)",
        "正在使用电池": "On Battery",
        "未知": "Unknown",
        "电源已连接": "Power Connected",
        "实时功率分流": "Live Power Flow",
        "当前耗电 App": "Top Energy Apps",
        "根据 CPU 使用率估算": "Estimated from CPU usage",
        "正在采样当前应用活动…": "Sampling current app activity…",
        "当前没有检测到明显耗电的前台应用": "No significant foreground app activity detected",
        "快捷养护": "Quick Care",
        "放电至充电上限": "Discharge to Charge Limit",
        "执行完整充放电校准流程": "Run a complete charge and discharge calibration",
        "自动保护": "Automatic Protection",
        "高温": "Heat",
        "睡眠暂停": "Sleep Pause",
        "巡航": "Sailing",
        "电池详情": "Battery Details",
        "充电设置": "Charging Settings",
        "实时电池养护": "Live Battery Care",
        "上限": "Limit",
        "拖动白色标记调整上限": "Drag the white marker to change the limit",
        "适配器": "Adapter",
        "电池充入": "Battery Input",
        "系统使用": "System Use",
        "电池输出": "Battery Output",
        "开启": "On",
        "关闭": "Off",
        "开": "On",
        "关": "Off",
        "安装、更新或移除后台服务时，需要管理员授权。": "Installing, updating, or removing the helper requires administrator approval.",
        "按 macOS 显示的电量控制。设为 100% 可解除上限。": "Uses the macOS battery level. Set 100% to remove the limit.",
        "可设为 10% 至 100%，每次调整 1%。": "Choose 10% to 100% in 1% steps.",
        "当前充电模式不支持手动校准": "Manual calibration is unavailable in this charging mode.",
        "恢复自动管理": "Resume Automatic Control",
        "按已保存的上限管理充电": "Use the saved charge limit",
        "暂停期间使用电池供电": "Runs on battery power while paused",
        "暂时停止给电池充电": "Temporarily pause battery charging",
        "主动放电": "Discharge",
        "不可用": "Unavailable",
        "刷新": "Refresh",
        "距充满": "Time to Full",
        "管理充电": "Manage Charging",
        "设置充电上限，减少电池保持满电的时间。": "Set a charge limit to reduce time spent at full charge.",
        "需要在系统设置中批准 Aidente 后台控制服务": "Approve the Aidente background control service in System Settings",
        "重新检查授权": "Check Authorization Again",
        "请前往“系统设置 → 通用 → 登录项与扩展”批准 Aidente，然后返回这里重新检查。": "Open System Settings → General → Login Items & Extensions, approve Aidente, then return here and check again.",
        "请退出 Aidente，将它从磁盘映像拖入“应用程序”后再打开。": "Quit Aidente, drag it from the disk image to Applications, then reopen it.",
        "此设备不支持充电管理，仍可查看电池状态。": "Charging control is unavailable. Battery monitoring still works.",
        "达到上限后暂停充电": "Pause charging at the limit",
        "快捷操作": "Quick Actions",
        "仅本次生效，保留原来的充电上限。": "One-time actions keep your saved charge limit.",
        "当前状态": "Current Status",
        "修复控制服务": "Repair Control Service",
        "停止补电": "Stop Top-Up",
        "开始校准": "Start Calibration",
        "取消校准": "Cancel Calibration",
        "恢复充电": "Resume Charging",
        "自动放电": "Automatic Discharge",
        "接通电源且电量高于目标时，自动放电至充电上限。": "When plugged in above the target, automatically discharge to the charge limit.",
        "启用自动放电": "Enable Automatic Discharge",
        "到达目标后自动恢复适配器供电": "Restore adapter power automatically at the target",
        "当前设备不支持适配器控制。": "This device does not support adapter control.",
        "睡眠与退出行为": "Sleep & Quit Behavior",
        "设置 Mac 睡眠或退出 Aidente 后的充电方式。": "Choose what happens when your Mac sleeps or Aidente quits.",
        "达到上限前阻止睡眠": "Prevent Sleep Until Charge Limit",
        "睡眠时暂停充电": "Pause Charging During Sleep",
        "退出 Aidente 后保持暂停": "Keep Charging Paused After Quitting",
        "适合快速用户切换或临时退出应用": "Useful for fast user switching or temporarily quitting the app",
        "电池校准": "Battery Calibration",
        "充至 100% → 放电 → 再充满 → 满电保持 → 恢复原上限。": "Charge to 100% → discharge → recharge → hold full → restore the original limit.",
        "满电保持时间": "Full-Charge Hold Time",
        "巡航模式": "Sailing Mode",
        "电量回落到设定范围后再充电，减少频繁补电。": "Wait for the battery level to drop before recharging.",
        "启用巡航模式": "Enable Sailing Mode",
        "回落幅度": "Recharge Gap",
        "恢复充电电量": "Resume Charging Level",
        "超过温度上限时暂停充电，每 5 分钟检查一次。降至上限以下至少 1°C 后解除保护。": "Charging pauses above the limit. Temperature is checked every five minutes until it falls at least 1°C below the limit.",
        "启用高温保护": "Enable Heat Protection",
        "温度上限": "Temperature Limit",
        "MagSafe 指示灯": "MagSafe LED",
        "在受支持机型上用颜色显示充电、暂停和保护状态。": "Show charging, pause, and protection states with colors on supported models.",
        "由 Aidente 控制指示灯": "Let Aidente Control the LED",
        "高温保护时的灯光": "LED During Heat Protection",
        "绿色": "Green",
        "橙色": "Orange",
        "橙色慢闪": "Slow Blinking Orange",
        "橙色快闪": "Fast Blinking Orange",
        "当前设备不支持 MagSafe 指示灯控制。": "This device does not support MagSafe LED control.",
        "无法更改充电管理设置": "Unable to Change Charging Settings",
        "好": "OK",
        "设置…": "Settings…",
        "退出 Aidente": "Quit Aidente",
        "Aidente 状态": "Aidente Status",
        "剩余时间": "Time Remaining",
        "电池模式": "Battery Mode",
        "电池功率": "Battery Power",
        "适配器功率": "Adapter Power",
        "电池仪表盘": "Battery Dashboard",
    ]
}
