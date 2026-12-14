import SwiftUI
import UIKit

/// 八筒：照着真猫画的卡通形象（揣手手的猫面包、奶白长毛、浅灰棕重点色脸和耳朵、蓝眼睛）。
///
/// 用法：`BatongView(mood: .play, size: 260)`
///
/// 换图：如果 Assets 里有名为 `batong_<mood>` 的图片（比如 `batong_play`），就显示图片，
/// 并加上简单的呼吸/蹦跳动作；没有图片就用下面代码画的矢量版本。
struct BatongView: View {
    var mood: BatongMood
    var size: CGFloat = 260
    /// 是否画背后的森林场景（绘本森林风）
    var showsScene: Bool = true

    var body: some View {
        Group {
            if let image = UIImage(named: mood.assetName) {
                BatongImageView(image: image, mood: mood)
            } else {
                BatongVectorView(mood: mood, showsScene: showsScene)
            }
        }
        .frame(width: size, height: size * BatongVectorView.canvasSize.height / BatongVectorView.canvasSize.width)
        .accessibilityElement()
        .accessibilityLabel("八筒，\(mood.label)")
    }
}

// MARK: - 图片版（Gemini 出图后用）

private struct BatongImageView: View {
    let image: UIImage
    let mood: BatongMood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathe = 1 + 0.015 * sin(t * 2 * .pi / 3.2)
            let hop = mood == .happy ? -10 * max(0, sin(t * 2 * .pi / 0.9)) : 0
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(x: 1, y: breathe, anchor: .bottom)
                .offset(y: hop)
        }
    }
}

// MARK: - 矢量版

/// 坐标系和网页原型一样：240 x 200，画的时候整体缩放到实际大小。
struct BatongVectorView: View {
    static let canvasSize = CGSize(width: 240, height: 200)

    var mood: BatongMood
    var showsScene: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { gc, size in
                let s = size.width / Self.canvasSize.width
                gc.scaleBy(x: s, y: s)
                BatongPainter(mood: mood, t: t, showsScene: showsScene).draw(in: &gc)
            }
        }
    }
}

// MARK: - 画笔

private struct BatongPainter {
    let mood: BatongMood
    let t: Double
    let showsScene: Bool

    // 颜色
    let furCream = Color(batongHex: 0xFBF5E8)
    let paw = Color(batongHex: 0xF6EEDD)
    let ear = Color(batongHex: 0x8A7563)
    let earInner = Color(batongHex: 0xE8C2B8)
    let tail = Color(batongHex: 0xA3917F)
    let iris = Color(batongHex: 0x4AA3B5)
    let irisRim = Color(batongHex: 0x2C6F80)
    let pupil = Color(batongHex: 0x1F2C45)
    let nose = Color(batongHex: 0x3E302D)
    let bean = Color(batongHex: 0xE9B3AE)
    let leaf = Color(batongHex: 0x8AA64A)

    func draw(in gc: inout GraphicsContext) {
        if showsScene { drawScene(gc) }
        drawRays(gc)

        // 开心时整只猫一起蹦
        var cat = gc
        if mood == .happy {
            cat.translateBy(x: 0, y: -10 * max(0, sin(t * 2 * .pi / 0.9)))
        }

        drawShadow(cat)
        drawTail(cat)
        drawBody(cat)
        if mood == .play { drawSwat(cat) }
        drawHead(cat)
        if mood == .play { drawToy(cat) }
        if mood == .focus { drawYarn(cat) }
        if mood == .sleep { drawZzz(cat) }
        if mood == .happy { drawHearts(cat) }
    }

    // MARK: 时间工具

    /// 0...1 的循环进度
    func phase(_ period: Double, offset: Double = 0) -> Double {
        let x = (t + offset) / period
        return x - floor(x)
    }

    /// 关键帧插值（带缓动），frames 里的时间是 0...1
    func keyframes(_ p: Double, _ frames: [(Double, Double)]) -> Double {
        guard let first = frames.first else { return 0 }
        if p <= first.0 { return first.1 }
        for i in 1..<frames.count {
            let (t0, v0) = frames[i - 1]
            let (t1, v1) = frames[i]
            if p <= t1 {
                let u = t1 == t0 ? 1 : (p - t0) / (t1 - t0)
                let eased = u * u * (3 - 2 * u)
                return v0 + (v1 - v0) * eased
            }
        }
        return frames.last!.1
    }

