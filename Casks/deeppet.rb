cask "deeppet" do
  version "1.0.5"
  sha256 "980caeadb27153b8fc7119576c8e0da9a389d152193a084399c67f9bef8ee778"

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
