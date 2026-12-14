import SwiftUI
import UIKit

/// 八筒形象（占位版本，主题线程的同名文件会替换它）。
/// Assets 里有 batong_<mood> 图片时直接用图片，没有就用矢量画的八筒。
struct BatongView: View {
    var mood: BatongMood
    var size: CGFloat = 240

    var body: some View {
        if let image = UIImage(named: "batong_\(mood.rawValue)") {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size * 0.85)
        } else {
            VectorBatong(mood: mood)
                .frame(width: 240, height: 204)
                .scaleEffect(size / 240)
                .frame(width: size, height: size * 0.85)
        }
    }
}

private struct VectorBatong: View {
    var mood: BatongMood
    @State private var blink = false
    @State private var breathe = false
    @State private var wag = false

    private let cream = Color(rgb: 0xF4EEE6)
    private let creamShade = Color(rgb: 0xE4DACE)
    private let point = Color(rgb: 0x6E5D55)
    private let eyeBlue = Color(rgb: 0x3F8FC4)

    var body: some View {
        ZStack {
            Ellipse().fill(Color(rgb: 0xB7C29A, opacity: 0.35))
                .frame(width: 210, height: 20).position(x: 125, y: 192)

            // 尾巴
            Capsule().fill(point)
                .frame(width: 26, height: 86)
                .rotationEffect(.degrees(wag ? 18 : 30), anchor: .bottom)
                .position(x: 212, y: 128)

            // 身体（面包坐姿）
            Ellipse()
                .fill(LinearGradient(colors: [cream, creamShade], startPoint: .top, endPoint: .bottom))
                .frame(width: 190, height: 112)
                .scaleEffect(y: breathe ? 1.03 : 1, anchor: .bottom)
                .position(x: 140, y: 136)
            Ellipse().fill(Color(rgb: 0xFBF8F3))
                .frame(width: 104, height: 84).position(x: 92, y: 150)

            // 耳朵
            ear.rotationEffect(.degrees(-14)).position(x: 52, y: 42)
            ear.rotationEffect(.degrees(14)).position(x: 128, y: 42)

            // 头
            Ellipse().fill(cream).frame(width: 124, height: 110).position(x: 90, y: 88)
            Ellipse()
                .fill(RadialGradient(colors: [point.opacity(0.85), point.opacity(0)],
                                     center: .center, startRadius: 4, endRadius: 46))
                .frame(width: 96, height: 84).position(x: 90, y: 98)

            eyes.position(x: 90, y: 90)

            // 鼻子和嘴
            Triangle().fill(Color(rgb: 0x3A2C28))
                .frame(width: 9, height: 6).rotationEffect(.degrees(180)).position(x: 90, y: 106)
            Mouth().stroke(Color(rgb: 0x3A2C28), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                .frame(width: 16, height: 6).position(x: 90, y: 113)

            whiskers.position(x: 90, y: 108)

            // 爪子
            paw.position(x: 72, y: 184)
            paw.position(x: 108, y: 184)

            // 毛线球
            Circle().fill(Color(rgb: 0x5B8FD8)).frame(width: 30, height: 30)
                .overlay(Circle().stroke(Color(rgb: 0x3E6FB5), lineWidth: 1.5).padding(6))
                .position(x: 206, y: 178)

            if mood == .sleep {
                Text("z z").font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.subInk).position(x: 150, y: 30)
            }
            if mood == .happy {
                Text("🐟").font(.system(size: 30)).position(x: 176, y: 40)
                    .offset(y: breathe ? -6 : 0)
            }
        }
        .frame(width: 240, height: 204)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { breathe = true }
            withAnimation(.easeInOut(duration: mood == .play ? 0.5 : 1.2).repeatForever(autoreverses: true)) { wag = true }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64.random(in: 2_500_000_000...5_000_000_000))
                withAnimation(.easeInOut(duration: 0.1)) { blink = true }
                try? await Task.sleep(nanoseconds: 140_000_000)
                withAnimation(.easeInOut(duration: 0.1)) { blink = false }
            }
        }
    }

    private var ear: some View {
        Triangle().fill(point).frame(width: 36, height: 42)
            .overlay(Triangle().fill(Color(rgb: 0xC9AFA6)).frame(width: 16, height: 20).offset(y: 8))
    }

    @ViewBuilder private var eyes: some View {
        HStack(spacing: 26) {
            ForEach(0..<2, id: \.self) { _ in
                if mood == .sleep || mood == .happy {
                    Arc(up: mood == .happy)
                        .stroke(Color(rgb: 0x3A2C28), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .frame(width: 18, height: 8)
                } else {
                    ZStack {
                        Ellipse().fill(eyeBlue).frame(width: 20, height: 22)
                        Ellipse().fill(Color(rgb: 0x1E2430)).frame(width: 7, height: mood == .focus ? 15 : 12)
                        Circle().fill(.white).frame(width: 5, height: 5).offset(x: 3, y: -5)
                    }
                    .scaleEffect(y: blink ? 0.1 : 1)
                }
            }
        }
    }

    private var whiskers: some View {
        Path { p in
            for dy in [-3.0, 3.0] {
                p.move(to: CGPoint(x: 0, y: 6 + dy)); p.addLine(to: CGPoint(x: 34, y: 8))
                p.move(to: CGPoint(x: 120, y: 6 + dy)); p.addLine(to: CGPoint(x: 86, y: 8))
            }
        }
        .stroke(Color.white.opacity(0.9), lineWidth: 1.2)
        .frame(width: 120, height: 16)
    }

    private var paw: some View {
        Ellipse().fill(Color(rgb: 0xFBF8F4)).frame(width: 36, height: 18)
            .overlay(HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule().fill(creamShade).frame(width: 1.5, height: 6)
                }
            })
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.closeSubpath()
        }
    }
}

private struct Mouth: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                           control: CGPoint(x: rect.width * 0.25, y: rect.maxY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                           control: CGPoint(x: rect.width * 0.75, y: rect.maxY))
        }
    }
}

/// 眯眼：up = 开心的 ^，否则是睡觉的 ︶
private struct Arc: Shape {
    var up: Bool
    func path(in rect: CGRect) -> Path {
        Path { p in
            let y0 = up ? rect.maxY : rect.minY
            let yc = up ? rect.minY - rect.height : rect.maxY + rect.height
            p.move(to: CGPoint(x: rect.minX, y: y0))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: y0), control: CGPoint(x: rect.midX, y: yc))
        }
    }
}

#Preview {
    HStack {
        ForEach(BatongMood.allCases, id: \.self) { BatongView(mood: $0, size: 120) }
    }
}
