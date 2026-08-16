import Cocoa

// 将 RunCat 原版官方 5 帧提取并生成 Retina 2x 高清 Template 图标
let fm = FileManager.default

func convertRunCatFrames() {
    for i in 0..<5 {
        let srcPath = "/tmp/RunCat365/RunCat365/resources/runners/cat/cat_\(i).png"
        guard let srcImg = NSImage(contentsOfFile: srcPath) else { continue }

        // 生成标准 Template 图标 (纯黑白 alpha 蒙版)
        let outImg = NSImage(size: NSSize(width: 26, height: 26))
        outImg.lockFocus()
        srcImg.draw(in: NSRect(x: 0, y: 0, width: 26, height: 26))
        outImg.unlockFocus()
        outImg.isTemplate = true

        if let tiff = outImg.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: "cat_frame_\(i).png"))
        }
    }

    // 离线休眠猫咪帧
    if let cat0 = NSImage(contentsOfFile: "/tmp/RunCat365/RunCat365/resources/runners/cat/cat_0.png") {
        let sleepImg = NSImage(size: NSSize(width: 26, height: 26))
        sleepImg.lockFocus()
        cat0.draw(in: NSRect(x: 0, y: 0, width: 26, height: 26))
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 7, weight: .bold),
            .foregroundColor: NSColor.black
        ]
        NSString(string: "z").draw(at: NSPoint(x: 18, y: 16), withAttributes: attrs)
        sleepImg.unlockFocus()
        sleepImg.isTemplate = true

        if let tiff = sleepImg.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: "cat_offline.png"))
        }
    }
}

convertRunCatFrames()
print("RunCat official cat frames successfully converted.")
