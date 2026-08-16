#!/usr/bin/env bash
set -e

# ==============================================================================
# DeepPet Homebrew Cask 自动生成与更新脚本
# 用法: ./update_cask.sh <version> <github-owner>
# 示例: ./update_cask.sh 1.0.0 your-username
# ==============================================================================

VERSION="${1:-1.0.0}"
OWNER="${2:-your-username}"

echo "==> 正在编译并计算 DeepPet.dmg SHA-256 哈希..."
./build.sh >/dev/null 2>&1

mkdir -p /tmp/dmg_calc
cp -r DeepPet.app /tmp/dmg_calc/
ln -s /Applications /tmp/dmg_calc/Applications
rm -f DeepPet.dmg
hdiutil create -volname "DeepPet" -srcfolder /tmp/dmg_calc -ov -format UDZO DeepPet.dmg >/dev/null 2>&1
rm -rf /tmp/dmg_calc

SHA256=$(shasum -a 256 DeepPet.dmg | awk '{print $1}')
echo "==> Version: ${VERSION}"
echo "==> SHA-256: ${SHA256}"

mkdir -p Casks
cat << EOF > Casks/deeppet.rb
cask "deeppet" do
  version "${VERSION}"
  sha256 "${SHA256}"

  url "https://github.com/${OWNER}/DeepPet/releases/download/v#{version}/DeepPet.dmg"
  name "DeepPet"
  desc "Lightweight, GPU-accelerated macOS menu bar companion for DeepSeek Harness"
  homepage "https://github.com/${OWNER}/DeepPet"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :monterey"

  app "DeepPet.app"

  uninstall quit: "com.dsh.deeppet"

  zap trash: [
    "~/.dsh/profiles/web/.backup_snapshot",
    "~/Library/Preferences/com.dsh.deeppet.plist",
  ]
end
EOF

echo "==> ✅ Casks/deeppet.rb 生成完毕！"
