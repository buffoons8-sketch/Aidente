import Defaults
import SwiftUI

struct AdvancedSettingsView: View {
    let nativeControl: Bool
    @Default(.appLanguage) private var appLanguage

    @Default(.useHardwarePercentage) var useHardwarePercentage

    var body: some View {
        AidenteSettingsPage {
            if nativeControl {
                AidenteCard(
                    "电量读取方式",
                    subtitle: "原生限充以 macOS 显示的电量为准。",
                    icon: "sensor.fill",
                    colors: AidenteTheme.advancedColors
                ) {
                    AidenteControlRow(
                        "电量来源",
                        subtitle: "硬件读数与 macOS 显示的电量可能相差几个百分点。",
                        icon: "battery.75percent",
                        colors: AidenteTheme.chargingColors
                    ) {
                        Text("macOS")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                AidenteCard(
                    "电量读取方式",
                    subtitle: "选择充电管理使用的电量读数。",
                    icon: "sensor.fill",
                    colors: AidenteTheme.advancedColors
                ) {
                    AidenteSettingToggle(
                        "使用硬件电量百分比",
                        subtitle: "开启后使用电池硬件报告的原始电量。",
                        icon: "cpu.fill",
                        colors: AidenteTheme.advancedColors,
                        isOn: $useHardwarePercentage
                    )

                    AidenteNotice(
                        text: "硬件读数与 macOS 显示的电量可能相差几个百分点。",
                        icon: "info.circle.fill",
                        colors: AidenteTheme.generalColors
                    )
                }
            }
        }
    }
}
