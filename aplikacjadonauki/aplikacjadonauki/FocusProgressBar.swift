import SwiftUI

struct FocusProgressBar: View {
    var progress: Double
    var tint: Color = FocusPalette.action
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(FocusPalette.progressTrack)
                Capsule()
                    .fill(tint)
                    .frame(width: geo.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: FocusSpace.m) {
        FocusProgressBar(progress: 0)
        FocusProgressBar(progress: 0.45, tint: FocusPalette.success)
        FocusProgressBar(progress: 1, tint: FocusPalette.gold, height: 12)
    }
    .padding()
    .background(FocusPalette.canvas)
}
