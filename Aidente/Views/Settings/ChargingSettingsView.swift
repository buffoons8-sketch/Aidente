import Defaults
import SwiftUI
import os.log
import smc_power

struct ChargingSettingsView: View {
    @Default(.appLanguage) private var appLanguage

    @Default(.manageCharging) var manageCharging
    @Default(.chargeLimit) var chargeLimit
    @Default(.sailingMode) var sailingMode
    @Default(.sailingModeLimit) var sailingModeLimit
    @Default(.automaticDischarge) var automaticDischarge
    @Default(.disableSleepUntilChargeLimit) var disableSleepUntilChargeLimit
    @Default(.enableHeatProtectionMode) var enableHeatProtectionMode
    @Default(.heatProtectionLimit) var heatProtectionLimit
    @Default(.manageMagSafeLED) var manageMagSafeLED
    @Default(.heatProtectionMagSafeLEDState) var heatProtectionMagSafeLEDState
    @Default(.stopChargingWhenAppClosed) var stopChargingWhenAppClosed
    @Default(.stopChargingWhileSleeping) var stopChargingWhileSleeping
    @Default(.calibrationLowLevel) var calibrationLowLevel
    @Default(.calibrationHoldMinutes) var calibrationHoldMinutes
    @State private var helperManager = ChargingHelperManager.shared
    @State private var installError: String?

    private let capabilities: DeviceCapabilities
    private let chargeManager: ChargeManager

    private let logger = Logger(
        subsystem: "com.aidente.app",
        category: "ChargingSettingsView"
    )

    init(capabilities: DeviceCapabilities, chargeManager: ChargeManager) {
        self.capabilities = capabilities
        self.chargeManager = chargeManager
    }

    private var hasChargingControl: Bool {
        capabilities.chargingControl
    }

    private var hasAdapterControl: Bool {
        capabilities.adapterControl
    }

    private var hasMagSafe: Bool {
        capabilities.hasMagSafe
    }

    private var hasAnyControl: Bool {
        hasChargingControl || hasAdapterControl
    }

    private var minimumSailingRange: Int { capabilities.adapterChargeControl ? 1 : 2 }
    private var sailingRange: Int { max(minimumSailingRange, sailingModeLimit) }
    private var sailingResumePercentage: Int {
        max(capabilities.adapterChargeControl ? 5 : 0, chargeLimit - sailingRange)
    }

    private var chargingExplanation: String {
        if capabilities.nativeChargeControl {
            return AidenteL10n.t(
                "达到上限后继续由适配器供电。调低上限不会主动放电。macOS 会适时补电，偶尔会充满以校准电量。",
                "AC stays connected at the limit. Lowering it keeps the current charge for now. macOS manages recharging and may occasionally charge to full for calibration."
            )
        }
        if capabilities.adapterChargeControl {
            return AidenteL10n.t(
                "此模式会在达到上限或手动暂停时改用电池供电。电量过低时会重新接通电源。",
                "At the limit or during a manual pause, this mode switches to battery power. Low battery protection reconnects AC."
            )
        }
        return AidenteL10n.t(
            "暂停时会以当前电量为上限。部分机型在电量高于上限时仍可能使用电池供电。",
            "Pausing sets the limit to the current charge. Some models may use battery power above the limit."
        )
    }

