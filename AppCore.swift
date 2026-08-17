import Cocoa
import QuartzCore
import ServiceManagement
import UserNotifications

// MARK: - Agent 状态与负载指标
enum AgentActivityState {
    case offline             // 服务未启动 / 离线
    case idle                // 闲置待命
    case thinking            // 正在思考 / 执行工具 / 编码中
    case waitingApproval     // 等待人类决策 / 权限确认
}

struct DSHModelItem {
    let id: String
    let providerId: String
    let providerName: String
    let contextWindow: Int?
    let group: String // 智能归类：如 Gemini / Claude / GPT 等
}

struct DSHMetrics {
    var configuredProviders: [String] = []
    var totalWorkspaces: Int = 0
    var totalSessions: Int = 0
    var recentWorkspaces: [(title: String, path: String, sessionCount: Int)] = []
    var latestModel: String = "未配置"
    var modelProvider: String = ""
    var modelReasoning: String = ""
    var availableModels: [DSHModelItem] = [] // 包含官方、9router 及所有自定义 provider 模型
    
    // 实时负载指标
    var state: AgentActivityState = .offline
    var activeWorkspaceTitle: String = ""
    var activeSessionId: String = ""
    var activeStepsCount: Int = 0
    var lastActiveTimeAgo: String = "刚刚"
    var contextEstTokens: String = "12.4k"
    var contextGaugeString: String = "4.5k (0.8%)"
    var tooltipGlance: String = "DeepPet"
    var gatewayPing: GatewayPingResult? = nil
}

// MARK: - 极轻量指标采集器 (扫描 ~/.dsh 状态)
class MetricsCollector {
    static let shared = MetricsCollector()

    func groupForModelId(_ id: String) -> String {
        let low = id.lowercased()
        if low.contains("gemini") || low.hasPrefix("ag/gemini") || low.contains("google") {
            return "Google Gemini 系列"
        } else if low.contains("claude") || low.hasPrefix("ag/claude") || low.contains("anthropic") {
            return "Anthropic Claude 系列"
        } else if low.contains("gpt") || low.contains("o3") || low.contains("openai") || low.hasPrefix("cx/") {
            return "OpenAI / GPT 系列"
        } else if low.contains("grok") || low.hasPrefix("gcli/") {
            return "xAI Grok 系列"
        } else if low.contains("minimax") {
            return "MiniMax 系列"
        } else if low.contains("deepseek") {
            return "DeepSeek 系列"
        }
        return "其他模型"
    }

