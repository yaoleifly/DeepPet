# 🐾 DeepPet: DeepSeek Harness (DSH) macOS 原生菜单栏伴侣

<p align="center">
  <b>极简、纯原生、GPU 硬件加速、零第三方依赖的 DeepSeek Harness 状态栏伴侣与多模型/插件控制台</b><br>
  <i>A lightweight, GPU-accelerated macOS menu bar companion & marketplace for DeepSeek Harness.</i>
</p>

<p align="center">
  <a href="https://github.com/yaoleifly/DeepPet"><img src="https://img.shields.io/badge/macOS-12.0%2B-blue?logo=apple" alt="macOS"></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-Native%20AppKit-orange?logo=swift" alt="Swift"></a>
  <a href="https://brew.sh"><img src="https://img.shields.io/badge/Homebrew-Cask-green?logo=homebrew" alt="Homebrew"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>

---

## 📖 项目简介

**DeepPet** 专为 [DeepSeek Harness (DSH)](https://github.com/deepseek-ai/deepseek-harness) 打造，摒弃了笨重的浏览器套壳思路，采用纯原生 Swift + AppKit + CoreAnimation 构建。它以极低的资源占用（内存 < 18MB，CPU < 0.2%）常驻 macOS 菜单栏，将原本黑盒的 Agent 执行过程转化为生动直观的桌面伴侣交互。

无论你是重度使用 DSH 的开发者，还是刚接触 AI 智能体的新手，DeepPet 都能为你提供开箱即用的多模型热切换、插件商店生态与服务守护能力。

```text
 ┌──────────────────────────────────────────────────────────────┐
 │                     macOS 菜单栏 (Menu Bar)                   │
 │   [ 🐱 纯白大胖猫 ]                                            │
 │         │                                                    │
 │         ├─► 悬停气泡：⚡ 正在思考/执行工具 [dsh 菜单栏应用]         │
 │         │                                                    │
 │         └─► 点击呼出极简控制台：                                │
 │             ● 服务待命 (PID: 45081 | 时长: 00:15:20)          │
 │             -----------------------------------------------  │
 │             📈 实时负载: 工作区 / 状态 / 模型                  │
 │             📊 工作区管理: 历史项目子菜单 (一键直达 Finder)      │
 │             🌐 打开 Web 界面 (⌘O) / 💻 启动 CLI 终端 (⌘T)     │
 │             🤖 切换模型: 官方 / 9router / 本地 48+ 款模型      │
 │             🧩 插件商店: 一键安装、停用、卸载 (自带崩溃自动熔断) │
 │             🎨 切换图标角色: 纯白大胖猫 / 极简鹦鹉 / 极简小鲸   │
 │             ⚡ 官方更新 (⌘U) / 🔑 API 凭据 (~/.dsh)           │
 └──────────────────────────────────────────────────────────────┘
```

---

## 🌟 核心特性明细

### 1. 🐱 灵动视觉感知 (RunCat 动效引擎)
- **3 款精美角色**：
  - `🐱 纯白大胖猫`：Q 弹圆滚体态、粉嫩小肉垫，5 步态连贯骨骼奔跑。
  - `🦜 极简鹦鹉`：无横线纯鸟体几何剪影，水平展翅与滑翔。
  - `🐳 极简小鲸`：流线型波浪游动、尾鳍摇摆与气泡喷涌。
- **毫秒级写入流联动 (Zero Latency)**：直连 `~/.dsh/sessions/` 会话写入流，Agent 思考/调工具时 **GPU 3.8x 极速狂飙**；停笔后平滑降速至 **0.75x 悠闲漫步**。
- **120Hz ProMotion 支持**：GPU 硬件矢量光栅化渲染，丝滑无卡顿。

### 2. 💡 悬停气泡瞥见 (Glanceable Tooltip)
- 鼠标移至状态栏猫猫上方，即可浮现当前 Agent 正在执行的工作区与模型名称，无需打开网页或点击菜单。

### 3. 🤖 48+ 款多模型通用解耦热切换
- 动态扫描 `~/.dsh/settings.yaml`，解耦支持：
  - **DeepSeek 官方直连**：`deepseek-v4-flash` / `deepseek-v4-pro` (1000k 上下文)。
  - **9router / 多提供方聚合**：Gemini 3.7/3.6、Claude Sonnet 4/Opus 4、GPT 5.6/5.5/o3、Grok 4.6、MiniMax M3 等 46+ 款模型。
- 点击任一模型自动写入配置，即刻生效。

### 4. 🧩 DSH 插件与技能商店 (Plugin Marketplace)
- 收录 `awesome-deepseek-harness` 精选扩展：
  - `🛠 界面`：全局快捷键、会话搜索 (Ctrl+F)、文件链接直达、思考标签吸顶、命令历史。
  - `🎨 皮肤`：Catppuccin 莫兰迪、Claude 暖黑衬线、Mica 磨砂玻璃。
  - `🧠 技能`：Matt Pocock 中文工程技能包、确定性工具箱、多模态视觉套件。
  - `🔔 工具`：事件提示音中心、悬浮番茄钟。
- **🚨 自动熔断回滚 (Rollback Guard)**：安装前自动备份配置快照；若第三方插件引发启动崩溃，7.2 秒内自动熔断回滚至安装前状态并恢复服务。

### 5. 🚀 双轨开箱即用 (Smart Onboarding)
- **老用户**：秒级自动识别已有模型配置、工作区历史与凭据。
- **新用户**：自动检测环境缺失，一键调用 npm 全自动安装 DSH 核心。

---

## 📦 安装与升级

### 方式 1：Homebrew Cask 一键安装（推荐）

```bash
# 1. 添加官方 Tap 仓库
brew tap yaoleifly/tap

# 2. 安装 DeepPet
brew install --cask deeppet
```

升级到最新版本：
```bash
brew upgrade deeppet
```

### 方式 2：下载 DMG 安装包直接使用

1. 前往 [Releases](https://github.com/yaoleifly/DeepPet/releases) 页面下载 `DeepPet.dmg`。
2. 双击打开并将 `DeepPet` 拖入 `Applications`（应用程序）文件夹。
3. 双击打开即可使用。

> **提示**：若 macOS 提示“无法验证开发者”，请在「访达 → 应用程序」中右键点击 `DeepPet` 选择「打开」一次即可。

---

## 🎮 使用指南与快捷键

| 功能 | 菜单入口 / 快捷键 | 说明 |
| :--- | :--- | :--- |
| **打开 Web 界面** | `⌘O` | 默认浏览器秒开 DSH 交互界面 (`http://127.0.0.1:3080`) |
| **启动 CLI 终端** | `⌘T` | 自动在当前工作区打开终端并拉起 `dsh --profile web` |
| **切换默认主模型** | `🤖 切换模型 ▶` | 分系列点击 48 款模型，免改 YAML 即刻生效 |
| **插件安装与管理** | `🧩 插件商店 ▶` | 一键安装、停用（保留配置）、启用或卸载社区插件 |
| **切换图标角色** | `🎨 切换图标角色 ▶` | 在纯白大胖猫、极简鹦鹉、极简小鲸间自由切换 |
| **官方更新 DSH** | `⌘U` | 一键通过 npm 拉取官方最新 `@deepseek-ai/dsh` 并热重启 |
| **编辑 API 凭据** | `⌘,` | 默认编辑器直接打开 `~/.dsh/.credentials.yaml` |

---

## 🛠 本地编译与构建

DeepPet 基于纯原生 Swift 实现，**不需要 Node.js、pnpm、Electron 或任何外部三方库**，系统自带 `swiftc` 即可单命令构建：

```bash
# 1. 克隆代码仓库
git clone https://github.com/yaoleifly/DeepPet.git
cd DeepPet

# 2. 编译并签名生成 DeepPet.app
chmod +x build.sh
./build.sh

# 3. 运行应用
open DeepPet.app
```

---

## ❓ 常见问题 (FAQ)

<details>
<summary><b>Q: 打开应用后提示端口未监听怎么办？</b></summary>
DeepPet 启动时会自动在后台拉起 <code>dsh web</code> 服务。若首次运行，可在菜单栏点击「启动后台服务」；若未安装 DSH，可在菜单顶部点击「🚀 新手安装引导」一键安装。
</details>

<details>
<summary><b>Q: 插件安装失败导致 DSH 无法启动如何恢复？</b></summary>
DeepPet 内置了事务级熔断引擎。当新装插件导致 DSH 启动超时或崩溃时，系统会在 7.2 秒内自动触发回滚，还原 <code>package.json</code> 与 <code>cordis.patch.yml</code> 并重新拉起旧服务，无需手动排错。
</details>

---

## 📄 开源协议

本项目基于 [MIT License](./LICENSE) 协议开源，欢迎 Star ⭐️、提交 Issue 或发起 Pull Request 共同完善生态！
