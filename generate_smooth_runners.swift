import Cocoa

func savePNG(image: NSImage, path: String) {
    if let tiff = image.tiffRepresentation,
       let rep = NSBitmapImageRep(data: tiff),
       let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: path))
    }
}

let TOTAL_FRAMES = 8
let size: CGFloat = 36.0

// MARK: - 1. 丝滑极简鹦鹉 (Parrot) 8 帧正弦波空气动力学展翅与身体律动
func drawSmoothParrotFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { img.unlockFocus(); return img }

    ctx.setStrokeColor(NSColor.black.cgColor)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.setLineWidth(1.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if isOffline {
        // 离线休眠
        ctx.fillEllipse(in: CGRect(x: 12, y: 12, width: 13, height: 13))
        ctx.strokeLineSegments(between: [CGPoint(x: 13, y: 14), CGPoint(x: 7, y: 7)])
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 7, weight: .semibold), .foregroundColor: NSColor.black]
        NSString(string: "z").draw(at: NSPoint(x: 23, y: 19), withAttributes: attrs)
        img.unlockFocus()
        img.isTemplate = true
        return img
    }

    // 相位角 theta: 0 ~ 2*PI
    let theta = (CGFloat(frameIndex) / CGFloat(TOTAL_FRAMES)) * 2.0 * .pi
    
    // 躯干垂直浮沉 (正弦谐波)
    let bodyY = sin(theta) * 1.5
    // 尾羽相位滞后 45 度
    let tailTheta = theta - .pi / 4.0
    let tailAngle = sin(tailTheta) * 2.0

    // 1. 尾羽 (自然摆动的单斜切羽)
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: 13, y: 12 + bodyY))
    tail.addLine(to: CGPoint(x: 6 + tailAngle * 0.4, y: 3 + tailAngle * 0.8))
    ctx.addPath(tail)
    ctx.strokePath()

    // 2. 躯干 (胶囊圆角几何体)
    let body = CGMutablePath()
    body.addRoundedRect(in: CGRect(x: 12, y: 9 + bodyY, width: 11, height: 17), cornerWidth: 5.5, cornerHeight: 5.5)
    ctx.addPath(body)
    ctx.fillPath()

    // 3. 极简鹦鹉标志大弯喙
    let beak = CGMutablePath()
    beak.move(to: CGPoint(x: 23, y: 24 + bodyY))
    beak.addCurve(to: CGPoint(x: 29, y: 20 + bodyY), control1: CGPoint(x: 27, y: 24 + bodyY), control2: CGPoint(x: 29, y: 22 + bodyY))
    beak.addLine(to: CGPoint(x: 23, y: 19 + bodyY))
    beak.closeSubpath()
    ctx.addPath(beak)
    ctx.fillPath()

    // 4. 眼睛
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillEllipse(in: CGRect(x: 19.2, y: 22 + bodyY, width: 1.8, height: 1.8))

    // 5. 翅膀连续扇动插值 (根据 cos(theta) 平滑过渡翼尖坐标)
    // 翼根位于 (14, 20 + bodyY)
    // 翼尖从最高点 (6, 30) 平滑旋转划弧到最低点 (7, 10)
    let wingProgress = cos(theta) // -1.0 (最下) ~ 1.0 (最上)
    let wingTipX = 6.0 + (1.0 - abs(wingProgress)) * 8.0 // 中间收拢在身侧，上下扇动时展开
    let wingTipY = 20.0 + bodyY + wingProgress * 9.0

    let wingMidX = (14.0 + wingTipX) * 0.5 - 2.0
    let wingMidY = (16.0 + bodyY + wingTipY) * 0.5 + (wingProgress > 0 ? 3.0 : -3.0)

    ctx.setFillColor(NSColor.black.cgColor)
    let wing = CGMutablePath()
    wing.move(to: CGPoint(x: 15, y: 21 + bodyY))
    wing.addQuadCurve(to: CGPoint(x: wingTipX, y: wingTipY), control: CGPoint(x: wingMidX, y: wingMidY))
    wing.addLine(to: CGPoint(x: 15, y: 14 + bodyY))
    wing.closeSubpath()
    ctx.addPath(wing)
    ctx.fillPath()

    // 翅膀处于最高扬起帧时（思考高潮）呈现极简微光
    if frameIndex == 0 {
        ctx.fillEllipse(in: CGRect(x: 28, y: 25 + bodyY, width: 1.6, height: 1.6))
    }

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// MARK: - 2. 丝滑极简小鲸 (Whale) 8 帧流体波动摆尾与气泡喷涌
func drawSmoothWhaleFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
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

    let theta = (CGFloat(frameIndex) / CGFloat(TOTAL_FRAMES)) * 2.0 * .pi

    // 水波流体行进波：头部微动，尾部大幅谐波摆动
    let headY = sin(theta) * 0.8
    let bodyY = sin(theta - 0.4) * 1.2
    let tailY = sin(theta - 1.2) * 3.6 // 尾部相位滞后，形成逼真水波蠕动

    // 鲸鱼流线型躯干
    let whale = CGMutablePath()
    whale.move(to: CGPoint(x: 6, y: 18 + headY))
    whale.addCurve(to: CGPoint(x: 22, y: 25 + bodyY), control1: CGPoint(x: 6, y: 24 + headY), control2: CGPoint(x: 15, y: 26 + bodyY))
    whale.addCurve(to: CGPoint(x: 27, y: 18 + tailY), control1: CGPoint(x: 24, y: 23 + bodyY), control2: CGPoint(x: 26, y: 20 + tailY))
    whale.addCurve(to: CGPoint(x: 6, y: 18 + headY), control1: CGPoint(x: 22, y: 15 + bodyY), control2: CGPoint(x: 14, y: 14 + bodyY))
    whale.closeSubpath()
    ctx.addPath(whale)
    ctx.fillPath()

    // 柔韧摆动的双叶尾鳍
    let finAngle = cos(theta - 1.2) * 0.4
    let fin = CGMutablePath()
    fin.move(to: CGPoint(x: 27, y: 18 + tailY))
    fin.addLine(to: CGPoint(x: 32, y: 22 + tailY + finAngle * 5.0))
    fin.addLine(to: CGPoint(x: 30, y: 18 + tailY))
    fin.addLine(to: CGPoint(x: 32, y: 14 + tailY - finAngle * 5.0))
    fin.closeSubpath()
    ctx.addPath(fin)
    ctx.fillPath()

    // 眼睛
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillEllipse(in: CGRect(x: 10, y: 20 + headY, width: 1.8, height: 1.8))

    // 连续喷涌微气泡轨迹 (周期向上浮动)
    let bubbleProgress = (CGFloat(frameIndex) / CGFloat(TOTAL_FRAMES))
    let bubbleY = 26.0 + headY + bubbleProgress * 7.0
    let bubbleSize = max(0.8, sin(bubbleProgress * .pi) * 2.2)

    ctx.setFillColor(NSColor.black.cgColor)
    ctx.fillEllipse(in: CGRect(x: 16 + sin(theta) * 0.8, y: bubbleY, width: bubbleSize, height: bubbleSize))

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// MARK: - 3. 丝滑奔跑猫咪 (Cat) 8 帧连贯骨骼动画 (经典 RunCat 极速步态循环)
func drawSmoothCatFrame(frameIndex: Int, isOffline: Bool = false) -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else { img.unlockFocus(); return img }

    ctx.setStrokeColor(NSColor.black.cgColor)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.setLineWidth(1.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if isOffline {
        ctx.fillEllipse(in: CGRect(x: 10, y: 10, width: 15, height: 12))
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

    let theta = (CGFloat(frameIndex) / CGFloat(TOTAL_FRAMES)) * 2.0 * .pi

    // 8 帧连贯步态：
    // 0: 前扑凌空伸展 (Full Stretch)
    // 1: 前爪前探下落
    // 2: 前爪着地缓冲
    // 3: 躯干收缩压缩 (Compression)
    // 4: 弓背蓄力 (Full Curl)
    // 5: 后腿蹬地发动
    // 6: 后腿完全推伸 (Push-off)
    // 7: 凌空过渡准备下一轮前扑

    let spineBob = sin(theta * 2.0) * 1.6 // 一步两起伏
    let spineStretch = cos(theta) * 2.0  // 躯干长度舒展/蜷缩

    let bodyX = 10.0 - spineStretch * 0.5
    let bodyW = 15.0 + spineStretch
    let bodyY = 13.0 + spineBob

    // 躯干
    let body = CGMutablePath()
    body.addEllipse(in: CGRect(x: bodyX, y: bodyY, width: bodyW, height: 9))
    ctx.addPath(body)
    ctx.fillPath()

    // 头部 (随步态轻微起伏)
    let headX = bodyX + bodyW - 3.5
    let headY = bodyY + 3.0 + sin(theta) * 0.8
    let head = CGMutablePath()
    head.addEllipse(in: CGRect(x: headX, y: headY, width: 8.5, height: 8.5))
    ctx.addPath(head)
    ctx.fillPath()

    // 猫耳 (双尖耳)
    let ear1 = CGMutablePath()
    ear1.move(to: CGPoint(x: headX + 3, y: headY + 7))
    ear1.addLine(to: CGPoint(x: headX + 4.5, y: headY + 11.5))
    ear1.addLine(to: CGPoint(x: headX + 6.5, y: headY + 7.5))
    ear1.closeSubpath()
    ctx.addPath(ear1)
    ctx.fillPath()

    let ear2 = CGMutablePath()
    ear2.move(to: CGPoint(x: headX + 6, y: headY + 7))
    ear2.addLine(to: CGPoint(x: headX + 8, y: headY + 10.5))
    ear2.addLine(to: CGPoint(x: headX + 8.5, y: headY + 6))
    ear2.closeSubpath()
    ctx.addPath(ear2)
    ctx.fillPath()

    // 灵动飘扬波动的猫尾
    let tailTheta = theta - 1.0
    let tailTipY = 16.0 + bodyY + sin(tailTheta) * 5.0
    let tail = CGMutablePath()
    tail.move(to: CGPoint(x: bodyX + 1.5, y: bodyY + 3.5))
    tail.addQuadCurve(to: CGPoint(x: bodyX - 4.5, y: tailTipY), control: CGPoint(x: bodyX - 2.0, y: bodyY + 8.0))
    ctx.addPath(tail)
    ctx.strokePath()

    // 4 肢连贯正弦连杆运动
    // 前肢相位
    let frontLegAngle = sin(theta) // 前摆 / 后撑
    let frontFootX = headX + 2.0 + frontLegAngle * 5.0
    let frontFootY = bodyY - 4.0 - max(0, -cos(theta)) * 3.5

    ctx.strokeLineSegments(between: [CGPoint(x: headX + 1.0, y: bodyY + 1.5), CGPoint(x: frontFootX, y: frontFootY)])

    // 后肢相位 (相位差约 120 度)
    let backLegAngle = sin(theta - 2.1)
    let backFootX = bodyX + 3.0 + backLegAngle * 5.5
    let backFootY = bodyY - 4.0 - max(0, -cos(theta - 2.1)) * 3.5

    ctx.strokeLineSegments(between: [CGPoint(x: bodyX + 3.0, y: bodyY + 2.0), CGPoint(x: backFootX, y: backFootY)])

    img.unlockFocus()
    img.isTemplate = true
    return img
}

// 导出 3 套完整的 8 帧高清动画资源
let runners = ["parrot", "whale", "cat"]

for runner in runners {
    for i in 0..<TOTAL_FRAMES {
        let img: NSImage
        switch runner {
        case "parrot": img = drawSmoothParrotFrame(frameIndex: i)
        case "whale":  img = drawSmoothWhaleFrame(frameIndex: i)
        case "cat":    img = drawSmoothCatFrame(frameIndex: i)
        default:       img = drawSmoothParrotFrame(frameIndex: i)
        }
        savePNG(image: img, path: "\(runner)_frame_\(i).png")
    }

    let offlineImg: NSImage
    switch runner {
    case "parrot": offlineImg = drawSmoothParrotFrame(frameIndex: 0, isOffline: true)
    case "whale":  offlineImg = drawSmoothWhaleFrame(frameIndex: 0, isOffline: true)
    case "cat":    offlineImg = drawSmoothCatFrame(frameIndex: 0, isOffline: true)
    default:       offlineImg = drawSmoothParrotFrame(frameIndex: 0, isOffline: true)
    }
    savePNG(image: offlineImg, path: "\(runner)_offline.png")
}

print("Successfully generated ultra-smooth 8-frame animations for Parrot, Whale, Cat.")
