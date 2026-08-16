import Cocoa

func savePNG(image: NSImage, path: String) {
    if let tiff = image.tiffRepresentation,
       let rep = NSBitmapImageRep(data: tiff),
       let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: path))
    }
}

// MARK: - 1. 纯粹极简鹦鹉 (Parrot) 5 帧 + 离线帧 (已调优无栖木纯剪影)
func drawParrotFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
    let size: CGFloat = 36.0
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { img.unlockFocus(); return img }

    ctx.setStrokeColor(NSColor.black.cgColor)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.setLineWidth(1.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if isOffline {
        ctx.fillEllipse(in: CGRect(x: 12, y: 12, width: 13, height: 13))
        ctx.strokeLineSegments(between: [CGPoint(x: 13, y: 14), CGPoint(x: 7, y: 7)])
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 7, weight: .semibold), .foregroundColor: NSColor.black]
        NSString(string: "z").draw(at: NSPoint(x: 23, y: 19), withAttributes: attrs)
        img.unlockFocus()
        img.isTemplate = true
        return img
    }

    let yOffsets: [CGFloat] = [0.0, 0.8, 1.6, 0.8, -0.4]
    let yO = yOffsets[frameIndex % 5]

    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 13, y: 12 + yO))
    tail.addLine(to: CGPoint(x: 6, y: 3))
    ctx.addPath(tail)
    ctx.strokePath()

    let body = CGMutablePath()
    body.addRoundedRect(in: CGRect(x: 12, y: 9 + yO, width: 11, height: 17), cornerWidth: 5.5, cornerHeight: 5.5)
    ctx.addPath(body)
    ctx.fillPath()

    let beak = CGMutablePath()
    beak.move(to: CGPoint(x: 23, y: 24 + yO))
    beak.addCurve(to: CGPoint(x: 29, y: 20 + yO), control1: CGPoint(x: 27, y: 24 + yO), control2: CGPoint(x: 29, y: 22 + yO))
    beak.addLine(to: CGPoint(x: 23, y: 19 + yO))
    beak.closeSubpath()
    ctx.addPath(beak)
    ctx.fillPath()

    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillEllipse(in: CGRect(x: 19.2, y: 22 + yO, width: 1.8, height: 1.8))

    ctx.setFillColor(NSColor.black.cgColor)
    let wing = CGMutablePath()
    switch frameIndex % 5 {
    case 0:
        wing.move(to: CGPoint(x: 15, y: 20 + yO))
        wing.addLine(to: CGPoint(x: 10, y: 11 + yO))
        wing.addLine(to: CGPoint(x: 18, y: 11 + yO))
        wing.closeSubpath()
    case 1:
        wing.move(to: CGPoint(x: 14, y: 21 + yO))
        wing.addLine(to: CGPoint(x: 6, y: 20 + yO))
        wing.addLine(to: CGPoint(x: 15, y: 15 + yO))
        wing.closeSubpath()
    case 2:
        wing.move(to: CGPoint(x: 14, y: 22 + yO))
        wing.addLine(to: CGPoint(x: 6, y: 30 + yO))
        wing.addLine(to: CGPoint(x: 15, y: 17 + yO))
        wing.closeSubpath()
        ctx.fillEllipse(in: CGRect(x: 28, y: 25 + yO, width: 1.8, height: 1.8))
    case 3:
        wing.move(to: CGPoint(x: 14, y: 20 + yO))
        wing.addLine(to: CGPoint(x: 5, y: 17 + yO))
        wing.addLine(to: CGPoint(x: 14, y: 14 + yO))
        wing.closeSubpath()
    case 4:
        wing.move(to: CGPoint(x: 14, y: 19 + yO))
        wing.addLine(to: CGPoint(x: 7, y: 9 + yO))
        wing.addLine(to: CGPoint(x: 15, y: 13 + yO))
        wing.closeSubpath()
    default: break
    }
    ctx.addPath(wing)
    ctx.fillPath()

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// MARK: - 2. 纯粹极简小鲸鱼 (Whale) 5 帧 + 离线帧
func drawWhaleFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
    let size: CGFloat = 36.0
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { img.unlockFocus(); return img }

    ctx.setStrokeColor(NSColor.black.cgColor)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.setLineWidth(1.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if isOffline {
        let whale = CGMutablePath()
        whale.addEllipse(in: CGRect(x: 8, y: 12, width: 16, height: 11))
        ctx.addPath(whale)
        ctx.fillPath()

        // 尾巴
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 23, y: 17))
        tail.addLine(to: CGPoint(x: 29, y: 20))
        tail.addLine(to: CGPoint(x: 28, y: 14))
        tail.closeSubpath()
        ctx.addPath(tail)
        ctx.fillPath()

        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 7, weight: .semibold), .foregroundColor: NSColor.black]
        NSString(string: "z").draw(at: NSPoint(x: 22, y: 21), withAttributes: attrs)
        img.unlockFocus()
        img.isTemplate = true
        return img
    }

    let tailOffsets: [CGFloat] = [0.0, 2.5, 4.0, 1.5, -2.5]
    let yOffsets: [CGFloat] = [0.0, 0.8, 1.5, 0.8, -0.4]
    let bubbles: [CGFloat] = [0.0, 0.0, 1.5, 2.2, 0.0]

    let yO = yOffsets[frameIndex % 5]
    let tO = tailOffsets[frameIndex % 5]

    // 鲸鱼流线型躯干
    let whale = CGMutablePath()
    whale.move(to: CGPoint(x: 6, y: 18 + yO))
    whale.addCurve(to: CGPoint(x: 22, y: 26 + yO), control1: CGPoint(x: 6, y: 25 + yO), control2: CGPoint(x: 16, y: 26 + yO))
    whale.addCurve(to: CGPoint(x: 27, y: 18 + yO + tO), control1: CGPoint(x: 24, y: 24 + yO), control2: CGPoint(x: 26, y: 21 + yO))
    whale.addCurve(to: CGPoint(x: 6, y: 18 + yO), control1: CGPoint(x: 22, y: 15 + yO), control2: CGPoint(x: 14, y: 15 + yO))
    whale.closeSubpath()
    ctx.addPath(whale)
    ctx.fillPath()

    // 尾鳍
    let fin = CGMutablePath()
    fin.move(to: CGPoint(x: 27, y: 18 + yO + tO))
    fin.addLine(to: CGPoint(x: 32, y: 22 + yO + tO))
    fin.addLine(to: CGPoint(x: 30, y: 18 + yO + tO))
    fin.addLine(to: CGPoint(x: 32, y: 14 + yO + tO))
    fin.closeSubpath()
    ctx.addPath(fin)
    ctx.fillPath()

    // 极简眼睛
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillEllipse(in: CGRect(x: 10, y: 20 + yO, width: 1.8, height: 1.8))

    // 气泡
    let b = bubbles[frameIndex % 5]
    if b > 0 {
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fillEllipse(in: CGRect(x: 17, y: 28 + yO, width: b, height: b))
    }

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// MARK: - 3. 经典极简奔跑猫咪 (Cat) 5 帧 + 离线帧 (RunCat 风格)
func drawCatFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
    let size: CGFloat = 36.0
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { img.unlockFocus(); return img }

    ctx.setStrokeColor(NSColor.black.cgColor)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.setLineWidth(1.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if isOffline {
        // 沉睡蜷缩猫球
        ctx.fillEllipse(in: CGRect(x: 10, y: 10, width: 15, height: 12))
        // 猫耳
        let ear = CGMutablePath()
        ear.move(to: CGPoint(x: 21, y: 20))
        ear.addLine(to: CGPoint(x: 23, y: 25))
        ear.addLine(to: CGPoint(x: 25, y: 20))
        ear.closeSubpath()
        ctx.addPath(ear)
        ctx.fillPath()

        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 7, weight: .semibold), .foregroundColor: NSColor.black]
        NSString(string: "z").draw(at: NSPoint(x: 22, y: 20), withAttributes: attrs)
        img.unlockFocus()
        img.isTemplate = true
        return img
    }

    // 奔跑猫咪 5 帧姿态
    // 0: 前扑跃起 (前腿伸直，后腿拉伸)
    // 1: 凌空舒展
    // 2: 前脚着地
    // 3: 身体弓起蓄力
    // 4: 后腿蹬地
    let bodyY: [CGFloat] = [2.0, 3.0, 1.0, 0.0, 1.0]
    let bY = bodyY[frameIndex % 5]

    // 躯干 (椭圆身体)
    let body = CGMutablePath()
    body.addEllipse(in: CGRect(x: 10, y: 13 + bY, width: 15, height: 9))
    ctx.addPath(body)
    ctx.fillPath()

    // 猫头
    let head = CGMutablePath()
    head.addEllipse(in: CGRect(x: 21, y: 16 + bY, width: 9, height: 9))
    ctx.addPath(head)
    ctx.fillPath()

    // 尖尖猫耳 (两只)
    let ear1 = CGMutablePath()
    ear1.move(to: CGPoint(x: 24, y: 23 + bY))
    ear1.addLine(to: CGPoint(x: 25, y: 28 + bY))
    ear1.addLine(to: CGPoint(x: 27, y: 24 + bY))
    ear1.closeSubpath()
    ctx.addPath(ear1)
    ctx.fillPath()

    let ear2 = CGMutablePath()
    ear2.move(to: CGPoint(x: 27, y: 23 + bY))
    ear2.addLine(to: CGPoint(x: 29, y: 27 + bY))
    ear2.addLine(to: CGPoint(x: 30, y: 22 + bY))
    ear2.closeSubpath()
    ctx.addPath(ear2)
    ctx.fillPath()

    // 猫尾巴 (随帧飘动)
    let tailOffsets: [CGFloat] = [6.0, 8.0, 4.0, 2.0, 5.0]
    let tY = tailOffsets[frameIndex % 5]
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 11, y: 16 + bY))
    tail.addCurve(to: CGPoint(x: 5, y: 16 + bY + tY), control1: CGPoint(x: 8, y: 16 + bY), control2: CGPoint(x: 6, y: 14 + bY + tY))
    ctx.addPath(tail)
    ctx.strokePath()

    // 奔跑的四肢 (前后腿)
    switch frameIndex % 5 {
    case 0: // 凌空向前拉伸
        ctx.strokeLineSegments(between: [CGPoint(x: 23, y: 14 + bY), CGPoint(x: 31, y: 17 + bY)])
        ctx.strokeLineSegments(between: [CGPoint(x: 12, y: 14 + bY), CGPoint(x: 5, y: 9 + bY)])
    case 1: // 展体飞奔
        ctx.strokeLineSegments(between: [CGPoint(x: 24, y: 14 + bY), CGPoint(x: 30, y: 13 + bY)])
        ctx.strokeLineSegments(between: [CGPoint(x: 12, y: 14 + bY), CGPoint(x: 6, y: 11 + bY)])
    case 2: // 前脚着地
        ctx.strokeLineSegments(between: [CGPoint(x: 24, y: 14 + bY), CGPoint(x: 26, y: 7 + bY)])
        ctx.strokeLineSegments(between: [CGPoint(x: 12, y: 14 + bY), CGPoint(x: 8, y: 14 + bY)])
    case 3: // 弓腰收腿
        ctx.strokeLineSegments(between: [CGPoint(x: 22, y: 13 + bY), CGPoint(x: 20, y: 7 + bY)])
        ctx.strokeLineSegments(between: [CGPoint(x: 13, y: 13 + bY), CGPoint(x: 11, y: 7 + bY)])
    case 4: // 后腿蹬出
        ctx.strokeLineSegments(between: [CGPoint(x: 23, y: 14 + bY), CGPoint(x: 27, y: 11 + bY)])
        ctx.strokeLineSegments(between: [CGPoint(x: 13, y: 14 + bY), CGPoint(x: 6, y: 7 + bY)])
    default: break
    }

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// 导出 3 套完整的帧动画资源
let runners = ["parrot", "whale", "cat"]

for runner in runners {
    for i in 0..<5 {
        let img: NSImage
        switch runner {
        case "parrot": img = drawParrotFrame(frameIndex: i)
        case "whale":  img = drawWhaleFrame(frameIndex: i)
        case "cat":    img = drawCatFrame(frameIndex: i)
        default:       img = drawParrotFrame(frameIndex: i)
        }
        savePNG(image: img, path: "\(runner)_frame_\(i).png")
    }

    let offlineImg: NSImage
    switch runner {
    case "parrot": offlineImg = drawParrotFrame(frameIndex: 0, isOffline: true)
    case "whale":  offlineImg = drawWhaleFrame(frameIndex: 0, isOffline: true)
    case "cat":    offlineImg = drawCatFrame(frameIndex: 0, isOffline: true)
    default:       offlineImg = drawParrotFrame(frameIndex: 0, isOffline: true)
    }
    savePNG(image: offlineImg, path: "\(runner)_offline.png")
}

print("Generated all 3 Runner themes (Parrot, Whale, Cat) successfully.")
