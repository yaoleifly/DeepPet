import Cocoa
import QuartzCore
import ServiceManagement
import UserNotifications

// MARK: - 环境健康检查与安装引导器
class DSHEnvironmentDoctor {
    static let shared = DSHEnvironmentDoctor()

    var isDSHInstalled: Bool = false
    var hasNode: Bool = false
    var hasNpm: Bool = false
    var isInstallingDSH: Bool = false

    static var envPrefix: String {
        "export PATH=\"/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:$HOME/.nvm/versions/node/$(ls $HOME/.nvm/versions/node 2>/dev/null | tail -1)/bin:$HOME/.fnm/current/bin:$HOME/.local/bin:$PATH\"; "
    }

    func checkEnvironment(completion: @escaping () -> Void) {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }

            // 1. 检查 which dsh
            let dshCheck = Process()
            dshCheck.executableURL = URL(fileURLWithPath: "/bin/zsh")
            dshCheck.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)which dsh"]
            try? dshCheck.run()
            dshCheck.waitUntilExit()
            self.isDSHInstalled = (dshCheck.terminationStatus == 0)

            // 2. 检查 node
            let nodeCheck = Process()
            nodeCheck.executableURL = URL(fileURLWithPath: "/bin/zsh")
            nodeCheck.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)which node"]
            try? nodeCheck.run()
            nodeCheck.waitUntilExit()
            self.hasNode = (nodeCheck.terminationStatus == 0)

            // 3. 检查 npm
            let npmCheck = Process()
            npmCheck.executableURL = URL(fileURLWithPath: "/bin/zsh")
            npmCheck.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)which npm"]
            try? npmCheck.run()
            npmCheck.waitUntilExit()
            self.hasNpm = (npmCheck.terminationStatus == 0)

            DispatchQueue.main.async {
                completion()
            }
        }
    }

    // 一键安装 DSH
    func installDSH(completion: @escaping (Bool, String) -> Void) {
        guard !isInstallingDSH else {
            completion(false, "安装正在进行中")
            return
        }

        isInstallingDSH = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let task = Process()
            let pipe = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            task.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)npm install -g @deepseek-ai/dsh"]
            task.standardOutput = pipe
            task.standardError = pipe

            try? task.run()
            task.waitUntilExit()

            let success = (task.terminationStatus == 0)
            let outData = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: outData, encoding: .utf8) ?? ""

            self.isInstallingDSH = false
            self.isDSHInstalled = success

            DispatchQueue.main.async {
                completion(success, output)
            }
        }
    }
}

// MARK: - 支持鼠标悬停感知的状态栏按钮
class HoverTrackingButton: NSStatusBarButton {
    var onMouseEnter: (() -> Void)?
    var onMouseExit: (() -> Void)?
    private var trackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea { removeTrackingArea(existing) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onMouseEnter?()
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onMouseExit?()
    }
}

