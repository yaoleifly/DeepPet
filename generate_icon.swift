import Cocoa
import WebKit

class IconRenderer: NSObject, WKNavigationDelegate {
    let app = NSApplication.shared
    var webView: WKWebView!
    var targetURL: URL
    var outputPath: String
    var targetSize: NSSize

    init(targetURL: URL, outputPath: String, size: NSSize) {
        self.targetURL = targetURL
        self.outputPath = outputPath
        self.targetSize = size
        super.init()
    }

    func render() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: NSRect(origin: .zero, size: targetSize), configuration: config)
        webView.navigationDelegate = self
        webView.loadFileURL(targetURL, allowingReadAccessTo: targetURL.deletingLastPathComponent())
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let snapConfig = WKSnapshotConfiguration()
            snapConfig.snapshotWidth = NSNumber(value: Double(self.targetSize.width))
            webView.takeSnapshot(with: snapConfig) { image, error in
                if let image = image,
                   let tiffData = image.tiffRepresentation,
                   let bitmap = NSBitmapImageRep(data: tiffData),
                   let pngData = bitmap.representation(using: .png, properties: [:]) {
                    try? pngData.write(to: URL(fileURLWithPath: self.outputPath))
                    print("Successfully saved: \(self.outputPath)")
                } else {
                    print("Failed snapshot: \(String(describing: error))")
                }
                self.app.stop(nil)
            }
        }
    }
}

let args = CommandLine.arguments
if args.count >= 4 {
    let inputURL = URL(fileURLWithPath: args[1])
    let outPath = args[2]
    let sizeDim = Double(args[3]) ?? 1024
    let renderer = IconRenderer(targetURL: inputURL, outputPath: outPath, size: NSSize(width: sizeDim, height: sizeDim))
    renderer.render()
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.run()
}
