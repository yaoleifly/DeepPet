import Cocoa
import QuartzCore

// MARK: - 原生毛玻璃 AI 双引擎配置向导 (NSPanel)
class SetupWizardWindow: NSPanel {
    static let shared = SetupWizardWindow()

    // 容器与毛玻璃背景
    private let bgVisualView = NSVisualEffectView()
    private let contentViewBox = NSView()

    // 步骤栏
    private let stepIndicator = NSTextField(labelWithString: "")
    private let headerTitle = NSTextField(labelWithString: "")
    private let headerDesc = NSTextField(labelWithString: "")

    // 当前向导状态
    private var currentStep = 1
    private var discoveredModels: [DiscoveredModelItem] = []
    private var selectedModel: DiscoveredModelItem?
    private var gatewayBaseURL: URL = URL(string: "http://localhost:20128")!
    private var apiKeyInput: String = ""
    private var pingLatency: Int? = nil

    // UI 组件
    // Step 1: Doctor
    private let doctorContainer = NSView()
    private let nodeStatusLabel = NSTextField(labelWithString: "")
    private let dshStatusLabel = NSTextField(labelWithString: "")
    private let webStatusLabel = NSTextField(labelWithString: "")
    private let gwStatusLabel = NSTextField(labelWithString: "")

    // Step 2: Connection
    private let connectionContainer = NSView()
    private let urlField = NSTextField()
    private let keyField = NSSecureTextField()
    private let probeStatusLabel = NSTextField(labelWithString: "")
    private let probeLoadingIndicator = NSProgressIndicator()

    // Step 3: Models
    private let modelsContainer = NSView()
    private let comboRecommendCard = NSView()
    private let comboTitleLabel = NSTextField(labelWithString: "")
    private let comboDescLabel = NSTextField(labelWithString: "")
    private let modelSelectPopUp = NSPopUpButton()

    // Step 4: Preview
    private let previewContainer = NSView()
    private let previewSummaryView = NSTextView()

    // 底部控制按钮
    private let prevButton = NSButton()
    private let nextButton = NSButton()
    private let cancelButton = NSButton()

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
            styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        self.titlebarAppearsTransparent = true
        self.titleVisibility = .hidden
        self.isMovableByWindowBackground = true
        self.level = .floating
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true
        self.center()