    func collect(isServerRunning: Bool) -> DSHMetrics {
        var metrics = DSHMetrics()
        guard isServerRunning else {
            metrics.state = .offline
            return metrics
        }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let dshDir = home.appendingPathComponent(".dsh")

        // 0. 读取 ~/.dsh/settings.yaml 中自定义默认模型与全部 Provider 模型
        let settingsFile = dshDir.appendingPathComponent("settings.yaml")
        if let settingsContent = try? String(contentsOf: settingsFile, encoding: .utf8) {
            var inAgentModel = false
            var inProviders = false
            var currentProviderId = ""
            var currentProviderName = ""
            var inModelsList = false
            var currentModelId = ""
            var currentContext: Int? = nil

            let lines = settingsContent.components(separatedBy: .newlines)
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)

                // 1) 解析当前激活的默认模型
                if trimmed == "agent-default-model:" || trimmed.hasPrefix("agent-default-model:") {
                    inAgentModel = true
                    inProviders = false
                    inModelsList = false
                    continue
                }
                if inAgentModel {
                    if trimmed.hasPrefix("provider:") {
                        metrics.modelProvider = trimmed.replacingOccurrences(of: "provider:", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    } else if trimmed.hasPrefix("model:") {
                        metrics.latestModel = trimmed.replacingOccurrences(of: "model:", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    } else if trimmed.hasPrefix("reasoningEffort:") {
                        metrics.modelReasoning = trimmed.replacingOccurrences(of: "reasoningEffort:", with: "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    }
                    if !trimmed.isEmpty && !trimmed.hasPrefix("#") && !trimmed.hasPrefix("-")
                        && !trimmed.hasPrefix("provider:") && !trimmed.hasPrefix("model:")
                        && !trimmed.hasPrefix("reasoningEffort:") && trimmed.first != " " && trimmed.first != "\t" {
                        inAgentModel = false
                    }
                }

                // 2) 动态扫描 llm-pi-ai.providers 下的所有 provider 及其 models (通用解耦，不绑定 9router)
                if trimmed == "providers:" || trimmed.hasPrefix("providers:") {
                    inProviders = true
                    inAgentModel = false
                    continue
                }

                if inProviders {
                    // 判断是否进入某个具体的 provider 分支 (例如 "ninerouter:", "ollama:", "custom:")
                    if !trimmed.hasPrefix("-") && trimmed.hasSuffix(":") && !trimmed.hasPrefix("models:") && !trimmed.hasPrefix("displayName:") && !trimmed.hasPrefix("baseURL:") && !trimmed.hasPrefix("apiKeyEnv:") && !trimmed.hasPrefix("api:") {
                        currentProviderId = trimmed.replacingOccurrences(of: ":", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        currentProviderName = currentProviderId
                        inModelsList = false
                    } else if trimmed.hasPrefix("displayName:") {
                        currentProviderName = trimmed.replacingOccurrences(of: "displayName:", with: "").trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    }

                    if trimmed == "models:" || trimmed.hasPrefix("models:") {
                        inModelsList = true
                        continue
                    }

                    if inModelsList {
                        if trimmed.hasPrefix("- id:") {
                            if !currentModelId.isEmpty {
                                metrics.availableModels.append(DSHModelItem(
                                    id: currentModelId,
                                    providerId: currentProviderId.isEmpty ? "custom" : currentProviderId,
                                    providerName: currentProviderName.isEmpty ? "自定义提供方" : currentProviderName,
                                    contextWindow: currentContext,
                                    group: groupForModelId(currentModelId)
                                ))
                            }
                            currentModelId = trimmed.replacingOccurrences(of: "- id:", with: "")
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                                .trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                            currentContext = nil
                        } else if trimmed.hasPrefix("contextWindow:") {
                            let numStr = trimmed.replacingOccurrences(of: "contextWindow:", with: "")
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                            currentContext = Int(numStr)
                        }

                        // 遇到下一个顶层段落
                        if !trimmed.isEmpty && !trimmed.hasPrefix("#") && !trimmed.hasPrefix("-")
                            && !trimmed.hasPrefix("id:") && !trimmed.hasPrefix("contextWindow:")
                            && !trimmed.hasPrefix("displayName:") && !trimmed.hasPrefix("baseURL:")
                            && !trimmed.hasPrefix("apiKeyEnv:") && !trimmed.hasPrefix("api:")
                            && trimmed.first != " " && trimmed.first != "\t" {
                            inModelsList = false
                            if !currentModelId.isEmpty {
                                metrics.availableModels.append(DSHModelItem(
                                    id: currentModelId,
                                    providerId: currentProviderId.isEmpty ? "custom" : currentProviderId,
                                    providerName: currentProviderName.isEmpty ? "自定义提供方" : currentProviderName,
                                    contextWindow: currentContext,
                                    group: groupForModelId(currentModelId)
                                ))
                                currentModelId = ""
                            }
                        }
                    }
                }
            }

            if !currentModelId.isEmpty {
                metrics.availableModels.append(DSHModelItem(
                    id: currentModelId,
                    providerId: currentProviderId.isEmpty ? "custom" : currentProviderId,
                    providerName: currentProviderName.isEmpty ? "自定义提供方" : currentProviderName,
                    contextWindow: currentContext,
                    group: groupForModelId(currentModelId)
                ))
            }
            if metrics.latestModel.isEmpty { metrics.latestModel = "未配置" }
        }

        // 3. 自动注入 DSH 官方提供方 (deepseek-official) 模型
        let hasDeepSeekOfficial = metrics.availableModels.contains { $0.providerId == "deepseek-official" }
        if !hasDeepSeekOfficial {
            metrics.availableModels.insert(DSHModelItem(
                id: "deepseek-v4-flash",
                providerId: "deepseek-official",
                providerName: "DeepSeek (官方直连)",
                contextWindow: 1000000,
                group: "DeepSeek 官方"
            ), at: 0)
            metrics.availableModels.insert(DSHModelItem(
                id: "deepseek-v4-pro",
                providerId: "deepseek-official",
                providerName: "DeepSeek (官方直连)",
                contextWindow: 1000000,
                group: "DeepSeek 官方"
            ), at: 1)
        }

        // 1. 凭据配置
        let credFile = dshDir.appendingPathComponent(".credentials.yaml")
        if let content = try? String(contentsOf: credFile, encoding: .utf8) {
            let lines = content.components(separatedBy: .newlines)
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("DEEPSEEK_API_KEY") {
                    metrics.configuredProviders.append("DeepSeek (官方 API)")
                } else if trimmed.hasPrefix("NINEROUTER_API_KEY") {
                    metrics.configuredProviders.append("NineRouter (Gemini / Claude)")
                }
            }
        }

        // 2. 扫描工作区与会话
        let wsFile = dshDir.appendingPathComponent("storages/workspace.json")

        if let data = try? Data(contentsOf: wsFile),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let tables = json["tables"] as? [String: Any],
           let workspaces = tables["workspaces"] as? [String: [String: Any]] {

            metrics.totalWorkspaces = workspaces.count
            var totalSess = 0

            for (_, wsData) in workspaces {
                let title = wsData["title"] as? String ?? "未命名"
                let path = wsData["path"] as? String ?? ""
                let sessionIds = wsData["sessionIds"] as? [String] ?? []
                totalSess += sessionIds.count
                metrics.recentWorkspaces.append((title: title, path: path, sessionCount: sessionIds.count))
            }
            metrics.totalSessions = totalSess
        }

        // 3. 毫秒级精准追踪：扫描 ~/.dsh/sessions/ 下所有 session.jsonl.zstd 的真实修改时间 (mtime)
        let sessionsDir = dshDir.appendingPathComponent("sessions")
        let fm = FileManager.default
        var latestSessionActivityTime: Date = .distantPast
        var latestMatchedWsTitle = ""

        // 构建 session -> workspaceTitle 的映射字典
        var sessionToWsTitle: [String: String] = [:]
        if let data = try? Data(contentsOf: wsFile),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let tables = json["tables"] as? [String: Any],
           let workspaces = tables["workspaces"] as? [String: [String: Any]] {
            for (_, wsData) in workspaces {
                let title = wsData["title"] as? String ?? "未命名"
                let sessionIds = wsData["sessionIds"] as? [String] ?? []
                for sId in sessionIds {
                    sessionToWsTitle[sId] = title
                }
            }
        }

        if let wsFolders = try? fm.contentsOfDirectory(atPath: sessionsDir.path) {
            for wsFolder in wsFolders where !wsFolder.hasPrefix(".") {
                let wsFolderPath = sessionsDir.appendingPathComponent(wsFolder)
                if let sessFolders = try? fm.contentsOfDirectory(atPath: wsFolderPath.path) {
                    for sessFolder in sessFolders where !sessFolder.hasPrefix(".") {
                        let sessFile = wsFolderPath.appendingPathComponent("\(sessFolder)/session.jsonl.zstd")
                        if let attrs = try? fm.attributesOfItem(atPath: sessFile.path),
                           let mtime = attrs[.modificationDate] as? Date {
                            if mtime > latestSessionActivityTime {
                                latestSessionActivityTime = mtime

                                // 1) 优先通过 session ID 映射精准匹配工作区
                                if let matched = sessionToWsTitle[sessFolder] {
                                    latestMatchedWsTitle = matched
                                } else {
                                    // 2) 降级根据路径/文件夹名逆向解码匹配
                                    var foundTitle = ""
                                    for ws in metrics.recentWorkspaces {
                                        let cleanPathName = ws.path.replacingOccurrences(of: "/", with: "-")
                                        if wsFolder.contains(cleanPathName) || sessFile.path.contains(ws.title) {
                                            foundTitle = ws.title
                                            break
                                        }
                                    }
                                    latestMatchedWsTitle = foundTitle.isEmpty ? wsFolder : foundTitle
                                }
                            }
                        }
                    }
                }
            }
        }

        metrics.activeWorkspaceTitle = latestMatchedWsTitle

        // 4. 判断 Agent 活跃状态 (当 session 文件 6 秒内有追加写入即判定为思考/工具执行中)
        let timeDiff = Date().timeIntervalSince(latestSessionActivityTime)
        let pingInfo = metrics.gatewayPing.map { p in
            p.isOnline ? " (\(p.gatewayName) \(p.latencyMs ?? 0)ms)" : " (\(p.gatewayName) 离线)"
        } ?? ""

        let wsStr = metrics.activeWorkspaceTitle.isEmpty ? "" : " [\(metrics.activeWorkspaceTitle)]"

        if timeDiff < 6.0 && latestSessionActivityTime != .distantPast {
            metrics.state = .thinking
            metrics.lastActiveTimeAgo = "思考/执行中"
            metrics.tooltipGlance = "⚡ 正在思考/执行工具\(wsStr)\n• 模型: \(metrics.latestModel)\(pingInfo)"
        } else if timeDiff < 180.0 && latestSessionActivityTime != .distantPast {
            metrics.state = .idle
            metrics.lastActiveTimeAgo = "\(Int(timeDiff))s 前活跃"
            metrics.tooltipGlance = "● DeepPet 待命中\(wsStr)\n• 模型: \(metrics.latestModel)\(pingInfo)\n• 端口: 3080 就绪"
        } else {
            metrics.state = .idle
            metrics.lastActiveTimeAgo = "闲置待命"
            metrics.tooltipGlance = "● DeepPet 待命就绪\(wsStr)\n• 模型: \(metrics.latestModel)\(pingInfo)"
        }

        return metrics
    }
}

// MARK: - 支持切换的主题形态
enum RunnerTheme: String, CaseIterable {
    case parrot = "parrot"
    case whale  = "whale"
    case cat    = "cat"

    var displayName: String {
        switch self {
        case .parrot: return "🦜 极简鹦鹉 (Parrot)"
        case .whale:  return "🐳 极简小鲸 (Whale)"
        case .cat:    return "🐱 纯白大胖猫 (Pure White Cat)"
        }
    }
}

// MARK: - 综合高性能动画容器 (Cat 为 RunCat 官方原版像素连贯奔跑，Parrot & Whale 为 120Hz GPU 矢量)
class HardwareAcceleratedRunnerView: NSView {
    var theme: RunnerTheme = .parrot {
        didSet { setupLayers() }
    }
    var state: AgentActivityState = .offline {
        didSet { updateSpeedAndState() }
    }

    private let rootAnimLayer = CALayer()
    private var subLayers: [CALayer] = []

    // 官方 RunCat 帧缓存
    private var catFrames: [CGImage] = []
    private var catOfflineImage: CGImage?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        self.wantsLayer = true
        self.layer = CALayer()
        self.layer?.addSublayer(rootAnimLayer)
        rootAnimLayer.frame = CGRect(x: 1, y: 1, width: 30, height: 20)
        loadCatAssets()
        setupLayers()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    private func loadCatAssets() {
        catFrames.removeAll()
        for i in 0..<5 {
            if let path = Bundle.main.path(forResource: "cat_frame_\(i)", ofType: "png"),
               let img = NSImage(contentsOfFile: path),
               let cgImg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                catFrames.append(cgImg)
            }
        }
        if let offlinePath = Bundle.main.path(forResource: "cat_offline", ofType: "png"),
           let img = NSImage(contentsOfFile: offlinePath),
           let cgImg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            catOfflineImage = cgImg
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        if theme != .cat {
            updateColors()
        }
    }

    private func getThemeColor() -> CGColor {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark ? NSColor.white.cgColor : NSColor.black.cgColor
    }

    private func getInvertedColor() -> CGColor {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark ? NSColor.black.cgColor : NSColor.white.cgColor
    }

    private func updateColors() {
        let color = getThemeColor()
        for layer in subLayers {
            if let shape = layer as? CAShapeLayer {
                if shape.name == "eye" {
                    shape.fillColor = getInvertedColor()
                } else if shape.fillColor != nil && shape.fillColor != CGColor(gray: 0, alpha: 0) {
                    shape.fillColor = color
                }
                if shape.strokeColor != nil && shape.strokeColor != CGColor(gray: 0, alpha: 0) {
                    shape.strokeColor = color
                }
            }
        }
    }

    private func setupLayers() {
        rootAnimLayer.sublayers?.forEach { $0.removeFromSuperlayer() }
        subLayers.removeAll()

        switch theme {
        case .parrot: setupHorizontalParrotLayers()
        case .whale:  setupHorizontalWhaleLayers()
        case .cat:    setupOfficialRunCatLayer()
        }

        updateColors()
        updateSpeedAndState()
    }

    // MARK: - 1. 鹦鹉 (水平滑翔微动)
    private func setupHorizontalParrotLayers() {
        let color = getThemeColor()

        let parrotContainer = CALayer()
        parrotContainer.frame = rootAnimLayer.bounds

        let tailLayer = CAShapeLayer()
        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 10, y: 10))
        tailPath.addLine(to: CGPoint(x: 2, y: 7))
        tailLayer.path = tailPath
        tailLayer.strokeColor = color
        tailLayer.lineWidth = 1.6
        tailLayer.lineCap = .round

