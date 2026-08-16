# 🐾 DeepPet: DeepSeek Harness (DSH) macOS 菜单栏伴侣

**纯原生、GPU 硬件加速、零第三方依赖的 DeepSeek Harness 状态栏伴侣与多模型/插件控制台。**  
*A lightweight, GPU-accelerated macOS menu bar companion & marketplace for DeepSeek Harness.*

[![macOS](https://img.shields.io/badge/macOS-12.0%2B-blue?logo=apple)](https://github.com/yaoleifly/DeepPet)
[![Swift](https://img.shields.io/badge/Swift-Native-orange?logo=swift)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Homebrew](https://img.shields.io/badge/Homebrew-Cask-green?logo=homebrew)](https://brew.sh)

---

## 🌟 核心特性

- **🐱 RunCat 灵动视觉感知**：
  - 纯白大胖猫 / 极简鹦鹉 / 极简小鲸 3 款角色自由切换。
  - 基于 Apple CoreAnimation 与 GPU 硬件加速 (120Hz ProMotion) 驱动。
  - 直连 `session.jsonl.zstd` 毫秒级写入流，根据 Agent 实时负载动态变速（思考/调工具时极速飞奔，完成停笔后舒缓漫步）。
- **💡 悬停气泡瞥见 (Glanceable Tooltip)**：
  - 鼠标移动到状态栏猫猫上方，即可自动浮现当前 Agent 正在执行的工作区与模型状态，零打扰。
- **🤖 48+ 款多模型解耦一键切换**：
  - 动态扫描 `~/.dsh/settings.yaml`，通用支持 DeepSeek 官方直连、9router 等 48 款模型（Gemini 3.7 / Claude Sonnet 4 / GPT 5.6 / Grok 4.6 等）一键热切换，自动成对更新 `provider` 与 `model`。
- **🧩 插件与技能商店 (Plugin Marketplace)**：
  - 收录 `awesome-deepseek-harness` 精选插件，涵盖界面增强、主题皮肤、工程技能与辅助工具。
  - 支持一键安装、停用（保留配置）、恢复启用与卸载。
- **🚨 自动熔断回滚保护 (Rollback Guard)**：
  - 安装前自动创建配置快照，若第三方坏插件导致 DSH 崩溃，7.2 秒内自动熔断回滚至安装前状态并恢复服务。
- **🚀 零门槛双轨开箱体验**：
  - 老用户秒开自动识别已有环境与历史；新用户自动引导一键安装 DSH 核心环境。
- **⚡ 一键官方更新**：
  - 菜单栏一键检查并更新 `@deepseek-ai/dsh` 本体至最新版，自动热重启。

---

## 📦 安装方式

### 方式 1：Homebrew Cask 一键安装（推荐）

```bash
# 添加官方 Tap
brew tap yaoleifly/tap

# 安装 DeepPet
brew install --cask deeppet
```

### 方式 2：DMG 安装包直接安装

1. 前往 [Releases](https://github.com/yaoleifly/DeepPet/releases) 下载最新版本的 `DeepPet.dmg`。
2. 双击打开并将 `DeepPet` 拖入 `Applications`（应用程序）文件夹。
3. 双击打开即可使用。

> **提示**：若 macOS 提示“无法验证开发者”，请在「访达 → 应用程序」中右键点击 `DeepPet` 选择「打开」一次即可。

---

## 🚀 快速上手

1. **启动与就绪**：启动后，菜单栏右上角常驻可爱的小胖猫。
2. **快捷入口**：
   - 按 `⌘O`：浏览器秒开 DSH Web 交互界面。
   - 按 `⌘T`：终端直接拉起当前工作区的 `dsh --profile web` 会话。
   - 按 `⌘U`：从 npm 官方一键升级 DSH 本体。
3. **切换模型与插件**：
   - 点击 **「🤖 切换模型」**：任意切换官方或聚合模型。
   - 点击 **「🧩 插件商店」**：自由扩充主题皮肤与技能包。

---

## 🛠 本地开发与构建

项目采用纯原生 Swift + AppKit 实现，**零第三方依赖**，单命令即可完成构建与签名：

```bash
# 1. 克隆本仓库
git clone https://github.com/yaoleifly/DeepPet.git
cd DeepPet

# 2. 编译并签名 App Bundle
chmod +x build.sh
./build.sh

# 3. 运行体验
open DeepPet.app
```

---

## 📄 开源协议

本项目基于 [MIT License](./LICENSE) 开源。欢迎提交 Issue 与 PR 共同完善生态！