    var body: some View {
        AidenteSettingsPage {
            AidenteCard(
                "充电管理",
                subtitle: "设置充电上限，减少电池保持满电的时间。",
                icon: "battery.75percent",
                colors: AidenteTheme.chargingColors
            ) {
                AidenteSettingToggle(
                    "管理充电",
                    subtitle: "安装、更新或移除后台服务时，需要管理员授权。",
                    icon: "switch.2",
                    colors: AidenteTheme.chargingColors,
                    isOn: Binding(
                        get: { manageCharging },
                        set: { toggleManageCharging($0) }
                    )
                )
                .disabled(!hasAnyControl || helperManager.isBusy)
                .opacity(
                    (!hasAnyControl || helperManager.helperStatus == .requiresApproval)
                        ? 0.50 : 1
                )

                if helperManager.helperStatus == .requiresApproval {
                    AidenteNotice(
                        text: "请前往“系统设置 → 通用 → 登录项与扩展”批准 Aidente，然后返回这里重新检查。",
                        icon: "person.badge.shield.checkmark.fill",
                        colors: AidenteTheme.automationColors
                    )

                    Button {
                        checkApprovalStatus()
                    } label: {
                        Label(
                            AidenteL10n.t("重新检查授权"),
                            systemImage: "arrow.clockwise.circle.fill"
                        )
                    }
                    .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.generalColors))
                }

                if helperManager.isRunningFromDiskImage {
                    AidenteNotice(
                        text: "请退出 Aidente，将它从磁盘映像拖入“应用程序”后再打开。",
                        icon: "externaldrive.badge.exclamationmark",
                        colors: [AidenteTheme.coral, AidenteTheme.amber]
                    )
                }

                if let registrationError = helperManager.registrationError {
                    AidenteNotice(
                        text: AidenteL10n.t(
                            "后台控制服务登记失败：\(registrationError)",
                            "Background control service registration failed: \(registrationError)"
                        ),
                        icon: "person.badge.shield.exclamationmark.fill",
                        colors: [AidenteTheme.coral, AidenteTheme.amber]
                    )
                }

                if !hasAnyControl {
                    AidenteNotice(
                        text: "此设备不支持充电管理，仍可查看电池状态。",
                        icon: "laptopcomputer.trianglebadge.exclamationmark",
                        colors: [AidenteTheme.coral, AidenteTheme.amber]
                    )
                }

                if hasAnyControl {
                    AidenteNotice(
                        text: chargingExplanation,
                        icon: "info.circle",
                        colors: AidenteTheme.generalColors
                    )
                }

                if manageCharging {
                    AidenteRowDivider()
                    AidenteControlRow(
                        "充电上限",
                        subtitle: capabilities.nativeChargeControl
                            ? "按 macOS 显示的电量控制。设为 100% 可解除上限。"
                            : "可设为 10% 至 100%，每次调整 1%。",
                        icon: "target",
                        colors: AidenteTheme.chargingColors
                    ) {
                        HStack(spacing: 9) {
                            Slider(
                                value: Binding(
                                    get: { Double(chargeLimit) },
                                    set: { chargeLimit = Int($0) }
                                ),
                                in: 10...100,
                                step: 1
                            )
                            .frame(width: 190)
                            .accessibilityLabel(AidenteL10n.t("充电上限"))
                            .accessibilityValue("\(chargeLimit)%")

                            Text("\(chargeLimit)%")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AidenteTheme.jade)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                }
            }

            if manageCharging {
                AidenteCard(
                    "快捷操作",
                    subtitle: "仅本次生效，保留原来的充电上限。",
                    icon: "bolt.circle.fill",
                    colors: AidenteTheme.automationColors
                ) {
                    AidenteInsetPanel {
                        HStack {
                            Text(AidenteL10n.t("当前状态"))
                                .foregroundStyle(.secondary)
                            Spacer()
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(
                                        chargeManager.controlError == nil
                                            ? AidenteTheme.jade : AidenteTheme.coral
                                    )
                                    .frame(width: 8, height: 8)
                                    .shadow(
                                        color: (
                                            chargeManager.controlError == nil
                                                ? AidenteTheme.jade : AidenteTheme.coral
                                        ).opacity(0.7),
                                        radius: 3
                                    )
                                Text(chargeManager.operationStatusTitle)
                                    .font(.headline)
                            }
                        }
                    }

                    if let controlError = chargeManager.controlError {
                        AidenteNotice(
                            text: controlError,
                            icon: "exclamationmark.shield.fill",
                            colors: [AidenteTheme.coral, AidenteTheme.amber]
                        )

                        Button {
                            repairControlService()
                        } label: {
                            Label(
                                AidenteL10n.t("修复控制服务"),
                                systemImage: "wrench.and.screwdriver.fill"
                            )
                        }
                        .buttonStyle(
                            AidenteActionButtonStyle(colors: AidenteTheme.automationColors)
                        )
                        .disabled(helperManager.isRunningFromDiskImage)
                    }

                    HStack(spacing: 10) {
                        Button {
                            if chargeManager.topUpActive {
                                chargeManager.stopTopUp()
                            } else {
                                chargeManager.startTopUp()
                            }
                        } label: {
                            Label(
                                AidenteL10n.t(
                                    chargeManager.topUpActive ? "停止补电" : "临时充至 100%"
                                ),
                                systemImage: "bolt.fill"
                            )
                        }
                        .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.automationColors))

                        Button {
                            if chargeManager.calibrationStage == .idle {
                                chargeManager.startCalibration()
                            } else {
                                chargeManager.cancelCalibration()
                            }
                        } label: {
                            Label(
                                AidenteL10n.t(
                                    chargeManager.calibrationStage == .idle
                                        ? "开始校准" : "取消校准"
                                ),
                                systemImage: "arrow.triangle.2.circlepath"
                            )
                        }
                        .buttonStyle(AidenteActionButtonStyle(colors: AidenteTheme.dashboardColors))
                        .disabled(!chargeManager.calibrationAvailable)

                        Button {
                            if chargeManager.manualPauseActive {
                                chargeManager.resumeNormalManagement()
                            } else {
                                chargeManager.pauseCharging()
                            }
                        } label: {
                            Label(
                                AidenteL10n.t(
                                    chargeManager.manualPauseActive ? "恢复自动管理" : "暂停充电"
                                ),
                                systemImage: chargeManager.manualPauseActive
                                    ? "play.fill" : "pause.fill"
                            )
                        }
                        .buttonStyle(AidenteActionButtonStyle(colors: [.secondary]))
                    }