        let bodyLayer = CAShapeLayer()
        let bodyPath = CGMutablePath()
        bodyPath.addRoundedRect(in: CGRect(x: 8, y: 6, width: 13, height: 10), cornerWidth: 5.0, cornerHeight: 5.0)
        bodyLayer.path = bodyPath
        bodyLayer.fillColor = color

        let beakLayer = CAShapeLayer()
        let beakPath = CGMutablePath()
        beakPath.move(to: CGPoint(x: 21, y: 14))
        beakPath.addCurve(to: CGPoint(x: 27, y: 10), control1: CGPoint(x: 24, y: 14), control2: CGPoint(x: 27, y: 12))
        beakPath.addLine(to: CGPoint(x: 21, y: 8))
        beakPath.closeSubpath()
        beakLayer.path = beakPath
        beakLayer.fillColor = color

        let eyeLayer = CAShapeLayer()
        eyeLayer.name = "eye"
        eyeLayer.path = CGPath(ellipseIn: CGRect(x: 17.5, y: 12, width: 1.6, height: 1.6), transform: nil)
        eyeLayer.fillColor = getInvertedColor()

        let wingLayer = CAShapeLayer()
        let wPath1 = CGMutablePath()
        wPath1.move(to: CGPoint(x: 14, y: 12))
        wPath1.addQuadCurve(to: CGPoint(x: 4, y: 16), control: CGPoint(x: 9, y: 16))
        wPath1.addLine(to: CGPoint(x: 11, y: 7))
        wPath1.closeSubpath()

