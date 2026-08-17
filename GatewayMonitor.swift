import Foundation

// MARK: - 网关健康度与延迟探活数据模型
struct GatewayPingResult {
    let isOnline: Bool
    let latencyMs: Int?
    let gatewayName: String
    let endpointUrl: String
    let activeProviderCount: Int
    let lastChecked: Date
}

// MARK: - 动态发现的模型元数据
struct DiscoveredModelItem: Equatable {
    let id: String
    let ownedBy: String
    let isCombo: Bool
    let contextLength: Int
    let hasReasoning: Bool
    let hasTools: Bool
    let hasVision: Bool
    
    var displayName: String {
        var tags: [String] = []
        if isCombo { tags.append("🔀 自动容灾") }
        if contextLength > 0 {
            let k = contextLength / 1000
            tags.append("\(k)k")
        }
        if hasReasoning { tags.append("思考") }
        let tagStr = tags.isEmpty ? "" : " (\(tags.joined(separator: " • ")))"
        return "\(id)\(tagStr)"
    }
}

// MARK: - 网关探活与配置管理器 (支持 9Router 及自定义 Gateway)
class GatewayHealthMonitor {
    static let shared = GatewayHealthMonitor()

    var lastResult: GatewayPingResult?
    private var isPinging = false

    // 从 settings.yaml 解析网关基础 URL
    func resolveGatewayBaseURL() -> (name: String, url: URL)? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let settingsFile = home.appendingPathComponent(".dsh/settings.yaml")
        guard let content = try? String(contentsOf: settingsFile, encoding: .utf8) else { return nil }

        var inProviders = false
        var currentProviderId = ""
        var currentProviderName = ""
        var currentBaseURL: String?

        let lines = content.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed == "providers:" || trimmed.hasPrefix("providers:") {
                inProviders = true
                continue
            }

            if inProviders {
                if !trimmed.hasPrefix("-") && trimmed.hasSuffix(":") && !trimmed.hasPrefix("models:") && !trimmed.hasPrefix("displayName:") && !trimmed.hasPrefix("baseURL:") && !trimmed.hasPrefix("apiKeyEnv:") && !trimmed.hasPrefix("api:") {
                    currentProviderId = trimmed.replacingOccurrences(of: ":", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                    currentProviderName = currentProviderId
                } else if trimmed.hasPrefix("displayName:") {
                    currentProviderName = trimmed.replacingOccurrences(of: "displayName:", with: "").trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                } else if trimmed.hasPrefix("baseURL:") {
                    let rawUrl = trimmed.replacingOccurrences(of: "baseURL:", with: "").trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    currentBaseURL = rawUrl
                    if currentProviderId == "ninerouter" || rawUrl.contains("20128") || rawUrl.contains("router") {
                        break
                    }
                }
            }
        }

        if let raw = currentBaseURL {
            let clean = raw.replacingOccurrences(of: "/v1", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let url = URL(string: clean) {
                return (name: currentProviderName.isEmpty ? "9Router" : currentProviderName, url: url)
            }
        }

        return (name: "9Router", url: URL(string: "http://localhost:20128")!)
    }

    // 异步探测网关延迟与健康度
    func probeGatewayLatency(completion: @escaping (GatewayPingResult) -> Void) {
        guard !isPinging else {
            if let last = lastResult { completion(last) }
            return
        }

        guard let gateway = resolveGatewayBaseURL() else {
            let res = GatewayPingResult(isOnline: false, latencyMs: nil, gatewayName: "AI 网关", endpointUrl: "", activeProviderCount: 0, lastChecked: Date())
            self.lastResult = res
            completion(res)
            return
        }

        probeTargetURL(gateway.url, name: gateway.name, completion: completion)
    }

    // 探测指定 URL 的网关
    func probeTargetURL(_ url: URL, name: String = "9Router", apiKey: String? = nil, completion: @escaping (GatewayPingResult) -> Void) {
        isPinging = true
        let healthURL = url.appendingPathComponent("api/health")
        let startTime = CFAbsoluteTimeGetCurrent()

        var request = URLRequest(url: healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 2.5

        let session = URLSession(configuration: .ephemeral)
        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            let latency = max(1, Int((CFAbsoluteTimeGetCurrent() - startTime) * 1000))

            var isOnline = false
            var providerCount = 0

            if let httpResp = response as? HTTPURLResponse, (200...399).contains(httpResp.statusCode) {
                isOnline = true
            }

            if isOnline {
                let modelsURL = url.appendingPathComponent("v1/models")
                var mReq = URLRequest(url: modelsURL)
                mReq.timeoutInterval = 2.0
                if let key = apiKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    mReq.setValue("Bearer \(key.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
                }
                let mTask = session.dataTask(with: mReq) { mData, _, _ in
                    if let mData = mData,
                       let json = try? JSONSerialization.jsonObject(with: mData) as? [String: Any],
                       let list = json["data"] as? [[String: Any]] {
                        providerCount = list.count
                    }

                    let finalRes = GatewayPingResult(
                        isOnline: true,
                        latencyMs: latency,
                        gatewayName: name,
                        endpointUrl: url.absoluteString,
                        activeProviderCount: providerCount,
                        lastChecked: Date()
                    )
                    self.lastResult = finalRes
                    self.isPinging = false
                    DispatchQueue.main.async { completion(finalRes) }
                }
                mTask.resume()
            } else {
                let finalRes = GatewayPingResult(
                    isOnline: false,
                    latencyMs: nil,
                    gatewayName: name,
                    endpointUrl: url.absoluteString,
                    activeProviderCount: 0,
                    lastChecked: Date()
                )
                self.lastResult = finalRes
                self.isPinging = false
                DispatchQueue.main.async { completion(finalRes) }
            }
        }
        task.resume()
    }

