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
                                    .font(.system(size: 34))
                                    .foregroundColor(.blue)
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
            }
            .background(AppBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: purchaseTick).padding(.top, 160)
            }
            .overlay(alignment: .top) { toastView }
            .navigationTitle(isPresented ? "Sklep 🛍️" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .toolbar {
                if isPresented {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Zamknij") { dismiss() }.fontWeight(.semibold)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddItem = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddItem) { AddShopItemView(vm: vm) }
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
                Button("Kup za \(item.cost) 🪙") { purchase(item) }
                Button("Anuluj", role: .cancel) {}
            } message: { item in
                Text(item.description)
            }
        }
    }

    private func pickInitialCategory() {
        guard !didPickCategory else { return }
        didPickCategory = true
        let affordable = ShopCategory.allCases.first { cat in
            vm.shopItems.contains { $0.category == cat && !$0.isPurchased && $0.cost <= vm.gold }
        }
        selectedCategory = affordable ?? .reward
    }

    private func tap(_ item: ShopItem) {
        if item.isPurchased {
            if item.isReusable { withAnimation(.snappy) { vm.resetShopItem(item) } }
            return
        }
        if item.cost >= 150 { pending = item } else { purchase(item) }
    }

    private func purchase(_ item: ShopItem) {
        withAnimation(.snappy) { vm.buyItem(item) }
        purchaseTick += 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { toast = item.title }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if toast == item.title { withAnimation(.easeInOut) { toast = nil } }
        }
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Label("Kupiono: \(toast)", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(Capsule().fill(Color.green.gradient))
                .shadow(color: Color.green.opacity(0.4), radius: 10, x: 0, y: 4)
                .padding(.top, isPresented ? 8 : hudTopInset)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var goldCard: some View {
        let goal = vm.shopItems.filter { !$0.isPurchased && $0.cost > vm.gold }.min(by: { $0.cost < $1.cost })

        return VStack(spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(LinearGradient(colors: [.yellow, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 46, height: 46)
                        .shadow(color: Color.orange.opacity(0.45), radius: 10, x: 0, y: 4)
                    Text("🪙").font(.system(size: 22))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("Twoje złoto").font(.subheadline).foregroundStyle(.secondary)
                    FMAnimatedNumber(value: vm.gold, tint: .primary, font: .system(size: 30, weight: .heavy, design: .rounded))
                }
                Spacer()
            }

            if let goal {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Najbliższy cel: \(goal.title)").font(.caption.weight(.semibold)).lineLimit(1)
                        Spacer()
                        Text("brakuje \(goal.cost - vm.gold) 🪙").font(.caption.weight(.bold)).foregroundStyle(Color.orange)
                    }
                    ProgressView(value: Double(vm.gold), total: Double(max(goal.cost, 1))).tint(.orange)
                }
            }
        }
        .fmCard(accent: .orange)
        .padding(.horizontal)
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ShopCategory.allCases, id: \.self) { cat in
                    FilterChip(label: cat.rawValue, icon: cat.icon, color: cat.swiftUIColor, isSelected: selectedCategory == cat) {
                        withAnimation(.snappy) { selectedCategory = cat }
                    }
                }
                FilterChip(label: "Wszystkie", icon: "square.grid.2x2.fill", color: .gray, isSelected: selectedCategory == nil) {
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
        return items.enumerated().sorted { a, b in
            rank(a.element) != rank(b.element) ? rank(a.element) < rank(b.element) : a.offset < b.offset
        }.map { $0.element }
    }

    private func shopSection(category: ShopCategory, items: [ShopItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: FMSpacing.sm) {
                FMShopAwning(tint: category.swiftUIColor).frame(width: 44, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.rawValue).font(FMFont.sectionTitle()).foregroundStyle(FMTheme.primaryText)
                    Text("\(items.filter { $0.isPurchased }.count) z \(items.count) kupionych").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                }
                Spacer()
            }
            .padding(.horizontal, FMSpacing.md)

            LazyVStack(spacing: 8) {
                ForEach(sortedForDisplay(items)) { item in
                    ShopCard(item: item, gold: vm.gold) { tap(item) }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

private struct ShopCard: View {
    let item: ShopItem
    let gold: Int
    let onTap: () -> Void

    private var tint: Color { item.category.swiftUIColor }
    private var canAfford: Bool { gold >= item.cost }
    private var locked: Bool { !item.isPurchased && !canAfford }
    private var missingGold: Int { max(item.cost - gold, 0) }

    private var rarity: FMRarity {
        if item.cost >= 300 { return .legendary }
        if item.cost >= 150 { return .epic }
        if item.cost >= 75 { return .rare }
        return .common
    }

    var body: some View {
        HStack(alignment: .center, spacing: FMSpacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: FMRadius.small, style: .continuous)
                    .fill(LinearGradient(colors: [tint, tint.opacity(0.62)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 48, height: 48)
                Image(systemName: item.icon).font(.system(.body, design: .rounded, weight: .bold)).foregroundStyle(Color.white)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.title).font(FMFont.cardTitle()).foregroundStyle(FMTheme.primaryText).lineLimit(2)
                    if item.isPurchased { Image(systemName: "checkmark.seal.fill").font(.caption.weight(.bold)).foregroundStyle(.green) }
                }

                if !item.description.isEmpty {
                    Text(item.description).font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 6) {
                    FMRarityBadge(rarity: rarity, compact: true)
                    if locked {
                        Label("Brakuje \(missingGold)", systemImage: "lock.fill").font(FMFont.captionStrong()).foregroundStyle(.red)
                    }
                }
            }

            Spacer(minLength: FMSpacing.xs)
            actionButton
        }
        .padding(FMSpacing.sm)
        .background { RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous).fill(item.isPurchased ? Color.green.opacity(0.08) : FMTheme.surface) }
        .overlay {
            RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous)
                .strokeBorder(item.isPurchased ? Color.green.opacity(0.35) : tint.opacity(0.28), lineWidth: 1)
        }
        .animation(.snappy, value: item.isPurchased)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title)
        .accessibilityValue(item.isPurchased ? "Kupione" : locked ? "Zablokowane, brakuje \(missingGold) złota" : "Dostępne za \(item.cost) złota")
    }

    @ViewBuilder
    private var actionButton: some View {
        if item.isPurchased && !item.isReusable {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(.green)
                .frame(width: 52, height: 48)
                .background(Capsule().fill(Color.green.opacity(0.12)))
                .accessibilityLabel("Kupione")
        } else if item.isPurchased {
            Button(action: onTap) {
                Label("Użyj", systemImage: "arrow.counterclockwise")
                    .font(FMFont.captionStrong()).foregroundStyle(.green)
                    .frame(minWidth: 78, minHeight: 44)
                    .background(Capsule().fill(Color.green.opacity(0.14)))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Użyj ponownie \(item.title)")
        } else if locked {
            Button(action: onTap) {
                Text("🪙 \(item.cost)")
                    .font(FMFont.captionStrong()).foregroundStyle(FMTheme.secondaryText)
                    .frame(minWidth: 78, minHeight: 44)
                    .background(Capsule().fill(Color(.systemFill)))
                    .overlay(Capsule().strokeBorder(FMTheme.hairline, lineWidth: 1))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("\(item.title), koszt \(item.cost) złota, za mało złota")
        } else {
            Button(action: onTap) {
                Text("🪙 \(item.cost)")
                    .font(FMFont.captionStrong()).foregroundStyle(Color.white)
                    .frame(minWidth: 78, minHeight: 44)
                    .background(Capsule().fill(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing)))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Kup \(item.title) za \(item.cost) złota")
        }
    }
}

extension ShopItem {
    var isReusable: Bool { category == .reward || isConsumable || isCustom }
}

extension ShopCategory {
    var icon: String {
        switch self {
        case .reward: return "gift.fill"
        case .pet: return "pawprint.fill"
        case .skill: return "bolt.circle.fill"
        case .item: return "backpack.fill"
        case .potion: return "heart.fill"
        case .avatar: return "tshirt.fill"
        }
    }

    var swiftUIColor: Color {
        switch self {
        case .reward: return .purple
        case .pet: return .pink
        case .skill: return .blue
        case .item: return .orange
        case .potion: return .red
        case .avatar: return .teal
        }
    }
}

struct AddShopItemView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: AppViewModel
    @State private var title = ""
    @State private var cost = 50
    @State private var selectedIcon = "gift.fill"

    let icons = ["gift.fill", "tv.fill", "gamecontroller.fill", "cup.and.saucer.fill", "birthday.cake.fill", "flame.fill", "cart.fill", "heart.fill", "music.note", "book.fill", "airplane", "figure.walk", "camera.fill", "headphones", "bicycle", "bed.double.fill", "fork.knife", "car.fill", "ticket.fill", "bag.fill"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Nagroda") {
                    TextField("Nazwa nagrody", text: $title)
                    Stepper("Koszt: \(cost) 🪙", value: $cost, in: 10...1000, step: 10)
                }
                Section("Ikona") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button { selectedIcon = icon } label: {
                                Image(systemName: icon).font(.title2).frame(width: 44, height: 44)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(selectedIcon == icon ? Color.yellow.opacity(0.3) : Color(.systemFill)))
                                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(selectedIcon == icon ? Color.yellow : Color.clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Nowa nagroda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Dodaj") {
                        let t = title.trimmingCharacters(in: .whitespaces)
                        guard !t.isEmpty else { return }
                        vm.addCustomShopItem(title: t, icon: selectedIcon, cost: cost)
                        dismiss()
                    }.bold().disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

extension AppViewModel {
    func addMissingShopDefaults() {
        let have = Set(shopItems.map { $0.id })
        let missing = ShopItem.defaults.filter { !have.contains($0.id) && $0.category != .avatar }
        if !missing.isEmpty { shopItems.append(contentsOf: missing) }
    }
}
