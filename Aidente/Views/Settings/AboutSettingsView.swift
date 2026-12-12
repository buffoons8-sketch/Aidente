import AppKit
import Defaults
import SwiftUI

struct AboutSettingsView: View {
    @Default(.appLanguage) private var appLanguage
    @Default(.automaticallyCheckForUpdates) private var automaticallyCheckForUpdates

    let updateService: UpdateService

    var body: some View {
        AidenteSettingsPage {
            AidenteCard(
                "Aidente",
                subtitle: "为 Apple 芯片 MacBook 打造的独立电池养护工具",
                icon: "bolt.heart.fill",
                colors: AidenteTheme.chargingColors
            ) {
                AidenteInsetPanel {
                    HStack(spacing: 16) {
                        AidenteIconBadge(
                            icon: "battery.100percent.bolt",
                            colors: [
                                AidenteTheme.jade,
                                AidenteTheme.mint,
                                AidenteTheme.gold,
                            ],
                            size: 64,
                            cornerRadius: 18
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Aidente")
                                .font(.title.bold())
                            Text(AidenteL10n.t("电池养护 · 充电管理 · 实时监测"))
                                .foregroundStyle(.secondary)
                            Text(
                                AidenteL10n.t(
                                    "版本 \(updateService.currentVersion)",
                                    "Version \(updateService.currentVersion)"
                                )
                            )
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AidenteTheme.jade)
                        }

                        Spacer()
                    }
                }
            }

            AidenteCard(
                "软件更新",
                subtitle: "从 Aidente 的 GitHub 发布页获取正式版。",
                icon: "arrow.triangle.2.circlepath.circle.fill",
                colors: [AidenteTheme.sky, AidenteTheme.jade]
            ) {
                AidenteInsetPanel {
                    HStack(spacing: 12) {
                        Image(systemName: updateService.statusIcon)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color(nsColor: updateService.statusColor))
                            .frame(width: 34, height: 34)
                            .background(
                                Color(nsColor: updateService.statusColor).opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )

                        VStack(alignment: .leading, spacing: 3) {
                            Text(updateService.statusTitle)
                                .font(.system(size: 13.5, weight: .semibold))
                            Text(updateService.statusDetail)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 12)

                        Text("v\(updateService.currentVersion)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(AidenteTheme.jade)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                Capsule().fill(AidenteTheme.jade.opacity(0.12))
                            )
                    }

                    if updateService.isBusy {
                        ProgressView()
                            .progressViewStyle(.linear)
                            .tint(AidenteTheme.jade)
                    }
                }

                AidenteSettingToggle(
                    "自动检查更新",
                    subtitle: "启动时检查，之后每 6 小时检查一次。",
                    icon: "clock.arrow.2.circlepath",
                    colors: [AidenteTheme.jade, AidenteTheme.sky],
                    isOn: $automaticallyCheckForUpdates
                )

                AidenteRowDivider()

                HStack(spacing: 10) {
                    Button {
                        updateService.performPrimaryAction()
                    } label: {
                        Label(
                            updateService.primaryActionTitle,
                            systemImage: updateService.availableRelease == nil
                                ? "arrow.clockwise"
                                : "arrow.down.app.fill"
                        )
                    }
                    .buttonStyle(
                        AidenteActionButtonStyle(colors: AidenteTheme.chargingColors)
                    )
                    .disabled(updateService.isBusy)

                    Button {
                        updateService.openReleasePage()
                    } label: {
                        Label(
                            AidenteL10n.t("查看 GitHub 发行版", "View GitHub Releases"),
                            systemImage: "safari.fill"
                        )
                    }
                    .buttonStyle(
                        AidenteActionButtonStyle(colors: AidenteTheme.dashboardColors)
                    )
                }
            }

            AidenteCard(
                "安全说明",
                subtitle: "管理充电需要设备支持和管理员授权。",
                icon: "shield.checkered",
                colors: AidenteTheme.generalColors
            ) {
                Text(
                    AidenteL10n.t(
                        "未启用“管理充电”时仍可查看电池状态。关闭此选项时，Aidente 会尝试恢复系统充电设置并移除后台服务。"
                    )
                )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            AidenteCard(
                "开放源代码",
                subtitle: "许可文本和第三方声明均随应用一同提供。",
                icon: "chevron.left.forwardslash.chevron.right",
                colors: AidenteTheme.advancedColors
            ) {
                Text(
                    AidenteL10n.t(
                        "Aidente 是基于开源 Stasis 项目修改的 GPL-3.0 软件，并使用 SMCKit 与 Defaults 开源组件。"
                    )
                )
                .foregroundStyle(.secondary)

                Button {
                    guard let url = Bundle.main.url(
                        forResource: "LICENSE",
                        withExtension: "txt"
                    ) else { return }
                    NSWorkspace.shared.open(url)
                } label: {
                    Label(AidenteL10n.t("查看开源许可证"), systemImage: "doc.text.fill")
                }
                .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.advancedColors))
            }

            AidenteCard(
                "商标声明",
                subtitle: "独立开发，不包含其他商业软件的代码或授权机制。",
                icon: "signature",
                colors: AidenteTheme.aboutColors
            ) {
                Text(
                    AidenteL10n.t(
                        "Aidente 是独立项目，与 AppHouseKitchen 不存在隶属、授权或分发关系。AlDente 是其各自权利人的商标。"
                    )
                )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: automaticallyCheckForUpdates) { _, _ in
            updateService.automaticCheckPreferenceChanged()
        }
    }
}
