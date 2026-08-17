cask "deeppet" do
  version "1.0.4"
  sha256 "53b27340b426a327fb1229aaae197a04b3f925f7c2900956ccff67cf1dc30cda"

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
