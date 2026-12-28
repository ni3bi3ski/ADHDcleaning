import SwiftUI

// MARK: - Class Picker

// MARK: - Avatar Picker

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

// MARK: - Pomocnicze komponenty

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
