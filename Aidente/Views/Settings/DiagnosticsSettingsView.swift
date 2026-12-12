import Defaults
import SwiftUI

struct DiagnosticsSettingsView: View {
    @Default(.appLanguage) private var appLanguage
    @Default(.diagnosticSessionID) private var diagnosticSessionID
    @Bindable var diagnosticCenter: DiagnosticCenter

    var body: some View {
        AidenteSettingsPage {
            AidenteCard(
                "问题记录",
                subtitle: "记录电池和充电状态，最长 2 小时。",
                icon: "waveform.badge.magnifyingglass",
                colors: AidenteTheme.dashboardColors
            ) {
                AidenteInsetPanel {
                    HStack(spacing: 12) {
                        AidenteIconBadge(
                            icon: diagnosticCenter.isRecording
                                ? "record.circle.fill" : "checkmark.shield.fill",
                            colors: diagnosticCenter.isRecording
                                ? AidenteTheme.chargingColors : AidenteTheme.generalColors,
                            size: 38
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text(
                                diagnosticCenter.isRecording
                                    ? AidenteL10n.t("正在记录", "Recording")
                                    : AidenteL10n.t("未在记录", "Not recording")
                            )
                            .font(.system(size: 14, weight: .semibold))

                            if let startedAt = diagnosticCenter.recordingStartedAt {
                                TimelineView(.periodic(from: .now, by: 1)) { context in
                                    Text(elapsedText(from: startedAt, to: context.date))
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Text(
                                    AidenteL10n.t(
                                        "开始记录后，请重现遇到的问题。",
                                        "Start recording, then reproduce the issue."
                                    )
                                )
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        Button {
                            if diagnosticCenter.isRecording {
                                diagnosticCenter.stopRecording()
                            } else {
                                diagnosticCenter.startRecording()
                            }
                        } label: {
                            Label(
                                diagnosticCenter.isRecording
                                    ? AidenteL10n.t("停止记录", "Stop Recording")
                                    : AidenteL10n.t("开始记录", "Start Recording"),
                                systemImage: diagnosticCenter.isRecording
                                    ? "stop.fill" : "record.circle"
                            )
                        }
                        .buttonStyle(
                            AidenteActionButtonStyle(
                                colors: diagnosticCenter.isRecording
                                    ? AidenteTheme.chargingColors : AidenteTheme.dashboardColors
                            )
                        )
                    }
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AidenteL10n.t("问题编号"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                        Text(diagnosticCenter.supportIdentifier)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .textSelection(.enabled)
                    }

                    Spacer()

                    Button {
                        diagnosticCenter.copySupportIdentifier()
                    } label: {
                        Label(AidenteL10n.t("复制编号"), systemImage: "doc.on.doc")
                    }
                    .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.generalColors))
                    .disabled(diagnosticSessionID.isEmpty)
                }
            }

            AidenteCard(
                "导出诊断包",
                subtitle: "诊断包保存在本机，不会自动上传。",
                icon: "square.and.arrow.up.on.square.fill",
                colors: AidenteTheme.generalColors
            ) {
                AidenteSettingToggle(
                    "包含最近的崩溃报告",
                    subtitle: "最多收集最近七天内的 5 份 Aidente 报告，并自动脱敏",
                    icon: "exclamationmark.triangle.fill",
                    colors: AidenteTheme.advancedColors,
                    isOn: $diagnosticCenter.includeCrashReports
                )

                AidenteRowDivider()

                AidenteSettingToggle(
                    "包含耗电 App 名称",
                    subtitle: "默认关闭。开启后会包含导出时的 App 名称和活动估算。",
                    icon: "bolt.horizontal.circle.fill",
                    colors: AidenteTheme.chargingColors,
                    isOn: $diagnosticCenter.includeEnergyAppNames
                )

                AidenteInsetPanel {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(AidenteL10n.t("导出内容预览"))
                            .font(.system(size: 12.5, weight: .semibold))

                        diagnosticItem("Aidente 统一日志（最近 1 小时或本次记录）")
                        diagnosticItem("软件、macOS、机型与后台服务状态")
                        diagnosticItem("电池、适配器及充电控制快照")
                        diagnosticItem("仅与充电相关的部分设置")
                        diagnosticItem("用户名、路径、网络地址、序列号自动脱敏")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 10) {
                    Button {
                        Task {
                            await diagnosticCenter.exportDiagnostics()
                        }
                    } label: {
                        if diagnosticCenter.isExporting {
                            HStack(spacing: 7) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(AidenteL10n.t("正在导出…", "Exporting…"))
                            }
                        } else {
                            Label(
                                AidenteL10n.t("导出诊断包"),
                                systemImage: "shippingbox.and.arrow.backward.fill"
                            )
                        }
                    }
                    .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.generalColors))
                    .disabled(diagnosticCenter.isExporting)

                    if diagnosticCenter.lastExportURL != nil {
                        Button {
                            diagnosticCenter.revealLastExport()
                        } label: {
                            Label(AidenteL10n.t("在访达中显示"), systemImage: "folder.fill")
                        }
                        .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.dashboardColors))
                    }

                    Spacer()
                }

                if let statusMessage = diagnosticCenter.statusMessage {
                    AidenteNotice(
                        text: statusMessage,
                        icon: "checkmark.circle.fill",
                        colors: AidenteTheme.generalColors
                    )
                }

                if let errorMessage = diagnosticCenter.errorMessage {
                    AidenteNotice(
                        text: errorMessage,
                        icon: "xmark.octagon.fill",
                        colors: [AidenteTheme.coral, AidenteTheme.amber]
                    )
                }
            }

            AidenteCard(
                "隐私保护",
                subtitle: "你可以在分享前解压检查文件。",
                icon: "hand.raised.fill",
                colors: AidenteTheme.advancedColors
            ) {
                AidenteNotice(
                    text: "诊断包默认不含耗电 App 名称。Aidente 不会主动收集账户名、设备序列号或网络配置。",
                    icon: "lock.shield.fill",
                    colors: AidenteTheme.advancedColors
                )
            }

            AidenteCard(
                "命令行工具",
                subtitle: "在终端中查看状态或管理充电，命令执行后自动退出。",
                icon: "terminal.fill",
                colors: AidenteTheme.dashboardColors
            ) {
                AidenteInsetPanel {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("aidente status")
                        Text("aidente limit 80")
                        Text("aidente pause · aidente resume")
                        Text("aidente diagnostics")
                    }
                    .font(.system(size: 11.5, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack {
                    Button {
                        diagnosticCenter.copyCLIPath()
                    } label: {
                        Label(AidenteL10n.t("复制 CLI 完整路径"), systemImage: "doc.on.clipboard")
                    }
                    .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.dashboardColors))

                    Spacer()

                    Text(
                        AidenteL10n.t(
                            "随应用提供，不会自动修改系统 PATH",
                            "Bundled with the app; it does not modify PATH"
                        )
                    )
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func diagnosticItem(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AidenteTheme.jade)
            Text(AidenteL10n.t(text))
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    private func elapsedText(from start: Date, to end: Date) -> String {
        let seconds = max(0, Int(end.timeIntervalSince(start)))
        let minutes = seconds / 60
        let remainder = seconds % 60
        return AidenteL10n.t(
            String(format: "已记录 %02d:%02d", minutes, remainder),
            String(format: "Recorded %02d:%02d", minutes, remainder)
        )
    }
}
