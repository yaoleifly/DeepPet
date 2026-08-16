import Cocoa
import UserNotifications

// MARK: - 插件与技能数据模型
struct DSHPluginItem: Codable {
    let id: String
    let name: String
    let category: String // "UI 增强" / "主题皮肤" / "核心技能" / "实用小工具"
    let desc: String
    let repoUrl: String
    let installTarget: String // npm 包名或 git 仓库名
    var isInstalled: Bool = false
    var isDisabled: Bool = false
}

// MARK: - 插件市场管理器 (解析索引 + 安装/卸载/停用/启用)
class DSHPluginStoreManager {
    static let shared = DSHPluginStoreManager()

    var plugins: [DSHPluginItem] = []
    var isInstalling = false
    var currentInstallingPlugin: String?

    init() {
        loadCuratedPlugins()
        refreshInstalledStatus()
    }

    private var profileWebDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".dsh/profiles/web")
    }

    private var cordisPatchURL: URL {
        profileWebDir.appendingPathComponent("cordis.patch.yml")
    }

    private var packageJSONURL: URL {
        profileWebDir.appendingPathComponent("package.json")
    }

    // 内置精选自 awesome-deepseek-harness 的高质量插件与技能列表
    func loadCuratedPlugins() {
        plugins = [
            DSHPluginItem(
                id: "@blue-a11y/dsh-client-shortcuts",
                name: "全局快捷键 (Shortcuts)",
                category: "🛠 界面",
                desc: "提供 Mod+L/K/Shift+C 等全局快捷键",
                repoUrl: "https://github.com/blue-a11y/dsh-client-shortcuts",
                installTarget: "github:blue-a11y/dsh-client-shortcuts"
            ),
            DSHPluginItem(
                id: "@beijingwahw/dsh-conv-search",
                name: "会话搜索 (Ctrl+F)",
                category: "🛠 界面",
                desc: "对话全文关键词检索高亮",
                repoUrl: "https://github.com/beijingwahw/dsh-conv-search",
                installTarget: "github:beijingwahw/dsh-conv-search"
            ),
            DSHPluginItem(
                id: "@a903067276-rgb/dsh-file-mentions",
                name: "文件链接直达 (File Mentions)",
                category: "🛠 界面",
                desc: "点击回复中的路径直达 Finder 或编辑器",
                repoUrl: "https://github.com/a903067276-rgb/dsh-file-mentions",
                installTarget: "github:a903067276-rgb/dsh-file-mentions"
            ),
            DSHPluginItem(
                id: "@han-1413141/dsh-sticky-disclosure",
                name: "思考标签吸顶 (Sticky Tags)",
                category: "🛠 界面",
                desc: "Think 与工具卡片吸顶固定在视口",
                repoUrl: "https://github.com/Han-1413141/dsh-sticky-disclosure",
                installTarget: "github:Han-1413141/dsh-sticky-disclosure"
            ),
            DSHPluginItem(
                id: "@xuender/dsh-history",
                name: "命令历史记录 (History)",
                category: "🛠 界面",
                desc: "输入框 ↑/↓ 快速翻阅重发历史指令",
                repoUrl: "https://github.com/xuender/dsh-history",
                installTarget: "github:xuender/dsh-history"
            ),

            // 2. 主题与皮肤类
            DSHPluginItem(
                id: "@zhijun-dai/catppuccin-dsh-theme",
                name: "Catppuccin 莫兰迪柔色",
                category: "🎨 皮肤",
                desc: "马卡龙与莫兰迪粉彩护眼主题",
                repoUrl: "https://github.com/zhijun-dai/Catppuccin-dsh-theme",
                installTarget: "github:zhijun-dai/Catppuccin-dsh-theme"
            ),
            DSHPluginItem(
                id: "@pakiknowledge/dsh-client-ui-skin-claude",
                name: "Claude 暖黑衬线皮肤",
                category: "🎨 皮肤",
                desc: "陶土橙配色与衬线字体排版",
                repoUrl: "https://github.com/PAKIKNOWLEDGE/dsh-client-ui-skin-claude",
                installTarget: "github:PAKIKNOWLEDGE/dsh-client-ui-skin-claude"
            ),
            DSHPluginItem(
                id: "@hearingimpaired-conversion320/DSH-Transparent-UI-Plugin",
                name: "Mica 磨砂透光玻璃",
                category: "🎨 皮肤",
                desc: "支持模糊度与壁纸透光的玻璃质感",
                repoUrl: "https://github.com/Hearingimpaired-conversion320/DSH-Transparent-UI-Plugin",
                installTarget: "github:Hearingimpaired-conversion320/DSH-Transparent-UI-Plugin"
            ),

            // 3. 核心 Agent 技能与工具集
            DSHPluginItem(
                id: "@gongyijie85/mattpocock-skills-dsh-zh",
                name: "Matt Pocock 工程技能 (中文)",
                category: "🧠 技能",
                desc: "TDD、审查、调试等 25 项全套工程技能",
                repoUrl: "https://github.com/gongyijie85/mattpocock-skills-dsh-zh",
                installTarget: "github:gongyijie85/mattpocock-skills-dsh-zh"
            ),
            DSHPluginItem(
                id: "@omdsh-dev/dsh-toolkit",
                name: "确定性工具箱 (Toolkit)",
                category: "🧠 技能",
                desc: "纯函数时间、编码、JSON、计算器、Diff、正则",
                repoUrl: "https://github.com/omdsh-dev/dsh-toolkit",
                installTarget: "github:omdsh-dev/dsh-toolkit"
            ),
            DSHPluginItem(
                id: "@anionex/dsh-vision-toolkit",
                name: "视觉感知套件 (Vision)",
                category: "🧠 技能",
                desc: "长截图 OCR、UI 还原与像素对比",
                repoUrl: "https://github.com/Anionex/dsh-vision-toolkit",
                installTarget: "github:Anionex/dsh-vision-toolkit"
            ),

            // 4. 实用小工具
            DSHPluginItem(
                id: "@610la/dsh-notification-center",
                name: "事件提示音中心",
                category: "🔔 工具",
                desc: "任务完成、报错、权限确认提示音",
                repoUrl: "https://github.com/610la/dsh-notification-center",
                installTarget: "github:610la/dsh-notification-center"
            ),
            DSHPluginItem(
                id: "@causebefore/dsh-pomodoro",
                name: "悬浮番茄钟 (Pomodoro)",
                category: "🔔 工具",
                desc: "专注/休息时钟与节奏控制",
                repoUrl: "https://github.com/causebefore/dsh-pomodoro",
                installTarget: "github:causebefore/dsh-pomodoro"
            )
        ]
    }

    // 从已安装插件的 cordis.patch.yml 中解析其 cordis loader row id (如 ui-skin-claude)
    func pluginRowId(_ plugin: DSHPluginItem) -> String? {
        let patchURL = profileWebDir.appendingPathComponent("node_modules/\(plugin.id)/cordis.patch.yml")
        guard let content = try? String(contentsOf: patchURL, encoding: .utf8) else { return nil }

        // 寻找 - insert: 块下的第一个 - id: xxx
        var inInsert = false
        for line in content.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "- insert:" { inInsert = true; continue }
            if inInsert {
                if trimmed.hasPrefix("- id:") {
                    let id = trimmed.replacingOccurrences(of: "- id:", with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "'\""))
                    return id
                }
                if trimmed.hasPrefix("- ") && !trimmed.hasPrefix("- id:") { break }
            }
        }
        return nil
    }

    // 扫描已安装插件与停用状态
    func refreshInstalledStatus() {
        guard let data = try? Data(contentsOf: packageJSONURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let deps = json["dependencies"] as? [String: Any] else { return }

        let patchContent = (try? String(contentsOf: cordisPatchURL, encoding: .utf8)) ?? ""

        for i in 0..<plugins.count {
            let id = plugins[i].id
            let target = plugins[i].installTarget
            plugins[i].isInstalled = (deps[id] != nil || deps[target] != nil)

            // 停用状态：cordis.patch.yml 中存在 id: <rowId> 且紧随 disabled: true
            if let rowId = pluginRowId(plugins[i]) {
                let lines = patchContent.components(separatedBy: .newlines)
                var foundId = false
                var isOff = false
                for (_, line) in lines.enumerated() {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    if trimmed == "id: \(rowId)" { foundId = true; continue }
                    if foundId {
                        if trimmed.hasPrefix("disabled:") {
                            isOff = trimmed.contains("true")
                            break
                        }
                        if trimmed.hasPrefix("- id:") || trimmed.hasPrefix("- insert:") || trimmed == "[]" {
                            break
                        }
                    }
                }
                plugins[i].isDisabled = isOff
            }
        }
    }

    private var snapshotBackupDir: URL {
        profileWebDir.appendingPathComponent(".backup_snapshot")
    }

    // 创建当前 web profile 配置文件的安全快照 (package.json, pnpm-lock.yaml, cordis.patch.yml)
    func createSnapshot() {
        let fm = FileManager.default
        try? fm.createDirectory(at: snapshotBackupDir, withIntermediateDirectories: true)

        let files = ["package.json", "pnpm-lock.yaml", "cordis.patch.yml"]
        for file in files {
            let src = profileWebDir.appendingPathComponent(file)
            let dst = snapshotBackupDir.appendingPathComponent(file)
            try? fm.removeItem(at: dst)
            if fm.fileExists(atPath: src.path) {
                try? fm.copyItem(at: src, to: dst)
            }
        }
    }

    private var envPrefix: String {
        "export PATH=\"/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:$HOME/.nvm/versions/node/$(ls $HOME/.nvm/versions/node 2>/dev/null | tail -1)/bin:$HOME/.fnm/current/bin:$HOME/.local/bin:$PATH\"; "
    }

    // 发生启动异常时一键回滚快照并还原依赖
    func restoreSnapshot(completion: @escaping () -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { completion(); return }
            let fm = FileManager.default

            let files = ["package.json", "pnpm-lock.yaml", "cordis.patch.yml"]
            for file in files {
                let backupFile = self.snapshotBackupDir.appendingPathComponent(file)
                let dst = self.profileWebDir.appendingPathComponent(file)
                if fm.fileExists(atPath: backupFile.path) {
                    try? fm.removeItem(at: dst)
                    try? fm.copyItem(at: backupFile, to: dst)
                }
            }

            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            task.arguments = ["-l", "-c", "\(self.envPrefix)cd \(self.profileWebDir.path) && pnpm install --offline || pnpm install"]
            try? task.run()
            task.waitUntilExit()

            self.refreshInstalledStatus()
            DispatchQueue.main.async {
                completion()
            }
        }
    }

    // 探活成功后丢弃快照
    func discardSnapshot() {
        try? FileManager.default.removeItem(at: snapshotBackupDir)
    }

    // 一键安装插件（带事务性快照备份与自动回滚保护）
    func installPlugin(plugin: DSHPluginItem, completion: @escaping (Bool, String) -> Void) {
        guard !isInstalling else {
            completion(false, "已有插件正在安装中")
            return
        }

        createSnapshot()

        isInstalling = true
        currentInstallingPlugin = plugin.name

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let task = Process()
            let pipe = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            task.arguments = ["-l", "-c", "\(self.envPrefix)dsh plugin --profile web add \(plugin.installTarget)"]
            task.standardOutput = pipe
            task.standardError = pipe

            try? task.run()
            task.waitUntilExit()

            let success = (task.terminationStatus == 0)
            let outData = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: outData, encoding: .utf8) ?? ""

            self.isInstalling = false
            self.currentInstallingPlugin = nil
            self.refreshInstalledStatus()

            DispatchQueue.main.async {
                completion(success, output)
            }
        }
    }

    // 卸载插件 (使用包名精准移除 package.json 依赖，并在执行前预先解析 rowId 以便干净清理 patch)
    func uninstallPlugin(plugin: DSHPluginItem, completion: @escaping (Bool) -> Void) {
        let capturedRowId = self.pluginRowId(plugin)

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/zsh")
            let targetPkg = plugin.id.isEmpty ? plugin.installTarget : plugin.id
            task.arguments = ["-l", "-c", "\(self.envPrefix)dsh plugin --profile web rm \(targetPkg)"]
            try? task.run()
            task.waitUntilExit()

            if task.terminationStatus == 0, let rowId = capturedRowId {
                self.removePatchEntry(rowId: rowId)
            }

            self.refreshInstalledStatus()
            DispatchQueue.main.async {
                completion(task.terminationStatus == 0)
            }
        }
    }

    // 从 cordis.patch.yml 彻底移除某个 row id 的所有顶层条目（含其缩进子行）
    private func removePatchEntry(rowId: String) {
        var content = (try? String(contentsOf: cordisPatchURL, encoding: .utf8)) ?? ""
        var lines = content.components(separatedBy: .newlines)

        // 循环移除直到不存在任何属于该 rowId 的块
        var hasRemoved = false
        repeat {
            hasRemoved = false
            var removeStart: Int? = nil

            for (i, line) in lines.enumerated() {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed == "id: \(rowId)" || trimmed == "- id: \(rowId)" || trimmed.hasSuffix("id: \(rowId)") {
                    removeStart = i
                    var j = i
                    while j >= 0 {
                        let t = lines[j].trimmingCharacters(in: .whitespaces)
                        if t.hasPrefix("- id:") { removeStart = j; break }
                        j -= 1
                    }
                    break
                }
            }

            if let start = removeStart {
                var end = start + 1
                while end < lines.count {
                    let t = lines[end]
                    let trimmed = t.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("- id:") { break }
                    if trimmed.hasPrefix("disabled:") || t.hasPrefix(" ") || t.hasPrefix("\t") || trimmed.isEmpty {
                        end += 1
                    } else {
                        break
                    }
                }
                lines.removeSubrange(start..<end)
                hasRemoved = true
            }
        } while hasRemoved

        // 如果移除后没有任何 - id: 条目，回退为空列表 [] 占位
        let remainingHasItems = lines.contains { $0.trimmingCharacters(in: .whitespaces).hasPrefix("- id:") }
        if !remainingHasItems {
            var cleaned: [String] = []
            for l in lines {
                if l.trimmingCharacters(in: .whitespaces).hasPrefix("#") {
                    cleaned.append(l)
                }
            }
            cleaned.append("[]")
            lines = cleaned
        }

        content = lines.joined(separator: "\n")
        try? content.write(to: cordisPatchURL, atomically: true, encoding: .utf8)
    }

    // 停用/启用插件 (通过 profile 层 cordis.patch.yml 注入 disabled 行，无需卸载)
    func setPluginDisabled(_ plugin: DSHPluginItem, disabled: Bool, completion: @escaping (Bool) -> Void) {
        guard let rowId = pluginRowId(plugin) else {
            completion(false)
            return
        }

        var content = (try? String(contentsOf: cordisPatchURL, encoding: .utf8)) ?? ""
        var lines = content.components(separatedBy: .newlines)
        var foundIdIdx: Int? = nil

        for (idx, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "id: \(rowId)" || trimmed == "- id: \(rowId)" || trimmed.hasSuffix("id: \(rowId)") {
                foundIdIdx = idx
                break
            }
        }

        if disabled {
            if let idx = foundIdIdx {
                // 已存在该 id：确保其下有 disabled: true
                if idx + 1 < lines.count,
                   lines[idx + 1].trimmingCharacters(in: .whitespaces).hasPrefix("disabled:") {
                    lines[idx + 1] = "  disabled: true"
                } else {
                    lines.insert("  disabled: true", at: idx + 1)
                }
            } else {
                // 不存在该 id：必须把独立一行的 []（空顶层列表）替换为列表项，
                // 绝不能在 [] 之后追加顶层条目（那会导致 YAML 解析失败）。
                let block = "- id: \(rowId)\n  disabled: true"

                // 1) 找到 trim 后恰好为 "[]" 的那一行，整行替换为块
                var replacedEmptyList = false
                for (i, line) in lines.enumerated() {
                    if line.trimmingCharacters(in: .whitespacesAndNewlines) == "[]" {
                        lines[i] = block
                        replacedEmptyList = true
                        break
                    }
                }

                // 2) 没有空列表占位：文件已是顶层列表，在末尾追加新条目
                if !replacedEmptyList {
                    var trimmed = lines
                    while let last = trimmed.last, last.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        trimmed.removeLast()
                    }
                    trimmed.append(block)
                    lines = trimmed
                }

                content = lines.joined(separator: "\n")
                try? content.write(to: cordisPatchURL, atomically: true, encoding: .utf8)
                self.refreshInstalledStatus()
                DispatchQueue.main.async { completion(true) }
                return
            }
        } else {
            // 恢复启用：彻底从 cordis.patch.yml 移除该条目（最干净，让插件完全恢复正常加载）
            removePatchEntry(rowId: rowId)
            self.refreshInstalledStatus()
            DispatchQueue.main.async { completion(true) }
            return
        }

        content = lines.joined(separator: "\n")
        try? content.write(to: cordisPatchURL, atomically: true, encoding: .utf8)
        refreshInstalledStatus()
        DispatchQueue.main.async { completion(true) }
    }
}
