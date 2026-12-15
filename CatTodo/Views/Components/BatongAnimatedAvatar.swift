import SwiftUI

enum BatongVisualState {
    case supervising
    case welding
    case shortBreak
    case longBreak
}

struct BatongAnimatedAvatar: View {
    let state: BatongVisualState
    let size: CGFloat

    var body: some View {
        ZStack {
            switch state {
            case .welding:
                weldingView
            case .shortBreak:
                restingView(imageName: "batong_short_break")
            case .longBreak:
                restingView(imageName: "batong_resting")
            case .supervising:
                Image("batong_avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white, lineWidth: size > 100 ? 4.5 : 2.5))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
    }

    // MARK: - Live Electric Arc Welding Animation (Flickering Flash + Flying Sparks)
    private var weldingView: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            // Realistic rapid irregular welding arc flicker
            let flickerRaw = 0.5
                + 0.25 * sin(t * 29.0)
                + 0.15 * sin(t * 47.0 + 1.3)
                + 0.10 * cos(t * 73.0)
            let arcIntensity = max(0.12, min(1.0, flickerRaw))
            let flareBoost = sin(t * 11.0) > 0.55 ? 1.0 : 0.45
            let combinedGlow = arcIntensity * flareBoost

            ZStack {
                Image("batong_welding")
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    // Subtle warm-blue electric brightness flicker on the whole scene
                    .brightness(combinedGlow * 0.09)
                    .offset(
                        x: CGFloat(sin(t * 42.0)) * (size * 0.003),
                        y: CGFloat(cos(t * 37.0)) * (size * 0.003)
                    )

                // Ambient cyan-white arc flash illuminating the helmet & desk
                RadialGradient(
                    colors: [
                        Color.white.opacity(0.95 * combinedGlow),
                        Color(hex: "7CE8FF").opacity(0.75 * combinedGlow),
                        Color(hex: "3B9EFF").opacity(0.28 * combinedGlow),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.58, y: 0.74),
                    startRadius: 1,
                    endRadius: size * (0.22 + 0.16 * combinedGlow)
                )
                .blendMode(.screen)

                // Crisp white-hot core star at torch tip
                Circle()
                    .fill(Color.white)
                    .frame(
                        width: size * (0.05 + 0.06 * combinedGlow),
                        height: size * (0.05 + 0.06 * combinedGlow)
                    )
                    .blur(radius: 2.5)
                    .position(x: size * 0.58, y: size * 0.74)
                    .opacity(0.55 + 0.45 * combinedGlow)

                // Flying golden-orange welding sparks
                Canvas { ctx, canvasSize in
                    let origin = CGPoint(x: canvasSize.width * 0.58, y: canvasSize.height * 0.74)
                    let sparkCount = 12
                    for i in 0..<sparkCount {
                        let seed = Double(i) * 1.6180339
                        let period = 0.55 + (seed.truncatingRemainder(dividingBy: 0.45))
                        let progress = ((t + seed) / period).truncatingRemainder(dividingBy: 1.0)
                        // Spray angle mostly upward & sideways (-160 deg to -15 deg)
                        let angle = -Double.pi * (0.08 + 0.84 * ((seed * 3.1).truncatingRemainder(dividingBy: 1.0)))
                        let speed = canvasSize.width * (0.22 + 0.24 * ((seed * 2.3).truncatingRemainder(dividingBy: 1.0)))
                        let gravity = canvasSize.height * 0.26

                        let dx = cos(angle) * speed * progress
                        let dy = sin(angle) * speed * progress + gravity * progress * progress
                        let pt = CGPoint(x: origin.x + dx, y: origin.y + dy)

                        let prevP = max(0, progress - 0.11)
                        let pdx = cos(angle) * speed * prevP
                        let pdy = sin(angle) * speed * prevP + gravity * prevP * prevP
                        let prevPt = CGPoint(x: origin.x + pdx, y: origin.y + pdy)

                        var path = Path()
                        path.move(to: prevPt)
                        path.addLine(to: pt)

                        let alpha = (1.0 - progress) * (0.65 + 0.35 * arcIntensity)
                        let sparkColor = (i % 3 == 0)
                            ? Color(hex: "FFF6C4").opacity(alpha)
                            : Color(hex: "FF9B30").opacity(alpha)

                        ctx.stroke(
                            path,
                            with: .color(sparkColor),
                            style: StrokeStyle(lineWidth: max(1.3, canvasSize.width * 0.012 * (1.0 - progress * 0.5)), lineCap: .round)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Cozy Resting Nap Animation (Gentle Breathing + Floating Zzz)
    private func restingView(imageName: String) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let breath = 1.0 + 0.022 * sin(t * 1.6)

            ZStack {
                Image(imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .scaleEffect(breath)

                if size >= 80 {
                    ForEach(0..<3, id: \.self) { idx in
                        let phase = ((t * 0.45) + Double(idx) * 0.33).truncatingRemainder(dividingBy: 1.0)
                        let yOffset = -phase * size * 0.28
                        let xOffset = sin(phase * .pi * 2.0 + Double(idx)) * (size * 0.03)
                        let opacity = sin(phase * .pi)

                        Text(idx == 0 ? "Z" : "z")
                            .font(.system(size: size * (0.08 + 0.02 * Double(idx)), weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                            .position(x: size * 0.72 + xOffset, y: size * 0.36 + yOffset)
                            .opacity(opacity)
                    }
                }
            }
        }
    }
}