    func wave(_ period: Double, offset: Double = 0) -> Double {
        sin((t + offset) * 2 * .pi / period)
    }

    // MARK: 形状工具

    func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }

    func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }

    func rotated(_ gc: GraphicsContext, degrees: Double, around p: CGPoint) -> GraphicsContext {
        var g = gc
        g.translateBy(x: p.x, y: p.y)
        g.rotate(by: .degrees(degrees))
        g.translateBy(x: -p.x, y: -p.y)
        return g
    }

    func stroke(_ gc: GraphicsContext, _ path: Path, _ color: Color, _ width: CGFloat) {
        gc.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func heart(_ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: cx, y: cy + s * 0.9))
        p.addCurve(to: CGPoint(x: cx, y: cy - s * 0.3),
                   control1: CGPoint(x: cx - s * 1.4, y: cy), control2: CGPoint(x: cx - s * 0.7, y: cy - s * 1.2))
        p.addCurve(to: CGPoint(x: cx, y: cy + s * 0.9),
                   control1: CGPoint(x: cx + s * 0.7, y: cy - s * 1.2), control2: CGPoint(x: cx + s * 1.4, y: cy))
        return p
    }

    func flower(_ gc: GraphicsContext, _ x: CGFloat, _ y: CGFloat, scale: CGFloat = 1) {
        var g = gc
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        for i in 0..<5 {
            var petal = g
            petal.rotate(by: .degrees(Double(i) * 72))
            petal.fill(ellipse(0, -3.2, 2.4, 3.4), with: .color(Color(batongHex: 0xFFFDF5)))
        }
        g.fill(circle(0, 0, 1.6), with: .color(Color(batongHex: 0xE8C34A)))
    }

    // MARK: 森林场景

    func drawScene(_ gc: GraphicsContext) {
        var g = gc
        let frame = CGRect(x: 0, y: 0, width: 240, height: 200)
        g.clip(to: Path(roundedRect: frame, cornerRadius: 28, style: .continuous))

        // 天空到草地
        g.fill(Path(frame), with: .linearGradient(
            Gradient(colors: [Color(batongHex: 0xF3EFC4), Color(batongHex: 0xC9D9A6), Color(batongHex: 0x9FB97A)]),
            startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: 200)))

        // 远处的树干
        let farTrunk = Color(batongHex: 0xA7B98A, opacity: 0.7)
        for r in [CGRect(x: 14, y: 0, width: 14, height: 190), CGRect(x: 204, y: 0, width: 18, height: 190),
                  CGRect(x: 176, y: 0, width: 8, height: 180), CGRect(x: 44, y: 0, width: 7, height: 180)] {
            g.fill(Path(roundedRect: r, cornerRadius: 5), with: .color(farTrunk))
        }

        // 两边的大树
        let trunk = Color(batongHex: 0x7A6A4F)
        var left = Path()
        left.move(to: CGPoint(x: 0, y: 0)); left.addLine(to: CGPoint(x: 10, y: 0))
        left.addCurve(to: CGPoint(x: 6, y: 200), control1: CGPoint(x: 4, y: 60), control2: CGPoint(x: 16, y: 130))
        left.addLine(to: CGPoint(x: 0, y: 200)); left.closeSubpath()
        g.fill(left, with: .color(trunk))
        var right = Path()
        right.move(to: CGPoint(x: 240, y: 0)); right.addLine(to: CGPoint(x: 228, y: 0))
        right.addCurve(to: CGPoint(x: 234, y: 200), control1: CGPoint(x: 236, y: 60), control2: CGPoint(x: 224, y: 130))
        right.addLine(to: CGPoint(x: 240, y: 200)); right.closeSubpath()
        g.fill(right, with: .color(trunk))

        // 树冠（轻轻晃）
        var leaves = rotated(g, degrees: 0.8 * wave(7), around: CGPoint(x: 120, y: 0))
        for (x, y, r) in [(0.0, -10.0, 34.0), (40, -22, 28), (240, -12, 36), (200, -24, 28)] {
            leaves.fill(circle(x, y, r), with: .color(Color(batongHex: 0x6F9150)))
        }
        for (x, y, r) in [(14.0, -4.0, 20.0), (52, -12, 16), (226, -6, 22), (190, -14, 16)] {
            leaves.fill(circle(x, y, r), with: .color(Color(batongHex: 0x93B265)))
        }
        for (x, y, r) in [(22.0, 2.0, 8.0), (60, -6, 6), (218, 4, 9), (184, -6, 6)] {
            leaves.fill(circle(x, y, r), with: .color(Color(batongHex: 0xBCD389, opacity: 0.9)))
        }
        // 垂下来的藤
        var vines = Path()
        vines.move(to: CGPoint(x: 34, y: 0)); vines.addQuadCurve(to: CGPoint(x: 36, y: 44), control: CGPoint(x: 30, y: 24))
        vines.move(to: CGPoint(x: 48, y: 0)); vines.addQuadCurve(to: CGPoint(x: 46, y: 32), control: CGPoint(x: 52, y: 16))
        vines.move(to: CGPoint(x: 206, y: 0)); vines.addQuadCurve(to: CGPoint(x: 204, y: 40), control: CGPoint(x: 210, y: 20))
        vines.move(to: CGPoint(x: 222, y: 0)); vines.addQuadCurve(to: CGPoint(x: 222, y: 28), control: CGPoint(x: 216, y: 14))
        stroke(leaves, vines, leaf, 2)
        for (i, (x, y)) in [(36.0, 20.0), (34, 34), (48, 16), (206, 22), (204, 36), (222, 14)].enumerated() {
            let l = rotated(leaves, degrees: i % 2 == 0 ? -30 : 30, around: CGPoint(x: x, y: y))
            l.fill(ellipse(x, y, 3.5, 2), with: .color(Color(batongHex: 0xA9C46A)))
        }

        // 苔藓垫
        g.fill(ellipse(122, 190, 118, 22), with: .radialGradient(
            Gradient(colors: [Color(batongHex: 0xB6CC7C), Color(batongHex: 0x6F9150)]),
            center: CGPoint(x: 122, y: 180), startRadius: 0, endRadius: 120))

        // 蕨类
        let fern = Color(batongHex: 0x5E8443)
        var fernL = Path()
        fernL.move(to: CGPoint(x: 18, y: 196)); fernL.addQuadCurve(to: CGPoint(x: 44, y: 152), control: CGPoint(x: 24, y: 166))
        for (x, y) in [(24.0, 186.0), (28, 178), (33, 170), (38, 162)] {
            fernL.move(to: CGPoint(x: x, y: y)); fernL.addLine(to: CGPoint(x: x - 8, y: y - 5))
            fernL.move(to: CGPoint(x: x, y: y)); fernL.addLine(to: CGPoint(x: x + 7, y: y - 6))
        }
        stroke(g, fernL, fern, 1.6)
        var fernR = Path()
        fernR.move(to: CGPoint(x: 226, y: 196)); fernR.addQuadCurve(to: CGPoint(x: 204, y: 154), control: CGPoint(x: 222, y: 168))
        for (x, y) in [(222.0, 184.0), (218, 176), (213, 168)] {
            fernR.move(to: CGPoint(x: x, y: y)); fernR.addLine(to: CGPoint(x: x + 8, y: y - 4))
            fernR.move(to: CGPoint(x: x, y: y)); fernR.addLine(to: CGPoint(x: x - 6, y: y - 6))
        }
        stroke(g, fernR, fern, 1.6)

        // 小白花、小蘑菇
        for (x, y) in [(46.0, 186.0), (58, 192), (176, 192), (190, 186), (30, 176)] {
            flower(g, x, y, scale: 0.8)
        }
        var mush = g
        mush.translateBy(x: 200, y: 178)
        mush.fill(Path(roundedRect: CGRect(x: -1.5, y: 0, width: 3, height: 7), cornerRadius: 1.5),
                  with: .color(Color(batongHex: 0xF3EAD6)))
        var cap = Path()
        cap.move(to: CGPoint(x: -7, y: 1)); cap.addQuadCurve(to: CGPoint(x: 7, y: 1), control: CGPoint(x: 0, y: -9)); cap.closeSubpath()
        mush.fill(cap, with: .color(StorybookTheme.warm))
        mush.fill(circle(-2, -2, 1), with: .color(.white))

        // 飘着的光点
        for (i, (x, y)) in [(30.0, 120.0), (70, 60), (180, 90), (210, 140), (150, 30), (100, 20), (50, 150), (196, 50)].enumerated() {
            let p = phase(6, offset: Double(i) * 0.7)
            let alpha = p < 0.3 ? p / 0.3 * 0.9 : 0.9 * (1 - (p - 0.3) / 0.7)
            g.fill(circle(x + 6 * p, y + 6 - 24 * p, i % 3 == 0 ? 2.4 : 1.6),
                   with: .color(Color(batongHex: 0xFFF8C8, opacity: alpha)))
        }

        // 四周轻微压暗一点，让八筒更突出
        g.fill(Path(frame), with: .radialGradient(
            Gradient(colors: [.clear, .clear, Color(batongHex: 0xFBF7EA, opacity: 0.55)]),
            center: CGPoint(x: 120, y: 110), startRadius: 0, endRadius: 150))
    }

    func drawRays(_ gc: GraphicsContext) {
        let pulse = 0.45 + 0.2 * wave(6)
        let glow = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [Color(batongHex: 0xFFF3B8, opacity: 0.9), Color(batongHex: 0xFFF3B8, opacity: 0)]),
            startPoint: CGPoint(x: 120, y: 0), endPoint: CGPoint(x: 120, y: 190))
        var g = gc
        g.opacity = pulse
        var r1 = Path()
        r1.move(to: CGPoint(x: 70, y: 0)); r1.addLine(to: CGPoint(x: 110, y: 0))
        r1.addLine(to: CGPoint(x: 160, y: 190)); r1.addLine(to: CGPoint(x: 60, y: 190)); r1.closeSubpath()
        g.fill(r1, with: glow)
        g.opacity = pulse * 0.6
        var r2 = Path()
        r2.move(to: CGPoint(x: 140, y: 0)); r2.addLine(to: CGPoint(x: 160, y: 0))
        r2.addLine(to: CGPoint(x: 230, y: 190)); r2.addLine(to: CGPoint(x: 180, y: 190)); r2.closeSubpath()
        g.fill(r2, with: glow)
    }

    // MARK: 身体

    func drawShadow(_ gc: GraphicsContext) {
        gc.fill(ellipse(122, 186, 92, 9), with: .color(Color(batongHex: 0x3E5A2A, opacity: 0.3)))
    }

    func drawTail(_ gc: GraphicsContext) {
        let angle: Double
        switch mood {
        case .happy: angle = 10 * wave(0.45)
        case .sleep: angle = 0
        case .focus, .play:
            let p = phase(mood == .play ? 2.4 : 4)
            angle = keyframes(p, [(0, 0), (0.7, 0), (0.78, -14), (0.86, 4), (1, 0)])
        case .idle: angle = -4 + 4 * wave(3)
        }
        let g = rotated(gc, degrees: angle, around: CGPoint(x: 196, y: 160))
        var p = Path()
        p.move(to: CGPoint(x: 196, y: 160))
        p.addCurve(to: CGPoint(x: 214, y: 104), control1: CGPoint(x: 226, y: 150), control2: CGPoint(x: 232, y: 120))
        stroke(g, p, tail, 18)
    }

    func drawBody(_ gc: GraphicsContext) {
        // 呼吸：以底部为基准轻微拉伸；玩的时候屁股扭一扭
        let breathePeriod = mood == .sleep ? 5.0 : 3.2
        let breathe = 1 + 0.03 * (0.5 + 0.5 * wave(breathePeriod))
        var g = gc
        if mood == .play {
            let p = phase(2.4)
            g.translateBy(x: keyframes(p, [(0, 0), (0.26, 0), (0.3, -1.5), (0.33, 1.5), (0.36, -1), (0.4, 0), (1, 0)]), y: 0)
        }
        g.translateBy(x: 132, y: 186)
        g.scaleBy(x: 1 + (breathe - 1) / 2, y: breathe)
        g.translateBy(x: -132, y: -186)

        // 面包身体
        g.fill(ellipse(132, 132, 88, 54), with: .linearGradient(
            Gradient(colors: [Color(batongHex: 0xFBF3E1), Color(batongHex: 0xEFE4CF), Color(batongHex: 0xCBBCA6)]),
            startPoint: CGPoint(x: 60, y: 80), endPoint: CGPoint(x: 220, y: 186)))
        // 背上的轮廓光
        var rim = Path()
        rim.move(to: CGPoint(x: 120, y: 84))
        rim.addCurve(to: CGPoint(x: 218, y: 136), control1: CGPoint(x: 170, y: 74), control2: CGPoint(x: 214, y: 96))
        stroke(g, rim, Color(batongHex: 0xFFFBE8, opacity: 0.8), 4)
        // 背上的毛发笔触
        var fur = Path()
        for (x, y, dx, dy) in [(156.0, 94.0, 9.0, 9.0), (176, 100, 8, 10), (194, 114, 5, 11), (168, 124, 5, 10), (188, 140, 3, 10), (150, 110, 6, 9)] {
            fur.move(to: CGPoint(x: x, y: y))
            fur.addQuadCurve(to: CGPoint(x: x + dx, y: y + dy), control: CGPoint(x: x + dx * 0.7, y: y + dy * 0.3))
        }
        stroke(g, fur, Color(batongHex: 0xB9A891, opacity: 0.7), 1.4)
        var furLight = Path()
        for (x, y, dx, dy) in [(164.0, 104.0, 6.0, 9.0), (182, 118, 4, 10), (200, 132, 2, 9)] {
            furLight.move(to: CGPoint(x: x, y: y))
            furLight.addQuadCurve(to: CGPoint(x: x + dx, y: y + dy), control: CGPoint(x: x + dx * 0.8, y: y + dy * 0.4))
        }
        stroke(g, furLight, Color(batongHex: 0xFFFAF0, opacity: 0.9), 1.8)

        // 胸前奶白毛 + 头下面的淡阴影
        g.fill(ellipse(104, 150, 50, 34), with: .color(furCream))
        var shade = g
        shade.addFilter(.blur(radius: 2.2))
        shade.fill(ellipse(104, 134, 40, 8), with: .color(Color(batongHex: 0xA8977F, opacity: 0.14)))

        // 爪爪（玩的时候右爪抬起来，单独画）
        let toe = Color(batongHex: 0xD9CCB5)
        g.fill(ellipse(88, 178, 15, 9), with: .color(paw))
        var toes = Path()
        for x in [82.0, 88, 94] { toes.move(to: CGPoint(x: x, y: 178)); toes.addLine(to: CGPoint(x: x, y: 182)) }
        if mood != .play {
            g.fill(ellipse(116, 178, 15, 9), with: .color(paw))
            for x in [110.0, 116, 122] { toes.move(to: CGPoint(x: x, y: 178)); toes.addLine(to: CGPoint(x: x, y: 182)) }
        }
        stroke(g, toes, toe, 1.4)
    }

    // MARK: 头

    func drawHead(_ gc: GraphicsContext) {
        var g = gc
        let pivot = CGPoint(x: 104, y: 130)
        switch mood {
        case .play:
            let p = phase(2.4)
            g = rotated(g, degrees: keyframes(p, [(0, 4), (0.3, 4), (0.38, 6), (0.5, -2), (0.86, 4), (1, 4)]), around: pivot)
            g.translateBy(x: 0, y: keyframes(p, [(0, 0), (0.3, 0), (0.38, 2), (0.5, -2), (0.86, 0), (1, 0)]))
        case .focus:
            g = rotated(g, degrees: 0.5 + 1.5 * wave(4), around: pivot)
        case .sleep:
            let n = 0.5 - 0.5 * cos(t * 2 * .pi / 5)
            g.translateBy(x: 0, y: 5 * n)
            g = rotated(g, degrees: -3 * n, around: pivot)
        default:
            break
        }

        // 耳朵
        let earDroop = mood == .sleep ? -4 * (0.5 - 0.5 * cos(t * 2 * .pi / 5)) : 0
        for (outer, inner, base) in [
            ([CGPoint(x: 58, y: 72), CGPoint(x: 52, y: 26), CGPoint(x: 90, y: 50)],
             [CGPoint(x: 62, y: 64), CGPoint(x: 59, y: 38), CGPoint(x: 80, y: 52)], CGPoint(x: 70, y: 66)),
            ([CGPoint(x: 150, y: 72), CGPoint(x: 156, y: 26), CGPoint(x: 118, y: 50)],
             [CGPoint(x: 146, y: 64), CGPoint(x: 149, y: 38), CGPoint(x: 128, y: 52)], CGPoint(x: 138, y: 66)),
        ] {
            let e = rotated(g, degrees: earDroop, around: base)
            var o = Path(); o.addLines(outer); o.closeSubpath()
            var i = Path(); i.addLines(inner); i.closeSubpath()
            e.fill(o, with: .color(ear))
            e.fill(i, with: .color(earInner))
        }

        // 脸 + 浅色重点色面罩（边缘慢慢化开，不要一坨深色）
        g.fill(ellipse(104, 88, 56, 46), with: .color(furCream))
        g.fill(ellipse(104, 96, 44, 38), with: .radialGradient(
            Gradient(stops: [
                .init(color: Color(batongHex: 0xA8958F, opacity: 0.75), location: 0),
                .init(color: Color(batongHex: 0xC2B3AD, opacity: 0.45), location: 0.6),
                .init(color: Color(batongHex: 0xEBE5DF, opacity: 0), location: 1),
            ]),
            center: CGPoint(x: 104, y: 100), startRadius: 0, endRadius: 42))
        // 脸上的毛发笔触
        var faceFur = Path()
        faceFur.move(to: CGPoint(x: 70, y: 60)); faceFur.addQuadCurve(to: CGPoint(x: 82, y: 58), control: CGPoint(x: 76, y: 56))
        faceFur.move(to: CGPoint(x: 120, y: 56)); faceFur.addQuadCurve(to: CGPoint(x: 134, y: 60), control: CGPoint(x: 128, y: 54))
        stroke(g, faceFur, Color(batongHex: 0xFFFAF0), 1.8)

        drawEyes(g)

        // 鼻子、嘴
        var noseP = Path(); noseP.addLines([CGPoint(x: 99, y: 102), CGPoint(x: 109, y: 102), CGPoint(x: 104, y: 107.5)]); noseP.closeSubpath()
        g.fill(noseP, with: .color(nose))
        var mouth = Path()
        mouth.move(to: CGPoint(x: 104, y: 108)); mouth.addQuadCurve(to: CGPoint(x: 94, y: 111), control: CGPoint(x: 100, y: 114))
        mouth.move(to: CGPoint(x: 104, y: 108)); mouth.addQuadCurve(to: CGPoint(x: 114, y: 111), control: CGPoint(x: 108, y: 114))
        stroke(g, mouth, nose, 2)

        if mood == .happy {
            g.fill(ellipse(72, 104, 7, 4), with: .color(Color(batongHex: 0xE9A9A2, opacity: 0.8)))
            g.fill(ellipse(136, 104, 7, 4), with: .color(Color(batongHex: 0xE9A9A2, opacity: 0.8)))
        }

        // 胡子
        var whiskers = Path()
        for (a, b) in [((80.0, 106.0), (44.0, 100.0)), ((80, 110), (44, 112)), ((128, 106), (164, 100)), ((128, 110), (164, 112))] {
            whiskers.move(to: CGPoint(x: a.0, y: a.1)); whiskers.addLine(to: CGPoint(x: b.0, y: b.1))
        }
        stroke(g, whiskers, Color.white.opacity(0.9), 1.3)

        // 耳边的小白花和藤
        var vine = Path()
        vine.move(to: CGPoint(x: 64, y: 50)); vine.addQuadCurve(to: CGPoint(x: 62, y: 72), control: CGPoint(x: 58, y: 60))
        vine.move(to: CGPoint(x: 140, y: 46)); vine.addQuadCurve(to: CGPoint(x: 144, y: 70), control: CGPoint(x: 148, y: 56))
        stroke(g, vine, leaf, 2)
        for (x, y) in [(70.0, 46.0), (60, 58), (146, 42), (136, 54), (152, 60)] {
            flower(g, x, y)
        }
    }

    func drawEyes(_ g: GraphicsContext) {
        switch mood {
        case .sleep:
            var p = Path()
            p.move(to: CGPoint(x: 78, y: 90)); p.addQuadCurve(to: CGPoint(x: 94, y: 90), control: CGPoint(x: 86, y: 96))
            p.move(to: CGPoint(x: 114, y: 90)); p.addQuadCurve(to: CGPoint(x: 130, y: 90), control: CGPoint(x: 122, y: 96))
            stroke(g, p, nose, 3)
        case .happy:
            var p = Path()
            p.move(to: CGPoint(x: 78, y: 92)); p.addQuadCurve(to: CGPoint(x: 94, y: 92), control: CGPoint(x: 86, y: 82))
            p.move(to: CGPoint(x: 114, y: 92)); p.addQuadCurve(to: CGPoint(x: 130, y: 92), control: CGPoint(x: 122, y: 82))
            stroke(g, p, nose, 3.2)
        default:
            // 每 5 秒眨一次眼
            let bp = phase(5)
            let blink = bp > 0.94 && bp < 1 ? max(0.1, abs(bp - 0.97) / 0.03) : 1
            // 瞳孔：专注时略往右看，玩的时候放大、往右上看
            var dx: CGFloat = 0, dy: CGFloat = 1, sx: CGFloat = 1, sy: CGFloat = 1
            switch mood {
            case .focus:
                dx = 0.5 + 1.5 * (0.5 + 0.5 * wave(4)); sx = 0.85
            case .play:
                let k = 0.5 + 0.5 * wave(2.4)
                dx = 2 + 0.5 * k; dy = -1.5 - k; sx = 1.7 + 0.2 * k; sy = 1.1 + 0.1 * k
            default: break
            }
            for (cx, cy) in [(86.0, 88.0), (122, 88)] {
                var e = g
                e.translateBy(x: cx, y: cy)
                e.scaleBy(x: 1, y: blink)
                e.translateBy(x: -cx, y: -cy)
                e.fill(ellipse(cx, cy, 9, 9.5), with: .color(iris))
                e.stroke(ellipse(cx, cy, 9, 9.5), with: .color(irisRim), lineWidth: 1.2)
                e.fill(ellipse(cx + dx, cy + dy, 3.2 * sx, 6 * sy), with: .color(pupil))
                e.fill(circle(cx + 3, cy - 3.5, 2.4), with: .color(.white))
            }
        }
    }

    // MARK: 抓逗猫棒

    func drawSwat(_ gc: GraphicsContext) {
        let p = phase(2.4)
        let times = [0, 0.30, 0.38, 0.48, 0.56, 0.68, 0.86, 1]
        let dx = keyframes(p, Array(zip(times, [-57, -57, -60, 2, 0, -2, -57, -57])))
        let dy = keyframes(p, Array(zip(times, [120, 120, 124, -3, 0, 2, 120, 120])))
        let rot = keyframes(p, Array(zip(times, [0, 0, 0, -3, 1, -2, 0, 0])))

        var g = gc
        g.clip(to: Path(CGRect(x: -40, y: -60, width: 320, height: 248)))   // 爪子收回时腿藏到地面下
        g.translateBy(x: dx, y: dy)
        g = rotated(g, degrees: rot, around: CGPoint(x: 140, y: 120))

        var leg = Path()
        leg.move(to: CGPoint(x: 100, y: 240))
        leg.addCurve(to: CGPoint(x: 172, y: 62), control1: CGPoint(x: 120, y: 160), control2: CGPoint(x: 150, y: 100))
        stroke(g, leg, paw, 19)
        g.fill(circle(173, 58, 13), with: .color(paw))
        g.fill(ellipse(173, 62, 5.5, 4.5), with: .color(bean))
        for (x, y) in [(165.0, 54.0), (170, 50), (176, 50), (181, 54)] {
            g.fill(circle(x, y, 2.4), with: .color(bean))
        }
    }

    func drawToy(_ gc: GraphicsContext) {
        let p = phase(2.4)
        let angle = keyframes(p, [(0, 2), (0.2, -2), (0.46, 0), (0.54, -16), (0.66, 10), (0.78, -6), (0.9, 3), (1, 2)])
        let g = rotated(gc, degrees: angle, around: CGPoint(x: 178, y: -14))
        var string = Path()
        string.move(to: CGPoint(x: 178, y: -14)); string.addLine(to: CGPoint(x: 178, y: 32))
        g.stroke(string, with: .color(Color(batongHex: 0x8A7A6A)), lineWidth: 1.4)
        g.fill(circle(178, 40, 10), with: .radialGradient(
            Gradient(colors: [.white, Color(batongHex: 0xE9E1D6)]),
            center: CGPoint(x: 174, y: 36), startRadius: 0, endRadius: 13))
        var fluff = Path()
        for (a, b) in [((170.0, 34.0), (167.0, 32.0)), ((186, 34), (189, 32)), ((168, 42), (164, 42)),
                       ((188, 42), (192, 42)), ((172, 49), (170, 52)), ((184, 49), (186, 52))] {
            fluff.move(to: CGPoint(x: a.0, y: a.1)); fluff.addLine(to: CGPoint(x: b.0, y: b.1))
        }
        stroke(g, fluff, Color(batongHex: 0xD8CFC4), 1.4)
    }

    // MARK: 其他状态的小道具

    func drawYarn(_ gc: GraphicsContext) {
        let k = 0.5 - 0.5 * cos(t * 2 * .pi / 4)
        var g = gc
        g.translateBy(x: -10 * k, y: 0)
        g = rotated(g, degrees: -120 * k, around: CGPoint(x: 200, y: 176))
        g.fill(circle(200, 176, 12), with: .color(Color(batongHex: 0x5B8FD6)))
        var lines = Path()
        lines.move(to: CGPoint(x: 190, y: 170)); lines.addQuadCurve(to: CGPoint(x: 210, y: 170), control: CGPoint(x: 200, y: 174))
        lines.move(to: CGPoint(x: 189, y: 178)); lines.addQuadCurve(to: CGPoint(x: 211, y: 176), control: CGPoint(x: 200, y: 182))
        lines.move(to: CGPoint(x: 194, y: 186)); lines.addQuadCurve(to: CGPoint(x: 208, y: 168), control: CGPoint(x: 202, y: 176))
        g.stroke(lines, with: .color(Color(batongHex: 0x2F5FA8)), lineWidth: 1.5)
    }

    func drawZzz(_ gc: GraphicsContext) {
        for (i, (x, y, size)) in [(160.0, 46.0, 16.0), (172, 32, 20), (186, 16, 24)].enumerated() {
            let p = phase(3, offset: -Double(i) * 0.6)
            let alpha = p < 0.3 ? p / 0.3 : 1 - (p - 0.3) / 0.7
            var g = gc
            g.opacity = alpha
            g.draw(Text(i == 2 ? "Z" : "z").font(.system(size: size, weight: .bold, design: .rounded))
                    .foregroundColor(Color(batongHex: 0x7D6D68)),
                   at: CGPoint(x: x + 8 * p, y: y + 6 - 16 * p))
        }
    }

    func drawHearts(_ gc: GraphicsContext) {
        for (i, (x, y, s)) in [(176.0, 52.0, 9.0), (40, 42, 6.5), (196, 82, 5)].enumerated() {
            let p = phase(1.8, offset: -Double(i) * 0.5)
            let alpha = p < 0.3 ? p / 0.3 : 1 - (p - 0.3) / 0.7
            let scale = p < 0.3 ? 0.5 + p / 0.3 * 0.5 : 1
            var g = gc
            g.opacity = alpha
            g.fill(heart(x, y + 8 - 26 * p, s * scale), with: .color(Color(batongHex: 0xE07A73)))
        }
    }
}

// MARK: - 预览

#Preview("八筒的五种状态") {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160))], spacing: 16) {
            ForEach(BatongMood.allCases) { mood in
                VStack {
                    BatongView(mood: mood, size: 170)
                    Text(mood.label).font(.caption).foregroundStyle(StorybookTheme.inkSoft)
                }
                .storybookCard()
            }
        }
        .padding()
    }
    .background(StorybookTheme.pageBackground)
}
