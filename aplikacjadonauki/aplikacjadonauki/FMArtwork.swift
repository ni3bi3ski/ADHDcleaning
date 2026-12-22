import SwiftUI

struct FMThemeBackdrop: View {
    let accent: Color
    var showsPixels = true

    var body: some View {
        ZStack {
            LinearGradient(colors: [FMTheme.background, accent.opacity(0.08), FMTheme.background], startPoint: .topLeading, endPoint: .bottomTrailing)
            if showsPixels {
                Canvas { context, size in
                    let step: CGFloat = 28
                    let columns = Int(size.width / step) + 1
                    let rows = Int(size.height / step) + 1
                    for row in 0..<rows {
                        for column in 0..<columns {
                            guard (row * 7 + column * 11) % 9 == 0 else { continue }
                            let rect = CGRect(x: CGFloat(column) * step, y: CGFloat(row) * step, width: 3, height: 3)
                            context.fill(Path(rect), with: .color(accent.opacity(row % 2 == 0 ? 0.12 : 0.06)))
                        }
                    }
                    var hill = Path()
                    hill.move(to: CGPoint(x: 0, y: size.height * 0.82))
                    hill.addLine(to: CGPoint(x: size.width * 0.22, y: size.height * 0.70))
                    hill.addLine(to: CGPoint(x: size.width * 0.48, y: size.height * 0.80))
                    hill.addLine(to: CGPoint(x: size.width * 0.76, y: size.height * 0.66))
                    hill.addLine(to: CGPoint(x: size.width, y: size.height * 0.78))
                    hill.addLine(to: CGPoint(x: size.width, y: size.height))
                    hill.addLine(to: CGPoint(x: 0, y: size.height))
                    hill.closeSubpath()
                    context.fill(hill, with: .color(accent.opacity(0.055)))
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct FMPixelAvatar: View {
    let level: Int
    let accent: Color
    var size: CGFloat = 88

    var body: some View {
        Canvas { context, canvasSize in
            let unit = min(canvasSize.width, canvasSize.height) / 16
            let originX = (canvasSize.width - unit * 10) / 2
            let originY = (canvasSize.height - unit * 12) / 2

            func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
                CGRect(x: originX + x * unit, y: originY + y * unit, width: width * unit, height: height * unit)
            }

            context.fill(Path(rect(2, 1, 6, 2)), with: .color(accent.opacity(0.22)))
            context.fill(Path(rect(3, 3, 4, 3)), with: .color(Color(red: 0.95, green: 0.77, blue: 0.62)))
            context.fill(Path(rect(3, 2, 4, 1)), with: .color(Color(red: 0.28, green: 0.18, blue: 0.12)))
            context.fill(Path(rect(4, 4, 1, 1)), with: .color(.black))
            context.fill(Path(rect(6, 4, 1, 1)), with: .color(.black))
            context.fill(Path(rect(2, 6, 6, 4)), with: .color(accent))
            context.fill(Path(rect(1, 7, 1, 2)), with: .color(Color(red: 0.95, green: 0.77, blue: 0.62)))
            context.fill(Path(rect(8, 7, 1, 2)), with: .color(Color(red: 0.95, green: 0.77, blue: 0.62)))
            context.fill(Path(rect(3, 10, 2, 3)), with: .color(Color(red: 0.20, green: 0.22, blue: 0.32)))
            context.fill(Path(rect(5, 10, 2, 3)), with: .color(Color(red: 0.20, green: 0.22, blue: 0.32)))
            context.fill(Path(rect(3, 13, 2, 1)), with: .color(.black.opacity(0.75)))
            context.fill(Path(rect(5, 13, 2, 1)), with: .color(.black.opacity(0.75)))
            context.fill(Path(rect(7, 6, 2, 1)), with: .color(Color(red: 0.86, green: 0.68, blue: 0.28)))
            context.fill(Path(rect(1, 0, 2, 1)), with: .color(accent.opacity(0.55)))
        }
        .frame(width: size, height: size)
        .background(RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous).fill(accent.opacity(0.10)))
        .overlay(alignment: .bottomTrailing) {
            Text("\(level)")
                .font(FMFont.captionStrong())
                .foregroundStyle(Color.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(accent.gradient))
                .padding(6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Avatar bohatera, poziom \(level)")
    }
}

enum FMEmptyArtKind { case emptyChest, brokenMap, trophy }

struct FMEmptyIllustration: View {
    let kind: FMEmptyArtKind
    let accent: Color

    var body: some View {
        Canvas { context, size in
            context.fill(Path(ellipseIn: CGRect(x: size.width * 0.18, y: size.height * 0.76, width: size.width * 0.64, height: size.height * 0.13)), with: .color(accent.opacity(0.12)))
            switch kind {
            case .emptyChest: drawChest(context: &context, size: size, accent: accent)
            case .brokenMap: drawMap(context: &context, size: size, accent: accent)
            case .trophy: drawTrophy(context: &context, size: size, accent: accent)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawChest(context: inout GraphicsContext, size: CGSize, accent: Color) {
        let w = size.width, h = size.height
        context.fill(Path(roundedRect: CGRect(x: w * 0.28, y: h * 0.44, width: w * 0.44, height: h * 0.30), cornerRadius: 8), with: .color(Color(red: 0.36, green: 0.21, blue: 0.12)))
        context.fill(Path(roundedRect: CGRect(x: w * 0.25, y: h * 0.36, width: w * 0.50, height: h * 0.15), cornerRadius: 10), with: .color(Color(red: 0.45, green: 0.27, blue: 0.15)))
        context.fill(Path(CGRect(x: w * 0.47, y: h * 0.42, width: w * 0.06, height: h * 0.32)), with: .color(accent))
        context.fill(Path(roundedRect: CGRect(x: w * 0.44, y: h * 0.50, width: w * 0.12, height: h * 0.14), cornerRadius: 4), with: .color(Color(red: 0.92, green: 0.72, blue: 0.30)))
        for index in 0..<4 {
            context.fill(Path(CGRect(x: w * (0.20 + CGFloat(index) * 0.16), y: h * (0.24 + CGFloat(index % 2) * 0.08), width: 5, height: 5)), with: .color(accent.opacity(0.55)))
        }
    }

    private func drawMap(context: inout GraphicsContext, size: CGSize, accent: Color) {
        let w = size.width, h = size.height
        context.fill(Path(roundedRect: CGRect(x: w * 0.20, y: h * 0.30, width: w * 0.60, height: h * 0.42), cornerRadius: 5), with: .color(Color(red: 0.91, green: 0.82, blue: 0.62)))
        var fold = Path()
        fold.move(to: CGPoint(x: w * 0.50, y: h * 0.30))
        fold.addLine(to: CGPoint(x: w * 0.45, y: h * 0.72))
        context.stroke(fold, with: .color(Color(red: 0.65, green: 0.52, blue: 0.36)), lineWidth: 2)
        var crack = Path()
        crack.move(to: CGPoint(x: w * 0.46, y: h * 0.36))
        crack.addLine(to: CGPoint(x: w * 0.54, y: h * 0.48))
        crack.addLine(to: CGPoint(x: w * 0.48, y: h * 0.56))
        crack.addLine(to: CGPoint(x: w * 0.56, y: h * 0.66))
        context.stroke(crack, with: .color(.red.opacity(0.75)), lineWidth: 3)
        context.fill(Path(ellipseIn: CGRect(x: w * 0.69, y: h * 0.24, width: 14, height: 14)), with: .color(accent.opacity(0.85)))
    }

    private func drawTrophy(context: inout GraphicsContext, size: CGSize, accent: Color) {
        let w = size.width, h = size.height
        context.fill(Path(roundedRect: CGRect(x: w * 0.38, y: h * 0.26, width: w * 0.24, height: h * 0.28), cornerRadius: 10), with: .color(accent))
        context.fill(Path(CGRect(x: w * 0.47, y: h * 0.54, width: w * 0.06, height: h * 0.14)), with: .color(accent.opacity(0.82)))
        context.fill(Path(roundedRect: CGRect(x: w * 0.38, y: h * 0.68, width: w * 0.24, height: h * 0.07), cornerRadius: 4), with: .color(accent.opacity(0.72)))
    }
}

struct FMRarityGlyph: View {
    let rarity: FMRarity
    var size: CGFloat = 20

    var body: some View {
        Canvas { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize)
            switch rarity {
            case .common:
                context.fill(Path(ellipseIn: rect.insetBy(dx: 3, dy: 3)), with: .color(rarity.color))
            case .rare:
                var path = Path()
                path.move(to: CGPoint(x: canvasSize.width / 2, y: 1))
                path.addLine(to: CGPoint(x: canvasSize.width - 1, y: canvasSize.height / 2))
                path.addLine(to: CGPoint(x: canvasSize.width / 2, y: canvasSize.height - 1))
                path.addLine(to: CGPoint(x: 1, y: canvasSize.height / 2))
                path.closeSubpath()
                context.fill(path, with: .color(rarity.color))
            case .epic:
                var path = Path()
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let outer = canvasSize.width / 2
                let inner = outer * 0.45
                for index in 0..<10 {
                    let radius = index.isMultiple(of: 2) ? outer : inner
                    let angle = Double(index) * Double.pi / 5 - Double.pi / 2
                    let point = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
                    index == 0 ? path.move(to: point) : path.addLine(to: point)
                }
                path.closeSubpath()
                context.fill(path, with: .color(rarity.color))
            case .legendary:
                var path = Path()
                path.move(to: CGPoint(x: 2, y: canvasSize.height * 0.72))
                path.addLine(to: CGPoint(x: canvasSize.width * 0.22, y: canvasSize.height * 0.28))
                path.addLine(to: CGPoint(x: canvasSize.width * 0.50, y: canvasSize.height * 0.62))
                path.addLine(to: CGPoint(x: canvasSize.width * 0.78, y: canvasSize.height * 0.20))
                path.addLine(to: CGPoint(x: canvasSize.width - 2, y: canvasSize.height * 0.72))
                path.closeSubpath()
                context.fill(path, with: .color(rarity.color))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct FMShopAwning: View {
    let tint: Color

    var body: some View {
        Canvas { context, size in
            context.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 5), with: .color(tint.opacity(0.20)))
            let stripeWidth = size.width / 5
            for index in 0..<5 {
                let rect = CGRect(x: CGFloat(index) * stripeWidth, y: 0, width: stripeWidth, height: size.height)
                context.fill(Path(rect), with: .color(index.isMultiple(of: 2) ? tint.opacity(0.55) : Color.white.opacity(0.25)))
            }
        }
        .accessibilityHidden(true)
    }
}

struct FMAchievementMedallion: View {
    let unlocked: Bool
    let tint: Color
    let icon: String
    var size: CGFloat = 68

    var body: some View {
        ZStack {
            if unlocked {
                Circle().fill(tint.opacity(0.22)).frame(width: size * 1.25, height: size * 1.25).blur(radius: 12)
            }
            Circle().fill(unlocked ? tint.opacity(0.22) : Color(.systemFill)).frame(width: size, height: size)
            Circle()
                .strokeBorder(unlocked ? tint.opacity(0.65) : FMTheme.hairline, style: StrokeStyle(lineWidth: 3, dash: unlocked ? [] : [4, 4]))
                .frame(width: size, height: size)
            Image(systemName: icon)
                .font(.system(size: size * 0.34, weight: .bold))
                .foregroundStyle(unlocked ? tint : FMTheme.secondaryText)
            if !unlocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.18, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .padding(7)
                    .background(Circle().fill(Color.gray))
                    .offset(x: size * 0.34, y: size * 0.34)
            }
        }
        .frame(width: size * 1.3, height: size * 1.3)
        .accessibilityHidden(true)
    }
}