        let wPath2 = CGMutablePath()
        wPath2.move(to: CGPoint(x: 14, y: 12))
        wPath2.addQuadCurve(to: CGPoint(x: 6, y: 8), control: CGPoint(x: 10, y: 9))
        wPath2.addLine(to: CGPoint(x: 11, y: 7))
        wPath2.closeSubpath()

        wingLayer.path = wPath1
        wingLayer.fillColor = color

        let wingAnim = CAKeyframeAnimation(keyPath: "path")
        wingAnim.values = [wPath1, wPath2, wPath1]
        wingAnim.keyTimes = [0.0, 0.5, 1.0]
        wingAnim.duration = 0.35
        wingAnim.repeatCount = .infinity
        wingAnim.calculationMode = .paced
        wingLayer.add(wingAnim, forKey: "parrotHorizontalWing")

        let forwardDashAnim = CABasicAnimation(keyPath: "transform.translation.x")
        forwardDashAnim.fromValue = -1.8
        forwardDashAnim.toValue = 1.8
        forwardDashAnim.autoreverses = true
        forwardDashAnim.duration = 0.35
        forwardDashAnim.repeatCount = .infinity
        forwardDashAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        parrotContainer.add(forwardDashAnim, forKey: "parrotForwardDash")

        parrotContainer.addSublayer(tailLayer)
        parrotContainer.addSublayer(bodyLayer)
        parrotContainer.addSublayer(beakLayer)
        parrotContainer.addSublayer(eyeLayer)
        parrotContainer.addSublayer(wingLayer)
        rootAnimLayer.addSublayer(parrotContainer)