                    if !chargeManager.calibrationAvailable {
                        Text(AidenteL10n.t("当前充电模式不支持手动校准"))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }

                if !capabilities.nativeChargeControl {
                    AidenteCard(
                        "自动放电",
                        subtitle: AidenteL10n.t("接入电源或调低上限时，若电量比上限高出 2 个百分点或更多，会主动放电至上限。", "On connection or after lowering the limit, discharge to the limit if the battery is more than one percentage point above it."),
                        icon: "arrow.down.circle.fill",
                        colors: AidenteTheme.generalColors
                    ) {
                        AidenteSettingToggle(
                            "启用自动放电",
                            subtitle: "到达目标后自动恢复适配器供电",
                            icon: "battery.25percent",
                            colors: AidenteTheme.generalColors,
                            isOn: $automaticDischarge
                        )
                        .disabled(!hasAdapterControl)
                        .opacity(hasAdapterControl ? 1 : 0.5)

                        if !hasAdapterControl {
                            AidenteNotice(text: "当前设备不支持适配器控制。")
                        }
                    }
                }

                AidenteCard(
                    "睡眠与退出行为",
                    subtitle: "设置 Mac 睡眠或退出 Aidente 后的充电方式。",
                    icon: "moon.stars.fill",
                    colors: AidenteTheme.advancedColors
                ) {
                    AidenteSettingToggle(
                        "达到上限前阻止睡眠",
                        icon: "moon.zzz.fill",
                        colors: AidenteTheme.advancedColors,
                        isOn: $disableSleepUntilChargeLimit
                    )
                    AidenteRowDivider()
                    AidenteSettingToggle(
                        "睡眠时暂停充电",
                        icon: "bed.double.fill",
                        colors: [AidenteTheme.ocean, AidenteTheme.violet],
                        isOn: $stopChargingWhileSleeping
                    )
                    AidenteRowDivider()
                    AidenteSettingToggle(
                        "退出 Aidente 后保持暂停",
                        subtitle: "适合快速用户切换或临时退出应用",
                        icon: "door.left.hand.closed",
                        colors: [AidenteTheme.coral, AidenteTheme.amber],
                        isOn: $stopChargingWhenAppClosed
                    )
                }

