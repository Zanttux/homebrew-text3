cask "text3" do
  arch arm: "aarch64", intel: "x86_64"

  version "0.2.7"
  sha256 arm:   "461d51441993d05a36ed94fa554cc5a28043cbad4c5a73026d0e28b62a9428f6",
         intel: "512c8a028a7cadc588454ad9b8c94e7648d24618b4a93d1625ef046b62a49806"

  url "https://github.com/Zanttux/text3/releases/download/v#{version}/text3-#{version}-macos-#{arch}.dmg"
  name "Text³"
  desc "Text, code and Markdown editor"
  homepage "https://github.com/Zanttux/text3"

  # Every release is a pre-release for now, which the "latest release" check skips.
  livecheck do
    url :url
    regex(/^v(\d+(?:\.\d+)+)$/i)
    strategy :github_releases do |json, regex|
      json.filter_map { |release| release["tag_name"]&.[](regex, 1) unless release["draft"] }
    end
  end

  depends_on :macos

  app "Text³.app"
  binary "#{appdir}/Text³.app/Contents/MacOS/text3"

  # No `zap`: the app's folder also holds unsaved work and earlier versions of files.
end
