import Defaults
import SwiftUI

struct DashboardSettingsView: View {
    @Default(.appLanguage) private var appLanguage

    @Default(.showPowerSource) var showPowerSource
    @Default(.showTimeTillDischarge) var showTimeTillDischarge
    @Default(.showUptime) var showUptime
    @Default(.showBatteryMode) var showBatteryMode
    @Default(.showBatteryTemperature) var showBatteryTemperature
    @Default(.showBatteryCycleCount) var showBatteryCycleCount
    @Default(.showBatteryHealth) var showBatteryHealth
    @Default(.showInternalPower) var showInternalPower
    @Default(.showExternalPower) var showExternalPower
    @Default(.showPowerDistribution) var showPowerDistribution

    var body: some View {
        AidenteSettingsPage {
            AidenteCard(
                "状态信息",
                subtitle: "选择要在主菜单中显示的信息。",
                icon: "gauge.with.dots.needle.67percent",
                colors: AidenteTheme.dashboardColors
            ) {
                AidenteSettingToggle(
                    "供电来源",
                    icon: "powerplug.fill",
                    colors: [AidenteTheme.ocean, AidenteTheme.sky],
                    isOn: $showPowerSource
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "剩余使用时间",
                    subtitle: "接电且未充电时，显示电池功率。",
                    icon: "hourglass.bottomhalf.filled",
                    colors: AidenteTheme.automationColors,
                    isOn: $showTimeTillDischarge
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "系统运行时间",
                    icon: "clock.fill",
                    colors: [AidenteTheme.violet, AidenteTheme.pink],
                    isOn: $showUptime
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "电池工作模式",
                    icon: "bolt.horizontal.fill",
                    colors: AidenteTheme.chargingColors,
                    isOn: $showBatteryMode
                )
            }

            AidenteCard(
                "电池健康",
                subtitle: "选择要显示的电池健康指标。",
                icon: "heart.text.square.fill",
                colors: [AidenteTheme.coral, AidenteTheme.pink]
            ) {
                AidenteSettingToggle(
                    "循环次数",
                    icon: "arrow.triangle.2.circlepath.circle.fill",
                    colors: [AidenteTheme.violet, AidenteTheme.sky],
                    isOn: $showBatteryCycleCount
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "电池健康度",
                    icon: "heart.fill",
                    colors: [AidenteTheme.coral, AidenteTheme.pink],
                    isOn: $showBatteryHealth
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "电池温度",
                    icon: "thermometer.medium",
                    colors: [AidenteTheme.amber, AidenteTheme.coral],
                    isOn: $showBatteryTemperature
                )
            }

            AidenteCard(
                "实时功率",
                subtitle: "在功率图中显示电压和电流。关闭功率图后，改用列表显示读数。",
                icon: "waveform.path.ecg.rectangle.fill",
                colors: AidenteTheme.generalColors
            ) {
                AidenteSettingToggle(
                    "电池功率数据",
                    icon: "battery.50percent",
                    colors: AidenteTheme.chargingColors,
                    isOn: $showInternalPower
                )
                AidenteRowDivider()
                AidenteSettingToggle(
                    "适配器功率数据",
                    icon: "powerplug.fill",
                    colors: AidenteTheme.generalColors,
                    isOn: $showExternalPower
                )
            }

            AidenteCard(
                "功率流向",
                subtitle: "用箭头显示适配器、电池和 Mac 之间的供电方向。",
                icon: "point.3.connected.trianglepath.dotted",
                colors: AidenteTheme.automationColors
            ) {
                AidenteSettingToggle(
                    "显示功率分配图",
                    icon: "chart.bar.fill",
                    colors: AidenteTheme.automationColors,
                    isOn: $showPowerDistribution
                )
            }
        }
    }
}