// MARK: - 主控程序 (AppDelegate)
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var runnerView: HardwareAcceleratedRunnerView!
    var metricsCollector = MetricsCollector()
    var metrics = DSHMetrics()
    var envDoctor = DSHEnvironmentDoctor.shared
    var bubbleWindow = GlanceBubbleWindow()
    var bubbleTimer: Timer?

    var isRunning = false
    var currentPort = 3080
    var pid: Int32 = 0
    var uptimeSeconds: Int = 0

    var monitorTimer: Timer?
    var process: Process?
    var dshVersion: String = "未安装"
    var isUpdatingDSH: Bool = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        requestNotificationAuthorization()
        setupStatusItem()
        startLightweightMonitor()

        // 启动时检查环境
        envDoctor.checkEnvironment { [weak self] in
            guard let self = self else { return }
            if self.envDoctor.isDSHInstalled {
                self.fetchDSHVersion()
                self.checkHealthAndRefresh()

                // 若未配置任何第三方网关模型，弹出双引擎配置向导引导
                let gw = GatewayHealthMonitor.shared.resolveGatewayBaseURL()
                let shown = UserDefaults.standard.bool(forKey: "DSH_Wizard_Shown")
                if !shown && (gw == nil || self.metrics.availableModels.count <= 2) {
                    UserDefaults.standard.set(true, forKey: "DSH_Wizard_Shown")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        SetupWizardWindow.shared.presentWizard()
                    }
                }
            } else {
                self.constructMenu()
                // 首次未检测到 DSH，温和弹窗引导
                self.showFirstTimeOnboardingIfNeeded()
            }
        }
    }

    func showFirstTimeOnboardingIfNeeded() {
        let shown = UserDefaults.standard.bool(forKey: "DSH_Onboarding_Shown")
        guard !shown && !envDoctor.isDSHInstalled else { return }

        UserDefaults.standard.set(true, forKey: "DSH_Onboarding_Shown")

        let alert = NSAlert()
        alert.messageText = "欢迎使用 DeepPet"
        alert.informativeText = "DeepPet 是 DeepSeek Harness 的轻量菜单栏伴侣。\n\n检测到当前系统尚未安装 DeepSeek Harness (DSH)。是否立即一键自动安装？"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "⚡ 一键自动安装 DSH")
        alert.addButton(withTitle: "暂不安装 (稍后手动)")
        alert.addButton(withTitle: "查看官方教程")

        let resp = alert.runModal()
        if resp == .alertFirstButtonReturn {
            installDshAction()
        } else if resp == .alertThirdButtonReturn {
            openDshGuide()
        }
    }

    func requestNotificationAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if !granted {
                NSLog("用户未开启通知权限")
            }
        }
    }

    func fetchDSHVersion() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let task = Process()
            let pipe = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            task.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)dsh --version"]
            task.standardOutput = pipe
            try? task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let ver = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !ver.isEmpty {
                DispatchQueue.main.async {
                    self?.dshVersion = ver
                    self?.envDoctor.isDSHInstalled = true
                    self?.constructMenu()
                }
            }
        }
    }

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = ""
            button.frame = NSRect(x: 0, y: 0, width: 36, height: 22)

            runnerView = HardwareAcceleratedRunnerView(frame: NSRect(x: 2, y: 0, width: 32, height: 22))
            let savedTheme = UserDefaults.standard.string(forKey: "DSH_RunnerTheme") ?? "cat"
            runnerView.theme = RunnerTheme(rawValue: savedTheme) ?? .cat
            runnerView.state = .offline

            button.addSubview(runnerView)

            // 安装悬停追踪
            let trackingArea = NSTrackingArea(rect: button.bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self, userInfo: nil)
            button.addTrackingArea(trackingArea)
        }
        constructMenu()
    }

    func mouseEntered(with event: NSEvent) {
        showGlanceBubble()
    }

    func mouseExited(with event: NSEvent) {
        hideGlanceBubble()
    }

    func showGlanceBubble() {
        guard let button = statusItem.button, let win = button.window else { return }

        // 计算气泡展示内容
        let title: String
        switch metrics.state {
        case .thinking: title = "⚡ 正在思考/执行工具"
        case .idle: title = "● DeepPet 待命中"
        case .offline: title = "○ DSH 服务已停止"
        case .waitingApproval: title = "⚠️ 等待权限确认"
        }

        var gwInfo = ""
        if let ping = metrics.gatewayPing {
            if ping.isOnline {
                let ms = ping.latencyMs ?? 0
                gwInfo = "⚡ \(ping.gatewayName): \(ms)ms (\(ping.activeProviderCount) 模型)"
            } else {
                gwInfo = "⚠️ \(ping.gatewayName): 离线"
            }
        }

        bubbleWindow.update(title: title, model: metrics.latestModel, context: metrics.contextGaugeString, gateway: gwInfo)

        let btnRect = button.bounds
        let winRect = button.convert(btnRect, to: nil)
        let screenRect = win.convertToScreen(winRect)

        let bubbleW: CGFloat = 230
        let bubbleH: CGFloat = 96
        let bubbleX = min(screenRect.midX - bubbleW / 2, (NSScreen.main?.frame.width ?? 1440) - bubbleW - 10)
        let bubbleY = screenRect.minY - bubbleH - 6

        bubbleWindow.setFrame(NSRect(x: bubbleX, y: bubbleY, width: bubbleW, height: bubbleH), display: true)
        bubbleWindow.alphaValue = 0.0
        bubbleWindow.orderFront(nil)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            bubbleWindow.animator().alphaValue = 1.0
        }
    }

    func hideGlanceBubble() {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            bubbleWindow.animator().alphaValue = 0.0
        }, completionHandler: { [weak self] in
            self?.bubbleWindow.orderOut(nil)
        })
    }

    // MARK: - 构建原生右键菜单
    func constructMenu() {
        let menu = NSMenu()

        // 0. 未安装 DSH 时的智能置顶引导专区
        if !envDoctor.isDSHInstalled {
            let warnHeader = NSMenuItem(title: "⚠️ 未安装 DSH 核心", action: nil, keyEquivalent: "")
            warnHeader.isEnabled = false
            menu.addItem(warnHeader)

            let guideSubmenu = NSMenu()

            if envDoctor.isInstallingDSH {
                let instItem = NSMenuItem(title: "⏳ 正在安装 DSH...", action: nil, keyEquivalent: "")
                instItem.isEnabled = false
                guideSubmenu.addItem(instItem)
            } else {
                let oneClickInstall = NSMenuItem(title: "⚡ 一键自动安装 (npm 全局)", action: #selector(installDshAction), keyEquivalent: "")
                oneClickInstall.target = self
                guideSubmenu.addItem(oneClickInstall)
            }

            guideSubmenu.addItem(NSMenuItem.separator())

            let copyCmd = NSMenuItem(title: "📋 复制终端安装命令", action: #selector(copyInstallCommand), keyEquivalent: "")
            copyCmd.target = self
            guideSubmenu.addItem(copyCmd)

            let openNode = NSMenuItem(title: "🌐 打开 Node.js 官网", action: #selector(openNodeJsSite), keyEquivalent: "")
            openNode.target = self
            guideSubmenu.addItem(openNode)

            let openGuide = NSMenuItem(title: "📖 DSH 官方文档", action: #selector(openDshGuide), keyEquivalent: "")
            openGuide.target = self
            guideSubmenu.addItem(openGuide)

            let guideRoot = NSMenuItem(title: "🚀 新手安装引导 ▶", action: nil, keyEquivalent: "")
            guideRoot.submenu = guideSubmenu
            menu.addItem(guideRoot)

            menu.addItem(NSMenuItem.separator())
        }

        // 1. Agent 状态指示
        let stateTitle: String
        switch metrics.state {
        case .offline: stateTitle = envDoctor.isDSHInstalled ? "○ 服务已停止" : "○ 待安装"
        case .idle: stateTitle = "● 服务待命"
        case .thinking: stateTitle = "⚡ 思考/执行中"
        case .waitingApproval: stateTitle = "⚠️ 等待权限确认"
        }

        let stateMenuItem = NSMenuItem(title: stateTitle, action: nil, keyEquivalent: "")
        stateMenuItem.isEnabled = false
        menu.addItem(stateMenuItem)

        if isRunning && pid > 0 {
            let pidItem = NSMenuItem(title: "   PID: \(pid)  |  时长: \(formatUptime(uptimeSeconds))", action: nil, keyEquivalent: "")
            pidItem.isEnabled = false
            menu.addItem(pidItem)
        }

        menu.addItem(NSMenuItem.separator())

        // 2. 实时负载与 AI 指标
        let metricHeader = NSMenuItem(title: "📈 实时负载", action: nil, keyEquivalent: "")
        metricHeader.isEnabled = false
        menu.addItem(metricHeader)

        let activeWsItem = NSMenuItem(title: "   工作区: \(metrics.activeWorkspaceTitle.isEmpty ? "无" : metrics.activeWorkspaceTitle)", action: nil, keyEquivalent: "")
        activeWsItem.isEnabled = false
        menu.addItem(activeWsItem)

        let statusDetailItem = NSMenuItem(title: "   状态: \(metrics.lastActiveTimeAgo)", action: nil, keyEquivalent: "")
        statusDetailItem.isEnabled = false
        menu.addItem(statusDetailItem)

        var tokenItemTitle = "   模型: \(metrics.latestModel)"
        if !metrics.modelProvider.isEmpty {
            tokenItemTitle += " (\(metrics.modelProvider))"
        }
        let tokenItem = NSMenuItem(title: tokenItemTitle, action: nil, keyEquivalent: "")
        tokenItem.isEnabled = false
        menu.addItem(tokenItem)

        // 网关探活状态与延迟展示
        if let ping = metrics.gatewayPing {
            let pingTitle: String
            if ping.isOnline {
                let ms = ping.latencyMs ?? 0
                let latencyIcon = ms < 50 ? "🟢" : (ms < 150 ? "🟡" : "🟠")
                pingTitle = "   网关: \(latencyIcon) \(ping.gatewayName) (\(ms)ms • \(ping.activeProviderCount) 模型)"
            } else {
                pingTitle = "   网关: 🔴 \(ping.gatewayName) (未响应)"
            }
            let pingItem = NSMenuItem(title: pingTitle, action: #selector(openGatewayDashboard), keyEquivalent: "")
            pingItem.target = self
            pingItem.toolTip = "点击在浏览器打开 \(ping.gatewayName) 控制台 (\(ping.endpointUrl))"
            menu.addItem(pingItem)
        }

        menu.addItem(NSMenuItem.separator())

        // 3. 项目与会话管理
        let wsHeader = NSMenuItem(title: "📊 工作区 (\(metrics.totalWorkspaces) 项目 / \(metrics.totalSessions) 会话)", action: nil, keyEquivalent: "")
        wsHeader.isEnabled = false
        menu.addItem(wsHeader)

        let wsSubmenu = NSMenu()
        for ws in metrics.recentWorkspaces {
            let wsItem = NSMenuItem(title: "\(ws.title) (\(ws.sessionCount) 会话)", action: #selector(openSpecificWorkspace(_:)), keyEquivalent: "")
            wsItem.representedObject = ws.path
            wsItem.target = self
            wsSubmenu.addItem(wsItem)
        }
        let recentWsMenu = NSMenuItem(title: "   打开项目 (Finder)", action: nil, keyEquivalent: "")
        recentWsMenu.submenu = wsSubmenu
        menu.addItem(recentWsMenu)

        menu.addItem(NSMenuItem.separator())

        // 4. 快速入口
        let openWebItem = NSMenuItem(title: "🌐 打开 Web 界面", action: #selector(openWebGUI), keyEquivalent: "o")
        openWebItem.target = self
        openWebItem.isEnabled = isRunning
        menu.addItem(openWebItem)

        let openTerminalItem = NSMenuItem(title: "💻 启动 CLI 终端", action: #selector(openTerminalCLI), keyEquivalent: "t")
        openTerminalItem.target = self
        menu.addItem(openTerminalItem)

        menu.addItem(NSMenuItem.separator())

        // 5. 🤖 切换主模型
        constructModelSwitcherMenu(into: menu)

        let openWizardItem = NSMenuItem(title: "🌐 配置/同步 9Router 网关...", action: #selector(openSetupWizardAction), keyEquivalent: "g")
        openWizardItem.target = self
        menu.addItem(openWizardItem)

        menu.addItem(NSMenuItem.separator())

        // 6. 🧩 插件商店
        constructPluginStoreMenu(into: menu)

        menu.addItem(NSMenuItem.separator())

        // 7. 角色切换与运维
        let themeMenu = NSMenu()
        let curTheme = runnerView?.theme ?? .cat
        for t in RunnerTheme.allCases {
            let tItem = NSMenuItem(title: (t == curTheme ? "✓ " : "   ") + t.displayName, action: #selector(switchTheme(_:)), keyEquivalent: "")
            tItem.representedObject = t
            tItem.target = self
            themeMenu.addItem(tItem)
        }
        let runnerSubmenuItem = NSMenuItem(title: "🎨 切换图标角色", action: nil, keyEquivalent: "")
        runnerSubmenuItem.submenu = themeMenu
        menu.addItem(runnerSubmenuItem)

        if isRunning {
            let restartItem = NSMenuItem(title: "重启后台服务", action: #selector(restartService), keyEquivalent: "r")
            restartItem.target = self
            menu.addItem(restartItem)

            let stopItem = NSMenuItem(title: "停止服务", action: #selector(stopService), keyEquivalent: "s")
            stopItem.target = self
            menu.addItem(stopItem)
        } else {
            let startItem = NSMenuItem(title: "启动后台服务", action: #selector(startService), keyEquivalent: "s")
            startItem.target = self
            menu.addItem(startItem)
        }

        let autoStartStatus = isAutoStartEnabled()
        let autoStartItem = NSMenuItem(
            title: autoStartStatus ? "✓ 开机自动启动" : "开机自动启动",
            action: #selector(toggleAutoStart),
            keyEquivalent: ""
        )
        autoStartItem.target = self
        menu.addItem(autoStartItem)

        // ⚡ 官方更新
        let updateItem: NSMenuItem
        if isUpdatingDSH {
            updateItem = NSMenuItem(title: "⏳ 正在更新 DSH...", action: nil, keyEquivalent: "")
            updateItem.isEnabled = false
        } else {
            updateItem = NSMenuItem(title: "⚡ 官方更新 (v\(dshVersion))", action: #selector(updateDshAction), keyEquivalent: "u")
            updateItem.target = self
        }
        menu.addItem(updateItem)

        let editConfigItem = NSMenuItem(title: "🔑 API 凭据 (~/.dsh)", action: #selector(editConfigFile), keyEquivalent: ",")
        editConfigItem.target = self
        menu.addItem(editConfigItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "退出 DeepPet", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.statusItem.menu = menu
    }

    func formatUptime(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - 极低开销监控定时器 (0.8s 高敏联动)
    func startLightweightMonitor() {
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            self?.checkHealthAndRefresh()
        }
    }

    func checkHealthAndRefresh() {
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }

            let nc = Process()
            nc.executableURL = URL(fileURLWithPath: "/usr/bin/nc")
            nc.arguments = ["-z", "127.0.0.1", "\(self.currentPort)"]
            try? nc.run()
            nc.waitUntilExit()
            let portOpen = (nc.terminationStatus == 0)

            var detectedPid: Int32 = 0
            if portOpen {
                let lsof = Process()
                let pipe = Pipe()
                lsof.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
                lsof.arguments = ["-ti", "tcp:\(self.currentPort)"]
                lsof.standardOutput = pipe
                try? lsof.run()
                lsof.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
                   let firstPidStr = output.components(separatedBy: .newlines).first,
                   let p = Int32(firstPidStr) {
                    detectedPid = p
                }
            }

            var currentMetrics = self.metricsCollector.collect(isServerRunning: portOpen)

            // 异步探活网关 (9router / custom)
            GatewayHealthMonitor.shared.probeGatewayLatency { pingResult in
                currentMetrics.gatewayPing = pingResult

                DispatchQueue.main.async {
                    self.isRunning = portOpen
                    self.pid = detectedPid
                    self.metrics = currentMetrics

                    if portOpen {
                        self.uptimeSeconds += 2
                    } else {
                        self.uptimeSeconds = 0
                    }

                    self.runnerView?.state = currentMetrics.state
                    self.statusItem.button?.toolTip = currentMetrics.tooltipGlance
                    self.constructMenu()
                }
            }
        }
    }

    // MARK: - 构建多提供方模型切换子菜单 (解耦通用：DeepSeek 官方直连 / 9router / Ollama / 自定义等)
    func constructModelSwitcherMenu(into parentMenu: NSMenu) {
        guard !metrics.availableModels.isEmpty else { return }

        let modelMenu = NSMenu()
        let currentActiveModel = metrics.latestModel

        // 1. 获取全部不重复的 Provider 列表
        var providerGroups: [String: [DSHModelItem]] = [:]
        for m in metrics.availableModels {
            let key = m.providerName
            if providerGroups[key] == nil {
                providerGroups[key] = []
            }
            providerGroups[key]?.append(m)
        }

        // 优先将 DeepSeek 官方置顶，其余按字母排序
        let sortedProviderNames = providerGroups.keys.sorted { p1, p2 in
            if p1.contains("DeepSeek") { return true }
            if p2.contains("DeepSeek") { return false }
            return p1 < p2
        }

        for pName in sortedProviderNames {
            guard let models = providerGroups[pName], !models.isEmpty else { continue }

            let header = NSMenuItem(title: "—— \(pName) (\(models.count)) ——", action: nil, keyEquivalent: "")
            header.isEnabled = false
            modelMenu.addItem(header)

            for m in models {
                let isCurrent = (m.id == currentActiveModel)
                let mark = isCurrent ? "✓ " : "   "
                var title = "\(mark)\(m.id)"
                if let ctx = m.contextWindow {
                    let k = ctx / 1000
                    title += " (\(k)k ctx)"
                }
                let item = NSMenuItem(title: title, action: #selector(switchModelAction(_:)), keyEquivalent: "")
                item.representedObject = m
                item.target = self
                modelMenu.addItem(item)
            }
        }

        let rootItem = NSMenuItem(title: "🤖 切换模型 (\(metrics.availableModels.count))", action: nil, keyEquivalent: "")
        rootItem.submenu = modelMenu
        parentMenu.addItem(rootItem)
    }

    // 一键切换默认模型（通用解耦：同时写入该模型对应的 providerId 与 modelId）
    @objc func switchModelAction(_ sender: NSMenuItem) {
        guard let chosenModel = sender.representedObject as? DSHModelItem else { return }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let settingsFile = home.appendingPathComponent(".dsh/settings.yaml")

        var content = (try? String(contentsOf: settingsFile, encoding: .utf8)) ?? ""
        var lines = content.components(separatedBy: .newlines)
        var inAgentModel = false
        var replacedModel = false
        var replacedProvider = false

        for (i, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "agent-default-model:" || trimmed.hasPrefix("agent-default-model:") {
                inAgentModel = true
                continue
            }
            if inAgentModel {
                if trimmed.hasPrefix("model:") {
                    lines[i] = "  model: \(chosenModel.id)"
                    replacedModel = true
                } else if trimmed.hasPrefix("provider:") {
                    lines[i] = "  provider: \(chosenModel.providerId)"
                    replacedProvider = true
                }
                if !trimmed.isEmpty && !trimmed.hasPrefix("#") && !trimmed.hasPrefix("-")
                    && !trimmed.hasPrefix("provider:") && !trimmed.hasPrefix("model:")
                    && !trimmed.hasPrefix("reasoningEffort:") && trimmed.first != " " && trimmed.first != "\t" {
                    inAgentModel = false
                }
            }
        }

        if !replacedModel || !replacedProvider {
            let block = "agent-default-model:\n  provider: \(chosenModel.providerId)\n  model: \(chosenModel.id)\n"
            content = block + content
        } else {
            content = lines.joined(separator: "\n")
        }

        try? content.write(to: settingsFile, atomically: true, encoding: .utf8)

        sendSystemNotification(title: "🤖 模型已切换", body: "[\(chosenModel.id)] (\(chosenModel.providerName)) 已生效")
        checkHealthAndRefresh()
    }

    // MARK: - 构建插件商店子菜单
    func constructPluginStoreMenu(into parentMenu: NSMenu) {
        let storeManager = DSHPluginStoreManager.shared
        storeManager.refreshInstalledStatus()

        let storeMenu = NSMenu()

        if storeManager.isInstalling, let name = storeManager.currentInstallingPlugin {
            let installingItem = NSMenuItem(title: "⏳ 安装中: \(name)...", action: nil, keyEquivalent: "")
            installingItem.isEnabled = false
            storeMenu.addItem(installingItem)
            storeMenu.addItem(NSMenuItem.separator())
        }

        let categories = ["🛠 界面", "🎨 皮肤", "🧠 技能", "🔔 工具"]
        for cat in categories {
            let catHeader = NSMenuItem(title: "—— \(cat) ——", action: nil, keyEquivalent: "")
            catHeader.isEnabled = false
            storeMenu.addItem(catHeader)

            let catPlugins = storeManager.plugins.filter { $0.category == cat }
            for p in catPlugins {
                let pMenu = NSMenu()

                let descItem = NSMenuItem(title: "\(p.desc)", action: nil, keyEquivalent: "")
                descItem.isEnabled = false
                pMenu.addItem(descItem)

                let urlItem = NSMenuItem(title: "🌐 开源主页", action: #selector(openPluginRepo(_:)), keyEquivalent: "")
                urlItem.representedObject = p.repoUrl
                urlItem.target = self
                pMenu.addItem(urlItem)

                pMenu.addItem(NSMenuItem.separator())

                if p.isInstalled {
                    if p.isDisabled {
                        let statusItem = NSMenuItem(title: "⏸ 已停用", action: nil, keyEquivalent: "")
                        statusItem.isEnabled = false
                        pMenu.addItem(statusItem)
                        pMenu.addItem(NSMenuItem.separator())

                        let enableItem = NSMenuItem(title: "▶️ 启用", action: #selector(enablePluginAction(_:)), keyEquivalent: "")
                        enableItem.representedObject = p
                        enableItem.target = self
                        pMenu.addItem(enableItem)
                    } else {
                        let statusItem = NSMenuItem(title: "✓ 运行中", action: nil, keyEquivalent: "")
                        statusItem.isEnabled = false
                        pMenu.addItem(statusItem)
                        pMenu.addItem(NSMenuItem.separator())

                        let disableItem = NSMenuItem(title: "⏸ 停用", action: #selector(disablePluginAction(_:)), keyEquivalent: "")
                        disableItem.representedObject = p
                        disableItem.target = self
                        pMenu.addItem(disableItem)
                    }

                    let uninstallItem = NSMenuItem(title: "🗑 卸载", action: #selector(uninstallPluginAction(_:)), keyEquivalent: "")
                    uninstallItem.representedObject = p
                    uninstallItem.target = self
                    pMenu.addItem(uninstallItem)
                } else {
                    let installItem = NSMenuItem(title: "⬇️ 安装", action: #selector(installPluginAction(_:)), keyEquivalent: "")
                    installItem.representedObject = p
                    installItem.target = self
                    pMenu.addItem(installItem)
                }

                let statusMark = p.isInstalled ? (p.isDisabled ? "⏸ " : "✓ ") : "+ "
                let mainItem = NSMenuItem(title: "\(statusMark)\(p.name)", action: nil, keyEquivalent: "")
                mainItem.submenu = pMenu
                storeMenu.addItem(mainItem)
            }
        }

        storeMenu.addItem(NSMenuItem.separator())
        let awesomeLink = NSMenuItem(title: "🌟 Awesome 索引...", action: #selector(openAwesomeRepo), keyEquivalent: "")
        awesomeLink.target = self
        storeMenu.addItem(awesomeLink)

        let storeRootItem = NSMenuItem(title: "🧩 插件商店", action: nil, keyEquivalent: "")
        storeRootItem.submenu = storeMenu
        parentMenu.addItem(storeRootItem)
    }

    // MARK: - 插件安装/卸载动作
    @objc func installPluginAction(_ sender: NSMenuItem) {
        guard let plugin = sender.representedObject as? DSHPluginItem else { return }

        // 发送通知提醒开始安装
        sendSystemNotification(title: "开始安装插件", body: "正在为 DSH 安装 [\(plugin.name)]，请稍候...")
        constructMenu()

        DSHPluginStoreManager.shared.installPlugin(plugin: plugin) { [weak self] success, output in
            guard let self = self else { return }
            if success {
                self.sendSystemNotification(title: "🎉 插件安装成功", body: "[\(plugin.name)] 已就绪，正在热重启服务生效...")
                self.restartService()
            } else {
                self.sendSystemNotification(title: "❌ 插件安装失败", body: "安装遇到错误: \(output.prefix(120))")
                self.constructMenu()
            }
        }
    }

    @objc func uninstallPluginAction(_ sender: NSMenuItem) {
        guard let plugin = sender.representedObject as? DSHPluginItem else { return }
        DSHPluginStoreManager.shared.uninstallPlugin(plugin: plugin) { [weak self] success in
            if success {
                self?.sendSystemNotification(title: "已卸载插件", body: "[\(plugin.name)] 已移除，重启服务生效。")
                self?.restartService()
            }
        }
    }

    // 停用插件（不卸载，仅注入 cordis.patch.yml disabled 行）
    @objc func disablePluginAction(_ sender: NSMenuItem) {
        guard let plugin = sender.representedObject as? DSHPluginItem else { return }
        DSHPluginStoreManager.shared.setPluginDisabled(plugin, disabled: true) { [weak self] success in
            guard let self = self else { return }
            if success {
                self.sendSystemNotification(title: "⏸ 插件已停用", body: "[\(plugin.name)] 已被停用（保留安装），正在重启生效...")
                self.restartService()
            }
            self.constructMenu()
        }
    }

    // MARK: - 🚀 新手安装引导动作
    @objc func installDshAction() {
        sendSystemNotification(title: "🚀 开始安装 DSH", body: "正在通过 npm 全局安装 @deepseek-ai/dsh，请稍候...")
        constructMenu()

        envDoctor.installDSH { [weak self] success, output in
            guard let self = self else { return }
            if success {
                self.sendSystemNotification(title: "🎉 DSH 安装成功", body: "已成功就绪，正在自动启动服务与配置读取...")
                self.fetchDSHVersion()
                self.startService()
                self.checkHealthAndRefresh()
            } else {
                self.sendSystemNotification(title: "❌ 安装遇到问题", body: "请检查 Node.js/npm 环境: \(output.prefix(100))")
                self.constructMenu()
            }
        }
    }

    @objc func copyInstallCommand() {
        let cmd = "npm install -g @deepseek-ai/dsh"
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(cmd, forType: .string)
        sendSystemNotification(title: "📋 命令已复制", body: "已将安装命令复制到剪贴板，打开终端粘贴即可运行！")
    }

    @objc func openNodeJsSite() {
        if let url = URL(string: "https://nodejs.org/") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openDshGuide() {
        if let url = URL(string: "https://github.com/deepseek-ai/deepseek-harness") {
            NSWorkspace.shared.open(url)
        }
    }

    // 恢复启用插件
    @objc func enablePluginAction(_ sender: NSMenuItem) {
        guard let plugin = sender.representedObject as? DSHPluginItem else { return }
        DSHPluginStoreManager.shared.setPluginDisabled(plugin, disabled: false) { [weak self] success in
            guard let self = self else { return }
            if success {
                self.sendSystemNotification(title: "▶️ 插件已恢复", body: "[\(plugin.name)] 已恢复启用，正在重启生效...")
                self.restartService()
            }
            self.constructMenu()
        }
    }

    // MARK: - ⚡ 一键从官方更新 DSH 本体
    @objc func updateDshAction() {
        guard !isUpdatingDSH else { return }

        isUpdatingDSH = true
        constructMenu()
        sendSystemNotification(title: "⚡ 开始更新 DSH", body: "正在连接 npm 官方仓库拉取最新 @deepseek-ai/dsh 版本，请稍候...")

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            // 1. 执行全局 npm install
            let task = Process()
            let pipe = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            task.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)npm install -g @deepseek-ai/dsh@latest"]
            task.standardOutput = pipe
            task.standardError = pipe

            try? task.run()
            task.waitUntilExit()

            let success = (task.terminationStatus == 0)
            let outData = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: outData, encoding: .utf8) ?? ""

            // 2. 检查更新后的最新版本
            let verTask = Process()
            let verPipe = Pipe()
            verTask.executableURL = URL(fileURLWithPath: "/bin/zsh")
            verTask.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)dsh --version"]
            verTask.standardOutput = verPipe
            try? verTask.run()
            verTask.waitUntilExit()

            let verData = verPipe.fileHandleForReading.readDataToEndOfFile()
            let latestVer = String(data: verData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? self.dshVersion

            DispatchQueue.main.async {
                self.isUpdatingDSH = false
                self.dshVersion = latestVer

                if success {
                    self.sendSystemNotification(title: "🎉 DSH 官方更新成功", body: "已成功更新至 v\(latestVer)，正在自动热重启后台服务生效...")
                    self.restartService()
                } else {
                    self.sendSystemNotification(title: "❌ DSH 更新失败", body: "更新日志: \(output.prefix(120))")
                }
                self.constructMenu()
            }
        }
    }

    @objc func openPluginRepo(_ sender: NSMenuItem) {
        if let urlStr = sender.representedObject as? String, let url = URL(string: urlStr) {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openAwesomeRepo() {
        if let url = URL(string: "https://github.com/Dominic789654/awesome-deepseek-harness") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openSetupWizardAction() {
        SetupWizardWindow.shared.presentWizard()
    }

    @objc func openGatewayDashboard() {
        if let gw = metrics.gatewayPing, let url = URL(string: gw.endpointUrl) {
            NSWorkspace.shared.open(url)
        } else if let gw = GatewayHealthMonitor.shared.resolveGatewayBaseURL() {
            NSWorkspace.shared.open(gw.url)
        }
    }

    func sendSystemNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    @objc func switchTheme(_ sender: NSMenuItem) {
        if let theme = sender.representedObject as? RunnerTheme {
            runnerView?.theme = theme
            UserDefaults.standard.set(theme.rawValue, forKey: "DSH_RunnerTheme")
            constructMenu()
        }
    }

    @objc func openWebGUI() {
        if let url = URL(string: "http://127.0.0.1:\(currentPort)") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openTerminalCLI() {
        let path = FileManager.default.currentDirectoryPath
        let script = """
        tell application "Terminal"
            activate
            do script "cd \\"\(path)\\" && echo '⚡ DeepSeek Harness (DSH) CLI' && dsh --profile web"
        end tell
        """
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)
        }
    }

    @objc func openSpecificWorkspace(_ sender: NSMenuItem) {
        if let path = sender.representedObject as? String, FileManager.default.fileExists(atPath: path) {
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
        }
    }

    @objc func editConfigFile() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let credFile = home.appendingPathComponent(".dsh/.credentials.yaml")
        NSWorkspace.shared.open(credFile)
    }

    @objc func startService() {
        if isRunning { return }
        process = Process()
        process?.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process?.arguments = ["-l", "-c", "\(DSHEnvironmentDoctor.envPrefix)dsh web"]
        try? process?.run()
        checkHealthAndRefresh()
    }

    @objc func stopService() {
        if pid > 0 { kill(pid, SIGTERM) }
        process?.terminate()
        process = nil
        checkHealthAndRefresh()
    }

    @objc func restartService() {
        stopService()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.startService()
        }
    }

    func isAutoStartEnabled() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    @objc func toggleAutoStart() {
        if #available(macOS 13.0, *) {
            do {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                } else {
                    try SMAppService.mainApp.register()
                }
                constructMenu()
            } catch {
                NSLog("切换自启失败: \(error)")
            }
        }
    }

    @objc func quitApp() { NSApp.terminate(nil) }

    func applicationWillTerminate(_ notification: Notification) {
        monitorTimer?.invalidate()
    }
}
