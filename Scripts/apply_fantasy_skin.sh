#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
SRC="Assets/Kenney/kenney_fantasy-ui-borders/PNG/Default/Border/panel-border-024.png"
SET="$APP/Assets.xcassets/fantasyPanel.imageset"

if [ ! -f "$SRC" ]; then
  echo "BRAK: $SRC"
  exit 1
fi

mkdir -p "$SET"
cp "$SRC" "$SET/fantasyPanel.png"

cat > "$SET/Contents.json" <<'JSON'
{
  "images" : [
    {
      "filename" : "fantasyPanel.png",
      "idiom" : "universal",
      "scale" : "1x"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
JSON

echo "OK: fantasyPanel.imageset"

cat > "$APP/KenneyTheme.swift" <<'SWIFT'
import SwiftUI

// MARK: - Wspólna skóra Kenney UI
enum KenneyTheme {
    static let corner: CGFloat = 18
    static let panelPadding: CGFloat = 16
    static let panelCap = EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18)
    static let barCap = EdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 12)
    static let frameCap = EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18)
    static let gold = Color(red: 0.86, green: 0.71, blue: 0.26)

    static func shadow(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.42) : Color.black.opacity(0.08)
    }
}

// MARK: - Ramiączka fantasy
extension View {
    func fantasyFrame(cornerRadius: CGFloat = 18,
                      tint: Color = KenneyTheme.gold,
                      line: CGFloat = 1) -> some View {
        self
            .background {
                ZStack {
                    Image("fantasyPanel")
                        .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)
                        .opacity(0.55)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(tint.opacity(0.05))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(tint.opacity(0.22), lineWidth: line)
            }
    }
}

// MARK: - Tło
struct KenneyBackground: View {
    var accent: Color = .blue

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [accent.opacity(0.16), Color(.systemGroupedBackground), Color(.systemBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [accent.opacity(0.20), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 380
            )
            KenneyDotField(color: accent)
        }
        .ignoresSafeArea()
    }
}

private struct KenneyDotField: View {
    var color: Color

    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 26
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    ctx.fill(
                        Path(CGRect(x: x, y: y, width: 2, height: 2)),
                        with: .color(color.opacity(0.10))
                    )
                    x += step
                }
                y += step
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Karta
struct KenneyPanel<Content: View>: View {
    var accent: Color = .blue
    @Environment(\.colorScheme) private var colorScheme
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(KenneyTheme.panelPadding)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                    Image("fantasyPanel")
                        .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)
                        .opacity(0.45)
                    RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                        .fill(accent.opacity(0.05))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1)
            }
            .shadow(color: KenneyTheme.shadow(for: colorScheme), radius: 8, x: 0, y: 3)
    }
}

struct KenneyCardModifier: ViewModifier {
    var accent: Color
    var padding: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                    Image("fantasyPanel")
                        .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)
                        .opacity(0.45)
                    RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                        .fill(accent.opacity(0.05))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1)
            }
            .shadow(color: KenneyTheme.shadow(for: colorScheme), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func kenneyCard(accent: Color = .blue, padding: CGFloat = 16) -> some View {
        modifier(KenneyCardModifier(accent: accent, padding: padding))
    }
}

// MARK: - Przyciski
enum KenneyButtonColor {
    case green, blue

    var imageName: String {
        switch self {
        case .green: return "kenneyButtonGreen"
        case .blue:  return "kenneyButtonBlue"
        }
    }
}

struct KenneyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct KenneyPrimaryButton: View {
    let title: String
    var icon: String? = nil
    var color: KenneyButtonColor = .green
    var compact: Bool = false
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .font(compact ? .subheadline.weight(.bold) : .headline)
            .foregroundStyle(Color.white)
            .padding(.horizontal, compact ? 12 : 18)
            .padding(.vertical, compact ? 7 : 12)
            .frame(maxWidth: compact ? nil : CGFloat.infinity)
            .background {
                Image(color.imageName)
                    .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
            }
            .clipShape(Capsule())
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(KenneyPressStyle())
        .disabled(!isEnabled)
    }
}

// MARK: - Checkbox i gwiazdki
struct KenneyCheckbox: View {
    var isOn: Bool
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            Image(isOn ? "kenneyCheckboxOn" : "kenneyCheckboxOff")
                .resizable()
                .scaledToFit()
            if isOn {
                Image("kenneyCheckmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.52, height: size * 0.52)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .animation(.snappy, value: isOn)
    }
}

struct KenneyStarRating: View {
    var count: Int
    var total: Int = 3
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<total, id: \.self) { index in
                Image(index < count ? "kenneyStar" : "kenneyStarOutline")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            }
        }
        .accessibilityLabel("\(count) z \(total)")
    }
}

// MARK: - Pasek postępu
struct KenneyProgressBar: View {
    var progress: Double
    var tint: Color = .green
    var height: CGFloat = 14

    private var clamped: Double { min(max(progress, 0), 1) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.14))
                Capsule()
                    .fill(LinearGradient(colors: [tint.opacity(0.80), tint],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: max(height, geo.size.width * clamped))
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(Color.white.opacity(0.28))
                            .frame(height: height * 0.28)
                            .padding(.horizontal, height * 0.3)
                            .padding(.top, height * 0.12)
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: clamped)
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
    }
}

// MARK: - Małe elementy
struct KenneySectionHeader: View {
    let title: String
    var icon: String? = nil
    var accent: Color = .blue

    var body: some View {
        HStack(spacing: 8) {
            if let icon {
                Image(systemName: icon)
                    .foregroundStyle(accent)
            }
            Text(title)
                .font(.headline)
            Spacer()
        }
    }
}

struct KenneyStatusBadge: View {
    let text: String
    var color: Color = .green

    var body: some View {
        Text(text)
            .font(.caption2.weight(.black))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(Capsule().fill(color))
    }
}

// MARK: - Tło kafelka
struct KenneyTileBackground: View {
    var tint: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            Image("fantasyPanel")
                .resizable(capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10),
                           resizingMode: .stretch)
                .opacity(0.40)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KenneyTheme.gold.opacity(0.30), lineWidth: 1)
        }
    }
}
SWIFT

echo "OK: KenneyTheme.swift ze skora fantasy"
echo
echo "Sprawdz diff:"
echo "  git status --short"