        subLayers = [tailLayer, bodyLayer, beakLayer, eyeLayer, wingLayer]
    }

    // MARK: - 2. 小鲸 (水平畅游)
    private func setupHorizontalWhaleLayers() {
        let color = getThemeColor()

        let whaleContainer = CALayer()
        whaleContainer.frame = rootAnimLayer.bounds

        let bodyLayer = CAShapeLayer()
        let b1 = CGMutablePath()
        b1.move(to: CGPoint(x: 6, y: 10))
        b1.addCurve(to: CGPoint(x: 23, y: 14), control1: CGPoint(x: 9, y: 15), control2: CGPoint(x: 17, y: 16))
        b1.addCurve(to: CGPoint(x: 25, y: 10), control1: CGPoint(x: 25, y: 13), control2: CGPoint(x: 25, y: 11))
        b1.addCurve(to: CGPoint(x: 6, y: 10), control1: CGPoint(x: 18, y: 6), control2: CGPoint(x: 11, y: 6))
        b1.closeSubpath()

        let b2 = CGMutablePath()
        b2.move(to: CGPoint(x: 4, y: 10))
        b2.addCurve(to: CGPoint(x: 21, y: 15), control1: CGPoint(x: 8, y: 16), control2: CGPoint(x: 16, y: 17))
        b2.addCurve(to: CGPoint(x: 23, y: 10), control1: CGPoint(x: 23, y: 13), control2: CGPoint(x: 23, y: 11))
        b2.addCurve(to: CGPoint(x: 4, y: 10), control1: CGPoint(x: 16, y: 6), control2: CGPoint(x: 9, y: 6))
        b2.closeSubpath()

        bodyLayer.path = b1
        bodyLayer.fillColor = color

        let bodyAnim = CABasicAnimation(keyPath: "path")
        bodyAnim.fromValue = b1
        bodyAnim.toValue = b2
        bodyAnim.autoreverses = true
        bodyAnim.duration = 0.4
        bodyAnim.repeatCount = .infinity
        bodyAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        bodyLayer.add(bodyAnim, forKey: "whaleSwimBody")

        let finLayer = CAShapeLayer()
        let finPath = CGMutablePath()
        finPath.move(to: CGPoint(x: 6, y: 10))
        finPath.addLine(to: CGPoint(x: 1, y: 14))
        finPath.addLine(to: CGPoint(x: 3, y: 10))
        finPath.addLine(to: CGPoint(x: 1, y: 6))
        finPath.closeSubpath()
        finLayer.path = finPath
        finLayer.fillColor = color

        let finAnim = CABasicAnimation(keyPath: "transform.rotation.z")
        finAnim.fromValue = -0.35
        finAnim.toValue = 0.35
        finAnim.autoreverses = true
        finAnim.duration = 0.4
        finAnim.repeatCount = .infinity
        finAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        finLayer.add(finAnim, forKey: "whaleTailSwim")

        let eyeLayer = CAShapeLayer()
        eyeLayer.name = "eye"
        eyeLayer.path = CGPath(ellipseIn: CGRect(x: 20.5, y: 11, width: 1.6, height: 1.6), transform: nil)
        eyeLayer.fillColor = getInvertedColor()

        let bubbleLayer = CAShapeLayer()
        bubbleLayer.path = CGPath(ellipseIn: CGRect(x: 14, y: 15, width: 2, height: 2), transform: nil)
        bubbleLayer.fillColor = color

        let bubbleGroup = CAAnimationGroup()
        let moveBack = CABasicAnimation(keyPath: "transform.translation.x")
        moveBack.fromValue = 0
        moveBack.toValue = -6.0

        let fadeOut = CABasicAnimation(keyPath: "opacity")
        fadeOut.fromValue = 1.0
        fadeOut.toValue = 0.0

        bubbleGroup.animations = [moveBack, fadeOut]
        bubbleGroup.duration = 0.6
        bubbleGroup.repeatCount = .infinity
        bubbleLayer.add(bubbleGroup, forKey: "bubbleBack")

        let swimMove = CABasicAnimation(keyPath: "transform.translation.x")
        swimMove.fromValue = -2.0
        swimMove.toValue = 2.0
        swimMove.autoreverses = true
        swimMove.duration = 0.4
        swimMove.repeatCount = .infinity
        swimMove.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        whaleContainer.add(swimMove, forKey: "whaleSwimX")

        whaleContainer.addSublayer(bodyLayer)
        whaleContainer.addSublayer(finLayer)
        whaleContainer.addSublayer(eyeLayer)
        whaleContainer.addSublayer(bubbleLayer)
        rootAnimLayer.addSublayer(whaleContainer)

        subLayers = [bodyLayer, finLayer, eyeLayer, bubbleLayer]
    }

    // MARK: - 3. 经典大胖橘猫 (暖橘毛色 + 深橘虎斑 + 白手套白肚皮)
    private func setupOfficialRunCatLayer() {
        guard !catFrames.isEmpty else { return }

        let catLayer = CALayer()
        catLayer.frame = CGRect(x: 1, y: -2, width: 26, height: 26)
        catLayer.contentsGravity = .resizeAspect

        if state == .offline, let off = catOfflineImage {
            catLayer.contents = off
        } else {
            let anim = CAKeyframeAnimation(keyPath: "contents")
            anim.values = catFrames
            anim.duration = 0.45
            anim.repeatCount = .infinity
            anim.calculationMode = .discrete
            catLayer.add(anim, forKey: "officialRunCatAnim")
        }

        rootAnimLayer.addSublayer(catLayer)
        subLayers = [catLayer]
    }

    private func updateSpeedAndState() {
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.3)

        switch state {
        case .offline:
            rootAnimLayer.speed = 0.0
            rootAnimLayer.opacity = 0.4
        case .idle:
            // 闲置状态：舒缓小跑
            rootAnimLayer.speed = 0.8
            rootAnimLayer.opacity = 1.0
        case .thinking:
            // 思考执行中：极速飞奔 (3.5x 狂飙)
            rootAnimLayer.speed = 3.5
            rootAnimLayer.opacity = 1.0
        case .waitingApproval:
            rootAnimLayer.speed = 1.4
            rootAnimLayer.opacity = 1.0
        }

        CATransaction.commit()
    }
}