                if chargeManager.calibrationAvailable {
                    AidenteCard(
                        "电池校准",
                        subtitle: "充至 100% → 放电 → 再充满 → 满电保持 → 恢复原上限。",
                        icon: "arrow.triangle.2.circlepath.circle.fill",
                        colors: AidenteTheme.dashboardColors
                    ) {
                        AidenteControlRow(
                            "放电目标",
                            icon: "arrow.down.to.line.compact",
                            colors: AidenteTheme.dashboardColors
                        ) {
                            HStack(spacing: 9) {
                                Slider(
                                    value: Binding(
                                        get: { Double(calibrationLowLevel) },
                                        set: { calibrationLowLevel = Int($0) }
                                    ),
                                    in: 5...20,
                                    step: 1
                                )
                                .frame(width: 170)
                                Text("\(calibrationLowLevel)%")
                                    .monospacedDigit()
                                    .frame(width: 45, alignment: .trailing)
                            }
                        }

                        AidenteRowDivider()

                        AidenteControlRow(
                            "满电保持时间",
                            icon: "timer",
                            colors: AidenteTheme.automationColors
                        ) {
                            Stepper(
                                AidenteL10n.t(
                                    "\(calibrationHoldMinutes) 分钟",
                                    "\(calibrationHoldMinutes) min"
                                ),
                                value: $calibrationHoldMinutes,
                                in: 15...120,
                                step: 15
                            )
                        }
                    }
                }

                if !capabilities.nativeChargeControl {
                    AidenteCard(
                        "巡航模式",
                        subtitle: "电量回落到设定范围后再充电，减少频繁补电。",
                        icon: "sailboat.fill",
                        colors: AidenteTheme.generalColors
                    ) {
                        AidenteSettingToggle(
                            "启用巡航模式",
                            icon: "water.waves",
                            colors: AidenteTheme.generalColors,
                            isOn: $sailingMode
                        )
                        .disabled(!hasChargingControl)
                        .opacity(hasChargingControl ? 1 : 0.5)

                        if sailingMode {
                            AidenteRowDivider()
                            AidenteControlRow(
                                "回落幅度",
                                icon: "arrow.down.right",
                                colors: AidenteTheme.generalColors
                            ) {
                                HStack(spacing: 9) {
                                    Slider(
                                        value: Binding(
                                            get: { Double(sailingRange) },
                                            set: { sailingModeLimit = Int($0) }
                                        ),
                                        in: Double(minimumSailingRange)...20,
                                        step: 1
                                    )
                                    .frame(width: 150)
                                    Text("\(sailingRange)%")
                                        .monospacedDigit()
                                        .frame(width: 44, alignment: .trailing)
                                }
                            }

                            AidenteControlRow(
                                "恢复充电电量",
                                icon: "play.circle.fill",
                                colors: AidenteTheme.chargingColors
                            ) {
                                Text("\(sailingResumePercentage)%")
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(AidenteTheme.jade)
                            }
                        }
                    }
                }

                AidenteCard(
                    "高温保护",
                    subtitle: "超过温度上限时暂停充电，每 5 分钟检查一次。降至上限以下至少 1°C 后解除保护。",
                    icon: "thermometer.high",
                    colors: [AidenteTheme.amber, AidenteTheme.coral]
                ) {
                    AidenteSettingToggle(
                        "启用高温保护",
                        icon: "flame.fill",
                        colors: [AidenteTheme.amber, AidenteTheme.coral],
                        isOn: $enableHeatProtectionMode
                    )
                    .disabled(!hasChargingControl)
                    .opacity(hasChargingControl ? 1 : 0.5)

                    if enableHeatProtectionMode {
                        AidenteRowDivider()
                        AidenteControlRow(
                            "温度上限",
                            icon: "thermometer.medium",
                            colors: [AidenteTheme.amber, AidenteTheme.coral]
                        ) {
                            HStack(spacing: 9) {
                                Slider(
                                    value: Binding(
                                        get: { Double(heatProtectionLimit) },
                                        set: { heatProtectionLimit = Int($0) }
                                    ),
                                    in: 30...50,
                                    step: 1
                                )
                                .frame(width: 160)
                                Text("\(heatProtectionLimit)°C")
                                    .monospacedDigit()
                                    .frame(width: 50, alignment: .trailing)
                            }
                        }
                    }
                }

