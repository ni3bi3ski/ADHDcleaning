import SwiftUI

struct ShopView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) private var isPresented
    @State private var showAddItem = false
    @State private var selectedCategory: ShopCategory? = nil
    @State private var pending: ShopItem? = nil
    @State private var toast: String? = nil
    @State private var purchaseTick = 0
    @State private var didPickCategory = false

    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.dsPalette) private var p

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var groupedItems: [(ShopCategory, [ShopItem])] {
        if let cat = selectedCategory {
            let items = vm.shopItems.filter { $0.category == cat }
            return items.isEmpty ? [] : [(cat, items)]
        }
        return ShopCategory.allCases.compactMap { cat in
            let items = vm.shopItems.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    if !isPresented {
                        TabTitleHeader(title: "") {
                            Button { showAddItem = true } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(p.accent)
                                    .frame(width: DS.Size.touch, height: DS.Size.touch)
                            }
                            .accessibilityLabel("Dodaj nagrodę")
                        }
                    }
                    goldCard
                    categoryFilter
                    ForEach(groupedItems, id: \.0.rawValue) { group in
                        shopSection(category: group.0, items: group.1)
                    }
                }
                .padding(.top, isPresented ? 16 : hudTopInset)
                .padding(.bottom, 40)
                .frame(maxWidth: hSize == .regular ? DS.Layout.readableWidth : .infinity)
                .frame(maxWidth: .infinity)
            }
            .background(AppBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: purchaseTick)
                    .padding(.top, 160)
            }
            .overlay(alignment: .top) { toastView }
            .navigationTitle(isPresented ? "Sklep 🛍️" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .toolbar {
                if isPresented {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Zamknij") { dismiss() }
                            .fontWeight(.semibold)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddItem = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Dodaj nagrodę")
                }
            }
            .sheet(isPresented: $showAddItem) {
                AddShopItemView(vm: vm)
            }
            .sensoryFeedback(.success, trigger: purchaseTick)
            .onAppear {
                vm.addMissingShopDefaults()
                pickInitialCategory()
            }
            .confirmationDialog(
                pending?.title ?? "",
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible,
                presenting: pending
            ) { item in
                Button("Kup za \(item.cost) złota") { purchase(item) }
                Button("Anuluj", role: .cancel) {}
            } message: { item in
                Text(item.description)
            }
        }
    }

    // MARK: - Domyślna kategoria
    private func pickInitialCategory() {
        guard !didPickCategory else { return }
        didPickCategory = true
        let affordable = ShopCategory.allCases.first { cat in
            vm.shopItems.contains { $0.category == cat && !$0.isPurchased && $0.cost <= vm.gold }
        }
        selectedCategory = affordable ?? .reward
    }

    // MARK: - Akcje
    private func tap(_ item: ShopItem) {
        if item.isPurchased {
            if item.isReusable {
                withAnimation(.snappy) { vm.resetShopItem(item) }
            }
            return
        }
        if item.cost >= 150 {
            pending = item
        } else {
            purchase(item)
        }
    }

    private func purchase(_ item: ShopItem) {
        withAnimation(.snappy) { vm.buyItem(item) }
        purchaseTick += 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { toast = item.title }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if toast == item.title {
                withAnimation(.easeInOut) { toast = nil }
            }
        }
    }

    // MARK: - Toast
    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Label("Kupiono: \(toast)", systemImage: "checkmark.circle.fill")
                .font(.dsLabel)
                .foregroundStyle(p.success.dsReadableOn)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(p.success))
                .padding(.top, isPresented ? 8 : hudTopInset)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: - Gold Card
    private var goldCard: some View {
        let goal = vm.shopItems
            .filter { !$0.isPurchased && $0.cost > vm.gold }
            .min(by: { $0.cost < $1.cost })

        return VStack(spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [.yellow, .orange],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 46, height: 46)
                    Image(systemName: "circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.orange.dsReadableOn)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("Twoje złoto")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("\(vm.gold)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: vm.gold)
                }
                Spacer()
            }

            if let goal {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Najbliższy cel: \(goal.title)")
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        Text("brakuje \(goal.cost - vm.gold) złota")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.orange)
                    }
                    ProgressView(value: Double(vm.gold), total: Double(max(goal.cost, 1)))
                        .tint(.orange)
                }
            }
        }
        .card(accent: .orange)
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Filtr kategorii
    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ShopCategory.allCases, id: \.self) { cat in
                    FilterChip(label: cat.rawValue, icon: cat.icon, color: cat.swiftUIColor,
                               isSelected: selectedCategory == cat) {
                        withAnimation(.snappy) { selectedCategory = cat }
                    }
                }
                FilterChip(label: "Wszystkie", icon: "square.grid.2x2.fill", color: .gray,
                           isSelected: selectedCategory == nil) {
                    withAnimation(.snappy) { selectedCategory = nil }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func sortedForDisplay(_ items: [ShopItem]) -> [ShopItem] {
        func rank(_ i: ShopItem) -> Int {
            if i.isPurchased && !i.isReusable { return 2 }
            return (vm.gold >= i.cost || i.isPurchased) ? 0 : 1
        }
        return items.enumerated()
            .sorted { a, b in
                rank(a.element) != rank(b.element) ? rank(a.element) < rank(b.element) : a.offset < b.offset
            }
            .map { $0.element }
    }

    // MARK: - Sekcja sklepu
    private func shopSection(category: ShopCategory, items: [ShopItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: category.icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(category.swiftUIColor.dsReadableOn)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(category.swiftUIColor.gradient))
                Text(category.rawValue)
                    .font(.headline)
                Spacer()
                Text("\(items.filter { $0.isPurchased }.count)/\(items.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(.systemFill)))
            }
            .padding(.horizontal, 16)
            .accessibilityElement(children: .combine)

            LazyVStack(spacing: 8) {
                ForEach(sortedForDisplay(items)) { item in
                    ShopCard(item: item, gold: vm.gold) { tap(item) }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Shop Card
private struct ShopCard: View {
    let item: ShopItem
    let gold: Int
    let onTap: () -> Void

    @Environment(\.dsPalette) private var p

    private var tint: Color { item.category.swiftUIColor }
    private var canAfford: Bool { gold >= item.cost }
    private var locked: Bool { !item.isPurchased && !canAfford }

    private var stateLabel: String {
        if item.isPurchased && !item.isReusable { return "Kupione" }
        if item.isPurchased { return "Użyte" }
        if locked { return "Za mało złota" }
        return "Do kupienia"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint.dsReadableOn)
                .frame(width: 40, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
                        .fill(LinearGradient(colors: [tint, tint.opacity(0.6)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                )
                .symbolEffect(.bounce, value: item.isPurchased)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                if !item.description.isEmpty {
                    Text(item.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if locked {
                    Text("Za mało złota")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(p.warning)
                }
            }
            Spacer(minLength: 8)
            actionButton
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                .fill(item.isPurchased ? p.track : p.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                .strokeBorder(item.isPurchased ? p.success.opacity(0.3) : tint.opacity(0.18), lineWidth: 1)
        )
        .opacity(locked ? 0.75 : 1)
        .animation(.snappy, value: item.isPurchased)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title)
        .accessibilityValue("\(stateLabel), \(item.cost) złota")
    }

    @ViewBuilder
    private var actionButton: some View {
        if item.isPurchased && !item.isReusable {
            Image(systemName: "checkmark.seal.fill")
                .font(.title3)
                .foregroundStyle(p.success)
                .frame(minWidth: 78)
                .accessibilityHidden(true)
        } else if item.isPurchased {
            Button(action: onTap) {
                Label("Użyj", systemImage: "arrow.counterclockwise")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(p.success)
                    .frame(minWidth: 78, minHeight: DS.Size.touch)
                    .background(Capsule().fill(p.success.opacity(0.14)))
            }
            .buttonStyle(PressableStyle())
        } else if locked {
            Text("\(item.cost) złota")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(minWidth: 78, minHeight: DS.Size.touch)
                .background(Capsule().fill(Color(.systemFill)))
        } else {
            Button(action: onTap) {
                Text("\(item.cost) złota")
                    .font(.footnote.weight(.heavy))
                    .foregroundStyle(Color.orange.dsReadableOn)
                    .frame(minWidth: 78, minHeight: DS.Size.touch)
                    .background(
                        Capsule().fill(LinearGradient(colors: [.yellow, .orange],
                                                      startPoint: .leading, endPoint: .trailing))
                    )
            }
            .buttonStyle(PressableStyle())
        }
    }
}

// MARK: - ShopItem helpers
extension ShopItem {
    var isReusable: Bool {
        category == .reward || isConsumable || isCustom
    }
}

// MARK: - ShopCategory helpers
extension ShopCategory {
    var icon: String {
        switch self {
        case .reward: return "gift.fill"
        case .pet:    return "pawprint.fill"
        case .skill:  return "bolt.circle.fill"
        case .item:   return "backpack.fill"
        case .potion: return "heart.fill"
        case .avatar: return "tshirt.fill"
        }
    }

    var swiftUIColor: Color {
        switch self {
        case .reward: return .purple
        case .pet:    return .pink
        case .skill:  return .blue
        case .item:   return .orange
        case .potion: return .red
        case .avatar: return .teal
        }
    }
}

// MARK: - Dodaj własną nagrodę
struct AddShopItemView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: AppViewModel
    @State private var title        = ""
    @State private var cost         = 50
    @State private var selectedIcon = "gift.fill"

    let icons = [
        "gift.fill", "tv.fill", "gamecontroller.fill", "cup.and.saucer.fill",
        "birthday.cake.fill", "flame.fill", "cart.fill", "heart.fill",
        "music.note", "book.fill", "airplane", "figure.walk",
        "camera.fill", "headphones", "bicycle", "bed.double.fill",
        "fork.knife", "car.fill", "ticket.fill", "bag.fill",
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Nagroda") {
                    TextField("Nazwa nagrody", text: $title)
                    Stepper("Koszt: \(cost) złota", value: $cost, in: 10...1000, step: 10)
                }

                Section("Ikona") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(selectedIcon == icon
                                                  ? Color.yellow.opacity(0.3)
                                                  : Color(.systemFill))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(selectedIcon == icon
                                                          ? Color.yellow : Color.clear, lineWidth: 2)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(icon)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Nowa nagroda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Dodaj") {
                        let t = title.trimmingCharacters(in: .whitespaces)
                        guard !t.isEmpty else { return }
                        vm.addCustomShopItem(title: t, icon: selectedIcon, cost: cost)
                        dismiss()
                    }
                    .bold()
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Dodawanie nowych przedmiotów do istniejącego zapisu
extension AppViewModel {
    func addMissingShopDefaults() {
        let have = Set(shopItems.map { $0.id })
        let missing = ShopItem.defaults.filter { !have.contains($0.id) && $0.category != .avatar }
        if !missing.isEmpty { shopItems.append(contentsOf: missing) }
    }
}