        setupBaseUI()
    }

    private func setupBaseUI() {
        bgVisualView.frame = NSRect(x: 0, y: 0, width: 520, height: 420)
        bgVisualView.material = .hudWindow
        bgVisualView.state = .active
        bgVisualView.blendingMode = .behindWindow
        bgVisualView.wantsLayer = true
        bgVisualView.layer?.cornerRadius = 16
        bgVisualView.layer?.masksToBounds = true
        bgVisualView.layer?.borderWidth = 0.5
        bgVisualView.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.3).cgColor

        // 头部导航
        stepIndicator.frame = NSRect(x: 28, y: 372, width: 464, height: 16)
        stepIndicator.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .bold)
        stepIndicator.textColor = NSColor(red: 0.2, green: 0.65, blue: 1.0, alpha: 1.0)
        stepIndicator.stringValue = "STEP 1 OF 4"
        bgVisualView.addSubview(stepIndicator)

        headerTitle.frame = NSRect(x: 28, y: 342, width: 464, height: 26)
        headerTitle.font = NSFont.systemFont(ofSize: 18, weight: .bold)
        headerTitle.textColor = .labelColor
        headerTitle.stringValue = "🐾 AI 双引擎环境就绪自检 (Dual Doctor)"
        bgVisualView.addSubview(headerTitle)

        headerDesc.frame = NSRect(x: 28, y: 320, width: 464, height: 18)
        headerDesc.font = NSFont.systemFont(ofSize: 12, weight: .regular)
        headerDesc.textColor = .secondaryLabelColor
        headerDesc.stringValue = "自动检测 DSH 智能体核心与 9Router 多模型网关就绪状态"
        bgVisualView.addSubview(headerDesc)

        // 中部容器
        contentViewBox.frame = NSRect(x: 28, y: 68, width: 464, height: 236)
        bgVisualView.addSubview(contentViewBox)

        // 底部按钮栏
        cancelButton.frame = NSRect(x: 28, y: 20, width: 80, height: 32)
        cancelButton.title = "取消"
        cancelButton.bezelStyle = .rounded
        cancelButton.target = self
        cancelButton.action = #selector(cancelAction)
        bgVisualView.addSubview(cancelButton)

        prevButton.frame = NSRect(x: 280, y: 20, width: 96, height: 32)
        prevButton.title = "上一步"
        prevButton.bezelStyle = .rounded
        prevButton.target = self
        prevButton.action = #selector(prevStepAction)
        bgVisualView.addSubview(prevButton)

        nextButton.frame = NSRect(x: 386, y: 20, width: 106, height: 32)
        nextButton.title = "下一步 ▶"
        nextButton.bezelStyle = .rounded
        nextButton.keyEquivalent = "\r"
        nextButton.target = self
        nextButton.action = #selector(nextStepAction)
        bgVisualView.addSubview(nextButton)

        setupStepViews()
        self.contentView = bgVisualView
    }

    private func setupStepViews() {
        setupStep1DoctorView()
        setupStep2ConnectionView()
        setupStep3ModelsView()
        setupStep4PreviewView()
    }

    // MARK: - Step 1: Doctor View
    private func setupStep1DoctorView() {
        doctorContainer.frame = contentViewBox.bounds

        let card = NSView(frame: NSRect(x: 0, y: 20, width: 464, height: 200))
        card.wantsLayer = true
        card.layer?.cornerRadius = 10
        card.layer?.backgroundColor = NSColor.controlBackgroundColor.withAlphaComponent(0.4).cgColor
        card.layer?.borderWidth = 0.5
        card.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.2).cgColor

        nodeStatusLabel.frame = NSRect(x: 20, y: 148, width: 424, height: 24)
        nodeStatusLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)

        dshStatusLabel.frame = NSRect(x: 20, y: 110, width: 424, height: 24)
        dshStatusLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)

        webStatusLabel.frame = NSRect(x: 20, y: 72, width: 424, height: 24)
        webStatusLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)

        gwStatusLabel.frame = NSRect(x: 20, y: 34, width: 424, height: 24)
        gwStatusLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)

        card.addSubview(nodeStatusLabel)
        card.addSubview(dshStatusLabel)
        card.addSubview(webStatusLabel)
        card.addSubview(gwStatusLabel)
        doctorContainer.addSubview(card)
    }

    // MARK: - Step 2: Connection View
    private func setupStep2ConnectionView() {
        connectionContainer.frame = contentViewBox.bounds

        let urlTitle = NSTextField(labelWithString: "网关基础地址 (Base URL):")
        urlTitle.frame = NSRect(x: 0, y: 206, width: 464, height: 18)
        urlTitle.font = NSFont.systemFont(ofSize: 12, weight: .bold)

        urlField.frame = NSRect(x: 0, y: 172, width: 464, height: 28)
        urlField.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        urlField.stringValue = "http://localhost:20128"

        let keyTitle = NSTextField(labelWithString: "API 访问密钥 (API Key):")
        keyTitle.frame = NSRect(x: 0, y: 138, width: 464, height: 18)
        keyTitle.font = NSFont.systemFont(ofSize: 12, weight: .bold)

        keyField.frame = NSRect(x: 0, y: 104, width: 464, height: 28)
        keyField.placeholderString = "留空即使用免鉴权模式 (默认)"

        let probeBtn = NSButton(frame: NSRect(x: 0, y: 56, width: 180, height: 32))
        probeBtn.title = "⚡ 即时探活与测速"
        probeBtn.bezelStyle = .rounded
        probeBtn.target = self
        probeBtn.action = #selector(performProbeInStep2)

        probeLoadingIndicator.frame = NSRect(x: 190, y: 62, width: 20, height: 20)
        probeLoadingIndicator.style = .spinning
        probeLoadingIndicator.isDisplayedWhenStopped = false

        probeStatusLabel.frame = NSRect(x: 0, y: 16, width: 464, height: 32)
        probeStatusLabel.font = NSFont.systemFont(ofSize: 12, weight: .regular)
        probeStatusLabel.textColor = .secondaryLabelColor

        connectionContainer.addSubview(urlTitle)
        connectionContainer.addSubview(urlField)
        connectionContainer.addSubview(keyTitle)
        connectionContainer.addSubview(keyField)
        connectionContainer.addSubview(probeBtn)
        connectionContainer.addSubview(probeLoadingIndicator)
        connectionContainer.addSubview(probeStatusLabel)
    }

    // MARK: - Step 3: Models View
    private func setupStep3ModelsView() {
        modelsContainer.frame = contentViewBox.bounds

        comboRecommendCard.frame = NSRect(x: 0, y: 110, width: 464, height: 116)
        comboRecommendCard.wantsLayer = true
        comboRecommendCard.layer?.cornerRadius = 10
        comboRecommendCard.layer?.backgroundColor = NSColor(red: 0.1, green: 0.5, blue: 0.2, alpha: 0.15).cgColor
        comboRecommendCard.layer?.borderWidth = 1.0
        comboRecommendCard.layer?.borderColor = NSColor(red: 0.2, green: 0.8, blue: 0.3, alpha: 0.4).cgColor

        let badge = NSTextField(labelWithString: "🌟 动态优先推荐主模型 (Combo 容灾)")
        badge.frame = NSRect(x: 14, y: 84, width: 436, height: 18)
        badge.font = NSFont.systemFont(ofSize: 11, weight: .bold)
        badge.textColor = NSColor(red: 0.3, green: 0.85, blue: 0.4, alpha: 1.0)

        comboTitleLabel.frame = NSRect(x: 14, y: 52, width: 436, height: 26)
        comboTitleLabel.font = NSFont.monospacedSystemFont(ofSize: 16, weight: .bold)
        comboTitleLabel.textColor = .labelColor

        comboDescLabel.frame = NSRect(x: 14, y: 14, width: 436, height: 32)
        comboDescLabel.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        comboDescLabel.textColor = .secondaryLabelColor

        comboRecommendCard.addSubview(badge)
        comboRecommendCard.addSubview(comboTitleLabel)
        comboRecommendCard.addSubview(comboDescLabel)

        let chooseOtherTitle = NSTextField(labelWithString: "也可以手动指定为其他主模型:")
        chooseOtherTitle.frame = NSRect(x: 0, y: 68, width: 464, height: 18)
        chooseOtherTitle.font = NSFont.systemFont(ofSize: 12, weight: .bold)

        modelSelectPopUp.frame = NSRect(x: 0, y: 32, width: 464, height: 28)
        modelSelectPopUp.target = self
        modelSelectPopUp.action = #selector(onModelSelectedChanged)

        modelsContainer.addSubview(comboRecommendCard)
        modelsContainer.addSubview(chooseOtherTitle)
        modelsContainer.addSubview(modelSelectPopUp)
    }

    // MARK: - Step 4: Preview View
    private func setupStep4PreviewView() {
        previewContainer.frame = contentViewBox.bounds

        let scroll = NSScrollView(frame: NSRect(x: 0, y: 10, width: 464, height: 216))
        scroll.hasVerticalScroller = true
        scroll.borderType = .noBorder
        scroll.wantsLayer = true
        scroll.layer?.cornerRadius = 8
        scroll.layer?.backgroundColor = NSColor.controlBackgroundColor.withAlphaComponent(0.3).cgColor

        previewSummaryView.frame = scroll.bounds
        previewSummaryView.isEditable = false
        previewSummaryView.font = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)
        previewSummaryView.backgroundColor = .clear
        scroll.documentView = previewSummaryView

        previewContainer.addSubview(scroll)
    }

    // MARK: - 步骤切换与渲染逻辑
    func presentWizard() {
        currentStep = 1
        updateStepUI()
        self.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        runDoctorProbe()
    }

    private func updateStepUI() {
        contentViewBox.subviews.forEach { $0.removeFromSuperview() }
        prevButton.isHidden = (currentStep == 1)

        switch currentStep {
        case 1:
            stepIndicator.stringValue = "STEP 1 OF 4"
            headerTitle.stringValue = "🐾 AI 双引擎环境就绪自检 (Dual Doctor)"
            headerDesc.stringValue = "自动检测 DSH 智能体核心与 9Router 多模型网关就绪状态"
            nextButton.title = "下一步: 配置网关 ▶"
            contentViewBox.addSubview(doctorContainer)

        case 2:
            stepIndicator.stringValue = "STEP 2 OF 4"
            headerTitle.stringValue = "🌐 9Router 网关连接与即时探活"
            headerDesc.stringValue = "输入网关地址并验证网络延迟与通信健康度"
            nextButton.title = "下一步: 模型发现 ▶"
            contentViewBox.addSubview(connectionContainer)

        case 3:
            stepIndicator.stringValue = "STEP 3 OF 4"
            headerTitle.stringValue = "🔀 模型发现与 Combo 优先优选"
            headerDesc.stringValue = "动态解析网关支持的全部模型，并自动推荐最佳高可用容灾主模型"
            nextButton.title = "下一步: 确认落盘 ▶"
            contentViewBox.addSubview(modelsContainer)

        case 4:
            stepIndicator.stringValue = "STEP 4 OF 4"
            headerTitle.stringValue = "🛡️ 配置变更预览与安全落盘"
            headerDesc.stringValue = "将以原子方式无损写入 settings.yaml 并备份快照"
            nextButton.title = "✅ 确认并应用"
            contentViewBox.addSubview(previewContainer)
            renderStep4Preview()

        default: break
        }
    }

    // MARK: - Step 1 探测执行
    private func runDoctorProbe() {
        nodeStatusLabel.stringValue = "• Node.js: ⏳ 正在检测..."
        dshStatusLabel.stringValue = "• DSH 核心: ⏳ 正在检测..."
        webStatusLabel.stringValue = "• DSH Web 交互端口: ⏳ 正在检测..."
        gwStatusLabel.stringValue = "• 9Router 模型网关: ⏳ 正在探测..."

        DSHEnvironmentDoctor.shared.checkEnvironment { [weak self] in
            guard let self = self else { return }
            let doc = DSHEnvironmentDoctor.shared
            self.nodeStatusLabel.stringValue = doc.hasNode ? "• Node.js 运行时:  🟢 已就绪" : "• Node.js 运行时:  🔴 未检测到"
            self.dshStatusLabel.stringValue = doc.isDSHInstalled ? "• DSH 智能体核心: 🟢 已安装" : "• DSH 智能体核心: 🔴 未安装"
        }

        let nc = Process()
        nc.executableURL = URL(fileURLWithPath: "/usr/bin/nc")
        nc.arguments = ["-z", "127.0.0.1", "3080"]
        try? nc.run()
        nc.waitUntilExit()
        let port3080Open = (nc.terminationStatus == 0)
        webStatusLabel.stringValue = port3080Open ? "• DSH 交互服务:  🟢 3080 端口正常运行" : "• DSH 交互服务:  ⚪ 3080 端口待启动"

        GatewayHealthMonitor.shared.probeGatewayLatency { [weak self] res in
            guard let self = self else { return }
            self.pingLatency = res.latencyMs
            if res.isOnline {
                self.gwStatusLabel.stringValue = "• 9Router AI 网关: 🟢 在线 (\(res.latencyMs ?? 0)ms • \(res.activeProviderCount) 模型)"
            } else {
                self.gwStatusLabel.stringValue = "• 9Router AI 网关: ⚪ 待连接 (默认 http://localhost:20128)"
            }
        }
    }

    // MARK: - Step 2 探活按钮
    @objc private func performProbeInStep2() {
        let rawUrl = urlField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: rawUrl) else {
            probeStatusLabel.stringValue = "❌ 请输入有效的 URL 格式"
            return
        }

        gatewayBaseURL = url
        apiKeyInput = keyField.stringValue

        probeLoadingIndicator.startAnimation(nil)
        probeStatusLabel.stringValue = "正在连接 \(url.absoluteString)..."

        GatewayHealthMonitor.shared.probeTargetURL(url, apiKey: apiKeyInput) { [weak self] res in
            guard let self = self else { return }
            self.probeLoadingIndicator.stopAnimation(nil)
            self.pingLatency = res.latencyMs

            if res.isOnline {
                self.probeStatusLabel.textColor = NSColor(red: 0.2, green: 0.8, blue: 0.3, alpha: 1.0)
                self.probeStatusLabel.stringValue = "🟢 探活成功！往返延迟: \(res.latencyMs ?? 0)ms · 发现 \(res.activeProviderCount) 款可用模型"
            } else {
                self.probeStatusLabel.textColor = NSColor.systemRed
                self.probeStatusLabel.stringValue = "🔴 无法连接至网关，请检查本地 9Router 是否已拉起，或复制 curl 排查。"
            }
        }
    }

    // MARK: - Step 3 模型拉取与下拉选择
    private func loadStep3Models() {
        probeLoadingIndicator.startAnimation(nil)
        GatewayHealthMonitor.shared.fetchAndRankModels(from: gatewayBaseURL, apiKey: apiKeyInput) { [weak self] success, models, recommended in
            guard let self = self else { return }
            self.probeLoadingIndicator.stopAnimation(nil)
            self.discoveredModels = models
            self.selectedModel = recommended

            if success, let rec = recommended {
                self.comboTitleLabel.stringValue = rec.id
                self.comboDescLabel.stringValue = rec.isCombo
                    ? "✨ 自动容灾组合模型：由 9Router 根据上游健康度智能自动故障转移与轮换。"
                    : "⚡ 主力推理模型：具备深度思考与工具执行能力。"

                self.modelSelectPopUp.removeAllItems()
                for m in models {
                    self.modelSelectPopUp.addItem(withTitle: m.displayName)
                }
                self.modelSelectPopUp.selectItem(withTitle: rec.displayName)
            }
        }
    }

    @objc private func onModelSelectedChanged() {
        let idx = modelSelectPopUp.indexOfSelectedItem
        if idx >= 0 && idx < discoveredModels.count {
            selectedModel = discoveredModels[idx]
        }
    }

    // MARK: - Step 4 渲染差异预览
    private func renderStep4Preview() {
        guard let active = selectedModel else { return }
        let cleanUrl = gatewayBaseURL.absoluteString.replacingOccurrences(of: "/v1", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        let text = """
============================================================
📋 即将以原子方式无损写入 DSH 配置：
============================================================
• 注入 Provider      : ninerouter
• 网关 BaseURL       : \(cleanUrl)/v1
• 探活 RTT 往返延迟  : \(pingLatency.map { "\($0) ms" } ?? "正常")
• 动态发现模型总数   : \(discoveredModels.count) 款
• 当前激活主模型     : \(active.id) \(active.isCombo ? "(🔀 自动容灾)" : "")
• API 凭据存储       : ~/.dsh/.credentials.yaml (权限 600)
• 自动安全快照       : ~/.dsh/settings.yaml.bak

💡 本次操作仅合并更新 ninerouter 节点，绝不影响现有 DeepSeek 官方直连或其他自定义 Provider。
"""
        previewSummaryView.string = text
    }

    // MARK: - 动作响应
    @objc private func prevStepAction() {
        if currentStep > 1 {
            currentStep -= 1
            updateStepUI()
        }
    }

    @objc private func nextStepAction() {
        if currentStep == 1 {
            currentStep = 2
            updateStepUI()
        } else if currentStep == 2 {
            currentStep = 3
            updateStepUI()
            loadStep3Models()
        } else if currentStep == 3 {
            currentStep = 4
            updateStepUI()
        } else if currentStep == 4 {
            applyAndFinish()
        }
    }

    private func applyAndFinish() {
        guard let active = selectedModel else { return }
        nextButton.isEnabled = false
        nextButton.title = "正在落盘..."

        GatewayHealthMonitor.shared.applyGatewayConfiguration(
            baseURL: gatewayBaseURL,
            apiKey: apiKeyInput,
            models: discoveredModels,
            activeModel: active
        ) { [weak self] success, msg in
            guard let self = self else { return }
            self.nextButton.isEnabled = true
            if success {
                let alert = NSAlert()
                alert.messageText = "🎉 配置成功并已生效"
                alert.informativeText = "已为 DSH 无损配置 9Router AI 网关，当前主模型已切换为 [\(active.id)]。"
                alert.alertStyle = .informational
                alert.addButton(withTitle: "完成")
                alert.runModal()
                self.close()
            } else {
                let alert = NSAlert()
                alert.messageText = "❌ 落盘遇到问题"
                alert.informativeText = msg
                alert.alertStyle = .critical
                alert.runModal()
            }
        }
    }

    @objc private func cancelAction() {
        self.close()
    }
}