                if hasMagSafe {
                    AidenteCard(
                        "MagSafe 指示灯",
                        subtitle: "在受支持机型上用颜色显示充电、暂停和保护状态。",
                        icon: "lightbulb.led.fill",
                        colors: AidenteTheme.automationColors
                    ) {
                        AidenteSettingToggle(
                            "由 Aidente 控制指示灯",
                            icon: "lightbulb.fill",
                            colors: AidenteTheme.automationColors,
                            isOn: $manageMagSafeLED
                        )
                        .disabled(!capabilities.magsafeLEDControl)
                        .opacity(capabilities.magsafeLEDControl ? 1 : 0.5)

                        if manageMagSafeLED && enableHeatProtectionMode {
                            AidenteRowDivider()
                            AidenteControlRow(
                                "高温保护时的灯光",
                                icon: "lightspectrum.horizontal",
                                colors: AidenteTheme.automationColors
                            ) {
                                Picker("", selection: $heatProtectionMagSafeLEDState) {
                                    Text(AidenteL10n.t("关闭")).tag(MagSafeLEDState.off)
                                    Text(AidenteL10n.t("绿色")).tag(MagSafeLEDState.green)
                                    Text(AidenteL10n.t("橙色")).tag(MagSafeLEDState.orange)
                                    Text(AidenteL10n.t("橙色慢闪"))
                                        .tag(MagSafeLEDState.blinkOrangeSlow)
                                    Text(AidenteL10n.t("橙色快闪"))
                                        .tag(MagSafeLEDState.blinkOrangeFast)
                                }
                                .labelsHidden()
                                .frame(width: 140)
                            }
                        }

                        if !capabilities.magsafeLEDControl {
                            AidenteNotice(text: "当前设备不支持 MagSafe 指示灯控制。")
                        }
                    }
                }
            }
        }
        .animation(.default, value: manageCharging)
        .animation(.default, value: sailingMode)
        .animation(.default, value: enableHeatProtectionMode)
        .animation(.default, value: manageMagSafeLED)
        .animation(.default, value: helperManager.helperStatus)
        .alert(
            AidenteL10n.t("无法更改充电管理设置"),
            isPresented: Binding(
                get: { installError != nil },
                set: { if !$0 { installError = nil } }
            )
        ) {
            Button(AidenteL10n.t("好")) { installError = nil }
        } message: {
            if let installError {
                Text(installError)
            }
        }
    }

    private func toggleManageCharging(_ enabled: Bool) {
        Task {
            do {
                if enabled {
                    try await helperManager.enableForUser()
                    manageCharging = true
                } else {
                    try await chargeManager.disableChargingManagement()
                }
            } catch {
                logger.error("Failed to \(enabled ? "install" : "uninstall") charging helper: \(error)")
                installError = error.localizedDescription
            }
        }
    }

    private func checkApprovalStatus() {
        helperManager.refreshStatus()
        if helperManager.helperStatus == .installed {
            toggleManageCharging(true)
        }
    }

    private func repairControlService() {
        Task {
            do {
                try await helperManager.repair()
                if helperManager.helperStatus == .installed {
                    manageCharging = true
                    chargeManager.retryControlAfterRepair()
                }
            } catch {
                logger.error("Failed to repair charging helper: \(error)")
                installError = error.localizedDescription
            }
        }
    }
}