// MARK: - 专属极简毛玻璃悬浮气泡面板 (Glance Bubble Panel)
class GlanceBubbleWindow: NSPanel {
    let titleLabel = NSTextField(labelWithString: "")
    let modelLabel = NSTextField(labelWithString: "")
    let contextLabel = NSTextField(labelWithString: "")
    let gatewayLabel = NSTextField(labelWithString: "")
    let bgView = NSVisualEffectView()

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 230, height: 96),
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.level = .popUpMenu
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true

        bgView.frame = NSRect(x: 0, y: 0, width: 230, height: 96)
        bgView.material = .hudWindow
        bgView.state = .active
        bgView.blendingMode = .behindWindow
        bgView.wantsLayer = true
        bgView.layer?.cornerRadius = 12
        bgView.layer?.masksToBounds = true
        bgView.layer?.borderWidth = 0.5
        bgView.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.3).cgColor

        titleLabel.frame = NSRect(x: 14, y: 68, width: 202, height: 18)
        titleLabel.font = NSFont.systemFont(ofSize: 12, weight: .bold)
        titleLabel.textColor = .labelColor

        modelLabel.frame = NSRect(x: 14, y: 48, width: 202, height: 16)
        modelLabel.font = NSFont.systemFont(ofSize: 11, weight: .regular)
        modelLabel.textColor = .secondaryLabelColor

        contextLabel.frame = NSRect(x: 14, y: 28, width: 202, height: 16)
        contextLabel.font = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
        contextLabel.textColor = NSColor(red: 0.2, green: 0.65, blue: 1.0, alpha: 1.0)

        gatewayLabel.frame = NSRect(x: 14, y: 10, width: 202, height: 16)
        gatewayLabel.font = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .medium)
        gatewayLabel.textColor = NSColor(red: 0.3, green: 0.85, blue: 0.4, alpha: 1.0)

        bgView.addSubview(titleLabel)
        bgView.addSubview(modelLabel)
        bgView.addSubview(contextLabel)
        bgView.addSubview(gatewayLabel)

        self.contentView = bgView
    }

    func update(title: String, model: String, context: String, gateway: String? = nil) {
        titleLabel.stringValue = title
        modelLabel.stringValue = "模型: \(model)"
        contextLabel.stringValue = "上下文: \(context)"
        if let gw = gateway, !gw.isEmpty {
            gatewayLabel.stringValue = gw
            gatewayLabel.isHidden = false
        } else {
            gatewayLabel.isHidden = true
        }
    }
}
