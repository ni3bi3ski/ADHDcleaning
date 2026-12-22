import SwiftUI
import UIKit

enum FMSpace {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
}

enum FMColor {
    static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
    static let secondaryText = adaptive(light: UIColor(red: 0.29, green: 0.27, blue: 0.38, alpha: 1),
                                        dark: UIColor(white: 0.80, alpha: 1))
    static let surface = adaptive(light: .white,
                                  dark: UIColor(red: 0.14, green: 0.12, blue: 0.22, alpha: 1))
    static let doneSurface = adaptive(light: UIColor(red: 0.90, green: 0.97, blue: 0.91, alpha: 1),
                                      dark: UIColor(red: 0.12, green: 0.22, blue: 0.16, alpha: 1))
    static let stroke = adaptive(light: UIColor(red: 0.20, green: 0.18, blue: 0.30, alpha: 0.55),
                                 dark: UIColor(white: 1, alpha: 0.35))
    static let track = adaptive(light: UIColor(red: 0.20, green: 0.18, blue: 0.30, alpha: 0.14),
                                dark: UIColor(white: 1, alpha: 0.16))
    static let success = adaptive(light: UIColor(red: 0.05, green: 0.50, blue: 0.25, alpha: 1),
                                  dark: UIColor(red: 0.35, green: 0.85, blue: 0.50, alpha: 1))
    static let danger = adaptive(light: UIColor(red: 0.75, green: 0.12, blue: 0.15, alpha: 1),
                                 dark: UIColor(red: 1.0, green: 0.45, blue: 0.45, alpha: 1))
    static let gold = Color(red: 1.0, green: 0.78, blue: 0.20)
    static let fantasySurface = Color(red: 0.14, green: 0.10, blue: 0.24)
}

enum FMFont {
    static let number = Font.system(.title2, design: .rounded).weight(.heavy).monospacedDigit()
    static let sectionTitle = Font.subheadline.weight(.semibold)
}

struct FMNotchedRect: Shape {
    var notch: CGFloat = 4

    func path(in r: CGRect) -> Path {
        let n = min(notch, min(r.width, r.height) / 4)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + n, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - n, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - n, y: r.minY + n))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + n))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - n))
        p.addLine(to: CGPoint(x: r.maxX - n, y: r.maxY - n))
        p.addLine(to: CGPoint(x: r.maxX - n, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + n, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + n, y: r.maxY - n))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - n))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + n))
        p.addLine(to: CGPoint(x: r.minX + n, y: r.minY + n))
        p.closeSubpath()
        return p
    }
}

struct FMPanel: ViewModifier {
    var accent: Color
    var padding: CGFloat
    var emphasized: Bool
    @ObservedObject private var game = GameStore.shared

    func body(content: Content) -> some View {
        let fantasy = game.theme == .fantasy
        content
            .padding(padding)
            .background {
                ZStack {
                    FMNotchedRect().fill(Color.black.opacity(0.25)).offset(y: 3)
                    FMNotchedRect().fill(fantasy ? FMColor.fantasySurface : FMColor.surface)
                    FMNotchedRect().stroke(
                        emphasized ? accent : (fantasy ? FMColor.gold.opacity(0.7) : FMColor.stroke),
                        lineWidth: emphasized ? 3 : 2)
                }
            }
    }
}

extension View {
    func fmPanel(accent: Color = .gray, padding: CGFloat = FMSpace.l, emphasized: Bool = false) -> some View {
        modifier(FMPanel(accent: accent, padding: padding, emphasized: emphasized))
    }
}

struct FMPixelButtonStyle: ButtonStyle {
    var tint: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, FMSpace.l)
            .background {
                ZStack {
                    FMNotchedRect().fill(Color.black.opacity(0.4)).offset(y: pressed ? 0 : 3)
                    FMNotchedRect().fill(tint)
                    FMNotchedRect().fill(Color.black.opacity(0.28))
                }
            }
            .offset(y: pressed ? 3 : 0)
            .animation(.snappy(duration: 0.12), value: pressed)
            .contentShape(Rectangle())
    }
}

#Preview("Panel + przycisk") {
    VStack(spacing: 20) {
        Text("Przykładowy panel").font(.headline).fmPanel(accent: .blue)
        Button { } label: { Label("Zrobione", systemImage: "checkmark") }
            .buttonStyle(FMPixelButtonStyle(tint: .blue))
    }
    .padding()
}
