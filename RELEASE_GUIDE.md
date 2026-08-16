# DeepPet 发布与 Homebrew Tap 分发操作指南

本指南手把手教你如何将 DeepPet 发布到 GitHub 并配置 Homebrew Cask，让全网 macOS 用户通过 `brew install --cask deeppet` 一键安装。

---

### 第一部分：准备你的 GitHub 仓库（只需做一次）

1. 在 GitHub 上新建公开仓库：`https://github.com/<你的用户名>/DeepPet`。
2. 在本地工作区关联并推送到该仓库：
   ```bash
   cd "/Users/go/Documents/dsh 菜单栏应用"
   git add .
   git commit -m "feat: initial release of DeepPet"
   git branch -M main
   git remote add origin https://github.com/<你的用户名>/DeepPet.git
   git push -u origin main
   ```

---

### 第二部分：发布首个版本 (GitHub Release)

你只需在本地打一个版本 Tag 并推送到 GitHub，GitHub Actions 会**全自动编译、签名、打包 DMG 并发布 Release**：

```bash
# 1. 自动生成对应版本的 Casks/deeppet.rb (自动填入真实 DMG SHA256)
./update_cask.sh 1.0.0 <你的用户名>

# 2. 提交并推送 Tag
git add .
git commit -m "chore: release v1.0.0"
git tag v1.0.0
git push origin main --tags
```
> 推送完成后，GitHub Actions 会在 1 分钟内自动完成打包，并生成 `https://github.com/<你的用户名>/DeepPet/releases/tag/v1.0.0`，里面包含已附带的 `DeepPet.dmg`。

---

### 第三部分：创建你自己的 Homebrew Tap 仓库（5 秒搞定）

1. 在 GitHub 上再创建一个仓库，命名为：**`homebrew-tap`**（必须叫这个名字，如 `https://github.com/<你的用户名>/homebrew-tap`）。
2. 在该仓库内创建 `Casks` 目录，并将本项目生成的 `Casks/deeppet.rb` 放进去提交：
   ```bash
   # 目录结构：
   homebrew-tap/
   └── Casks/
       └── deeppet.rb
   ```

---

### 第四部分：全网用户如何一行命令安装？

现在任何 Mac 用户只要在终端输入以下两行命令，即可直接安装使用：

```bash
# 1. 绑定你的个人 Tap 仓库
brew tap <你的用户名>/tap

# 2. 一键安装 DeepPet
brew install --cask deeppet
```

后续如果发布了 `v1.0.1`，用户只需运行 `brew upgrade deeppet` 即可静默完成自动更新！
