import Defaults
import SwiftUI

struct AdvancedSettingsView: View {
    let nativeControl: Bool
    @Default(.appLanguage) private var appLanguage

    @Default(.useHardwarePercentage) var useHardwarePercentage

    var body: some View {
        AidenteSettingsPage {
            if nativeControl {
                AidenteNotice(
                    text: AidenteL10n.t("原生限充使用 macOS 显示的电量。诊断中仍可查看硬件电量，两者可能相差几个百分点。", "Native limits use the macOS percentage. The raw value in diagnostics may differ by several points."),
                    icon: "info.circle.fill",
                    colors: AidenteTheme.generalColors
                )
            } else {
            AidenteCard(
                "电量读取方式",
                subtitle: "选择 Aidente 用于充电上限、巡航和校准的电量数据。",
                icon: "sensor.fill",
                colors: AidenteTheme.advancedColors
            ) {
                AidenteSettingToggle(
                    "使用硬件电量百分比",
                    subtitle: "直接读取电池管理系统的原始数值，而不是 macOS 校准后的显示值",
                    icon: "cpu.fill",
                    colors: AidenteTheme.advancedColors,
                    isOn: $useHardwarePercentage
                )

                AidenteNotice(
                    text: "硬件电量通常会与菜单栏中的 macOS 电量相差几个百分点。切换后，所有充电策略都将使用所选读数。",
                    icon: "info.circle.fill",
                    colors: AidenteTheme.generalColors
                )
            }
            }
        }
    }
}