    // 动态拉取网关模型并执行“Combo 优先”优选排序
    func fetchAndRankModels(from baseURL: URL, apiKey: String? = nil, completion: @escaping (Bool, [DiscoveredModelItem], DiscoveredModelItem?) -> Void) {
        let modelsURL = baseURL.appendingPathComponent("v1/models")
        var request = URLRequest(url: modelsURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 3.5

        if let key = apiKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            request.setValue("Bearer \(key.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        }

        let session = URLSession(configuration: .ephemeral)
        let task = session.dataTask(with: request) { data, response, error in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = json["data"] as? [[String: Any]], !list.isEmpty else {
                DispatchQueue.main.async {
                    completion(false, [], nil)
                }
                return
            }

            var items: [DiscoveredModelItem] = []
            for m in list {
                guard let id = m["id"] as? String, !id.isEmpty else { continue }
                let ownedBy = m["owned_by"] as? String ?? ""
                let isCombo = (ownedBy.lowercased() == "combo")
                let ctxLength = m["context_length"] as? Int ?? 0

                var reasoning = false
                var tools = false
                var vision = false

                if let caps = m["capabilities"] as? [String: Any] {
                    reasoning = caps["reasoning"] as? Bool ?? false
                    tools = caps["tools"] as? Bool ?? false
                    vision = caps["vision"] as? Bool ?? false
                }

                items.append(DiscoveredModelItem(
                    id: id,
                    ownedBy: ownedBy,
                    isCombo: isCombo,
                    contextLength: ctxLength,
                    hasReasoning: reasoning,
                    hasTools: tools,
                    hasVision: vision
                ))
            }

            // 执行 Combo 优先多级加权排序
            let ranked = GatewayHealthMonitor.rankModels(items)
            let recommended = ranked.first

            DispatchQueue.main.async {
                completion(true, ranked, recommended)
            }
        }
        task.resume()
    }

    // 模型多级加权排序算法
    static func rankModels(_ models: [DiscoveredModelItem]) -> [DiscoveredModelItem] {
        return models.sorted { m1, m2 in
            // 1. Combo 容灾模型置顶 (如 manys)
            if m1.isCombo != m2.isCombo {
                return m1.isCombo
            }
            // 2. 具备思考和工具调用的主力模型 (如 gemini-3.7-flash, claude-sonnet)
            let m1Full = (m1.hasReasoning && m1.hasTools)
            let m2Full = (m2.hasReasoning && m2.hasTools)
            if m1Full != m2Full {
                return m1Full
            }
            // 3. 上下文窗口大的优先
            if m1.contextLength != m2.contextLength {
                return m1.contextLength > m2.contextLength
            }
            // 4. 字母序
            return m1.id < m2.id
        }
    }

    // 安全无损落盘：合并 settings.yaml 与 .credentials.yaml
    func applyGatewayConfiguration(baseURL: URL, apiKey: String?, models: [DiscoveredModelItem], activeModel: DiscoveredModelItem, completion: @escaping (Bool, String) -> Void) {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let dshDir = home.appendingPathComponent(".dsh")
        let settingsFile = dshDir.appendingPathComponent("settings.yaml")
        let credFile = dshDir.appendingPathComponent(".credentials.yaml")
        let fm = FileManager.default

        // 确保 ~/.dsh 目录存在
        try? fm.createDirectory(at: dshDir, withIntermediateDirectories: true)

        // 1. 自动生成备份快照
        if fm.fileExists(atPath: settingsFile.path) {
            let backupFile = dshDir.appendingPathComponent("settings.yaml.bak")
            try? fm.removeItem(at: backupFile)
            try? fm.copyItem(at: settingsFile, to: backupFile)
        }

        // 2. 写入或更新 .credentials.yaml
        if let key = apiKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let cleanKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
            var credContent = (try? String(contentsOf: credFile, encoding: .utf8)) ?? ""
            var credLines = credContent.components(separatedBy: .newlines)
            var found = false
            for (i, line) in credLines.enumerated() {
                if line.trimmingCharacters(in: .whitespaces).hasPrefix("NINEROUTER_API_KEY") {
                    credLines[i] = "NINEROUTER_API_KEY: \"\(cleanKey)\""
                    found = true
                    break
                }
            }
            if !found {
                if !credContent.isEmpty && !credContent.hasSuffix("\n") { credContent += "\n" }
                credContent += "NINEROUTER_API_KEY: \"\(cleanKey)\"\n"
            } else {
                credContent = credLines.joined(separator: "\n")
            }

            try? credContent.write(to: credFile, atomically: true, encoding: .utf8)
            // 设置权限为 600
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: credFile.path)
        }

        // 3. 构建 9router provider YAML 代码块
        let cleanBaseURL = baseURL.absoluteString.replacingOccurrences(of: "/v1", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        var providerYaml = """
    ninerouter:
      displayName: 9router
      apiKeyEnv: NINEROUTER_API_KEY
      api: openai-completions
      baseURL: \(cleanBaseURL)/v1
      models:
"""
        for m in models {
            providerYaml += "\n        - id: \(m.id)"
            if m.contextLength > 0 {
                providerYaml += "\n          contextWindow: \(m.contextLength)"
            }
        }

        // 4. 执行无损 YAML 合并
        var originalContent = (try? String(contentsOf: settingsFile, encoding: .utf8)) ?? ""
        var lines = originalContent.components(separatedBy: .newlines)

        // 4.1 更新 agent-default-model
        var inDefaultModel = false
        var defaultModelReplaced = false
        for (i, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "agent-default-model:" || trimmed.hasPrefix("agent-default-model:") {
                inDefaultModel = true
                continue
            }
            if inDefaultModel {
                if trimmed.hasPrefix("provider:") {
                    lines[i] = "  provider: ninerouter"
                } else if trimmed.hasPrefix("model:") {
                    lines[i] = "  model: \(activeModel.id)"
                    defaultModelReplaced = true
                }
                if !trimmed.isEmpty && !trimmed.hasPrefix("#") && !trimmed.hasPrefix("-")
                    && !trimmed.hasPrefix("provider:") && !trimmed.hasPrefix("model:")
                    && !trimmed.hasPrefix("reasoningEffort:") && trimmed.first != " " && trimmed.first != "\t" {
                    inDefaultModel = false
                }
            }
        }

        if !defaultModelReplaced {
            let defaultBlock = "agent-default-model:\n  provider: ninerouter\n  model: \(activeModel.id)\n"
            originalContent = defaultBlock + lines.joined(separator: "\n")
            lines = originalContent.components(separatedBy: .newlines)
        }

        // 4.2 更新或插入 llm-pi-ai.providers.ninerouter
        var inProviders = false
        var ninerouterStart: Int? = nil
        var ninerouterEnd: Int? = nil

        for (i, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "providers:" || trimmed.hasPrefix("providers:") {
                inProviders = true
                continue
            }
            if inProviders {
                if trimmed == "ninerouter:" || trimmed.hasPrefix("ninerouter:") {
                    ninerouterStart = i
                    var j = i + 1
                    while j < lines.count {
                        let nextTrim = lines[j].trimmingCharacters(in: .whitespaces)
                        // 判断是否跳出 ninerouter 作用域（遇到下一个 provider 或者是同级节点）
                        if !nextTrim.isEmpty && !lines[j].hasPrefix("    ") && !lines[j].hasPrefix("      ") && !lines[j].hasPrefix("        ") {
                            if !nextTrim.hasPrefix("#") {
                                ninerouterEnd = j
                                break
                            }
                        }
                        j += 1
                    }
                    if ninerouterEnd == nil { ninerouterEnd = lines.count }
                    break
                }
            }
        }

        if let start = ninerouterStart, let end = ninerouterEnd {
            // 替换已有 ninerouter 块
            lines.removeSubrange(start..<end)
            let newLines = providerYaml.components(separatedBy: .newlines)
            lines.insert(contentsOf: newLines, at: start)
        } else {
            // 查找 providers: 节点并在其下追加
            var providersIdx: Int? = nil
            for (i, line) in lines.enumerated() {
                if line.trimmingCharacters(in: .whitespaces) == "providers:" || line.trimmingCharacters(in: .whitespaces).hasPrefix("providers:") {
                    providersIdx = i
                    break
                }
            }

            if let pIdx = providersIdx {
                let newLines = providerYaml.components(separatedBy: .newlines)
                lines.insert(contentsOf: newLines, at: pIdx + 1)
            } else {
                // 如果不存在 providers 根节点，追加完整 llm-pi-ai 树
                let fullTree = "\nllm-pi-ai:\n  providers:\n" + providerYaml
                lines.append(fullTree)
            }
        }

        let finalYaml = lines.joined(separator: "\n")
        do {
            try finalYaml.write(to: settingsFile, atomically: true, encoding: .utf8)
            completion(true, "配置已成功安全落盘并激活 \(activeModel.id)")
        } catch {
            completion(false, "写入 settings.yaml 失败: \(error.localizedDescription)")
        }
    }
}
