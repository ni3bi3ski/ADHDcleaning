import SwiftUI

// MARK: - Class Picker
struct ClassPickerView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(PlayerClass.allCases, id: \.self) { playerClass in
                    Button {
                        withAnimation {
                            vm.profile.playerClass = playerClass
                            vm.saveToCloud()
                        }
                        dismiss()
                    } label: {
                        HStack(spacing: 14) {
                            Text(playerClass.icon)
                                .font(.title2)
                                .frame(width: 44, height: 44)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemFill)))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(playerClass.rawValue)
                                    .font(.subheadline).bold()
                                    .foregroundStyle(.primary)
                                Text(playerClass.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if vm.profile.playerClass == playerClass {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.blue)
                                    .font(.title3)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Wybierz klasę")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Avatar Picker
struct AvatarPickerView: View {
    @Binding var selected: String
    @Environment(\.dismiss) private var dismiss

    private let avatars = [
        "broom", "shield", "sword", "amulet", "coin", "gift",
        "chest", "flame", "bolt", "heart", "bag", "tomato",
        "target", "smile", "sparkle", "brain", "hand", "eye",
        "skull", "frown", "neutral",
    ]

    private func isSelected(_ name: String) -> Bool {
        selected == name || PixelGlyphMap.glyph(for: selected) == PixelGlyphMap.glyph(for: name)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(avatars, id: \.self) { name in
                        Button {
                            selected = name
                            dismiss()
                        } label: {
                            PixelGlyphIconView(emoji: name, size: 44)
                                .frame(width: 64, height: 64)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(isSelected(name)
                                              ? Color.blue.opacity(0.2) : Color(.systemFill))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .strokeBorder(isSelected(name)
                                                      ? Color.blue : Color.clear, lineWidth: 2)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("Wybierz awatara")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Title Picker
struct TitlePickerView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(vm.profile.unlockedTitles, id: \.self) { title in
                    Button {
                        vm.profile.selectedTitle = title
                        vm.saveToCloud()
                        dismiss()
                    } label: {
                        HStack {
                            Text(title).font(.subheadline).bold()
                                .foregroundStyle(.primary)
                            Spacer()
                            if vm.profile.displayTitle == title {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Wybierz tytuł")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Accent Color Picker
struct AccentColorPickerView: View {
    @Binding var selected: String
    @Environment(\.dismiss) private var dismiss

    private let colors = ["blue","purple","green","orange","pink","teal","red","indigo","mint","yellow"]

    var body: some View {
        NavigationStack {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 20) {
                ForEach(colors, id: \.self) { name in
                    let col = Color.appColor(named: name)
                    Button {
                        selected = name
                        dismiss()
                    } label: {
                        Circle()
                            .fill(col)
                            .frame(width: 48, height: 48)
                            .overlay(Circle()
                                .strokeBorder(.white, lineWidth: selected == name ? 3 : 0))
                            .shadow(color: col.opacity(0.4), radius: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(30)
            .navigationTitle("Kolor motywu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Pomocnicze komponenty
struct StatPill: View {
    let icon: String
    let color: Color
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: icon).foregroundStyle(color).font(.caption)
            Text(value).font(.subheadline).bold()
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12).fill(color.opacity(0.08)))
    }
}

struct LifetimeStatCard: View {
    let icon: String
    let color: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(color).font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(value).font(.subheadline).bold()
                Text(label).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous).fill(FocusPalette.surfaceRaised))
    }
}

// MARK: - AnyView helper
extension View {
    func eraseToAnyView() -> AnyView { AnyView(self) }
}
