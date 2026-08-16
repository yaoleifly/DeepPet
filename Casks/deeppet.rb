cask "deeppet" do
  version "1.0.0"
  sha256 "de33cd2bec1e6653ce957daad954b8e5ec6cf2829ff3d0816718d389696c9df9"

  url "https://github.com/yaoleifly/DeepPet/releases/download/v#{version}/DeepPet.dmg"
  name "DeepPet"
  desc "Lightweight, GPU-accelerated macOS menu bar companion for DeepSeek Harness"
  homepage "https://github.com/yaoleifly/DeepPet"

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
