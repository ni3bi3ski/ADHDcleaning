import SwiftUI

struct ShopView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) private var isPresented
    @State private var showAddItem = false
    @State private var selectedCategory: ShopCategory? = nil
    @State private var affordableOnly = true
    @State private var pending: ShopItem? = nil
    @State private var shopError: String? = nil
    @State private var toast: String? = nil
    @State private var purchaseTick = 0
    @State private var didPickCategory = false
    @State private var showPaywall = false
    @AppStorage("shop.page") private var page = 0

    private var premiumUnlocked: Bool { PurchaseManager.shared.isFullUnlocked }

    private func canBuyNow(_ item: ShopItem) -> Bool {
        !item.isPurchased && item.cost <= vm.gold && !(item.isPremiumOnly && !premiumUnlocked)
    }

    private var picks: [ShopItem] {
        Array(vm.shopItems.filter { canBuyNow($0) }.sorted { $0.cost > $1.cost }.prefix(2))
    }

    private var groupedItems: [(ShopCategory, [ShopItem])] {
        let pickIDs = Set(picks.map { $0.id })
        let pool = vm.shopItems.filter { item in
            !pickIDs.contains(item.id) && (!affordableOnly || canBuyNow(item))
        }
        if let cat = selectedCategory {
            let items = pool.filter { $0.category == cat }
            return items.isEmpty ? [] : [(cat, items)]
        }
        return ShopCategory.allCases.compactMap { cat in
            let items = pool.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    private var purchasedItems: [ShopItem] {
        vm.shopItems.filter { $0.isPurchased && !$0.isCustom }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("Widok", selection: $page) {
                        Text("Sklep").tag(0)
                        Text("Kolekcja").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if page == 0 {
                        goldCard
                        if !premiumUnlocked { premiumCard }
                        picksSection
                        categoryFilter
                        if groupedItems.isEmpty {
                            emptyCard
                        } else {
                            ForEach(groupedItems, id: \.0.rawValue) { group in
                                shopSection(category: group.0, items: group.1)
                            }
                        }
                    } else {
                        collectionCard
                    }
                }
                .padding(.top, isPresented ? 12 : hudTopInset)
                .padding(.bottom, 24)
            }
            .background(KenneyBackground(accent: .purple))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: purchaseTick).padding(.top, 160)
            }
            .overlay(alignment: .top) { toastView }
            .navigationTitle(isPresented ? "Sklep" : "")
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
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showAddItem) { AddShopItemView(vm: vm) }
            .sensoryFeedback(.success, trigger: purchaseTick)
            .alert("Sklep", isPresented: Binding(
                get: { shopError != nil },
                set: { if !$0 { shopError = nil } }
            )) {
                Button("OK", role: .cancel) { shopError = nil }
            } message: {
                Text(shopError ?? "")
            }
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

    private func pickInitialCategory() {
        guard !didPickCategory else { return }
        didPickCategory = true
        let affordable = ShopCategory.allCases.first { cat in
            vm.shopItems.contains { $0.category == cat && !$0.isPurchased && $0.cost <= vm.gold }
        }
        selectedCategory = affordable ?? .reward
    }

    private func tap(_ item: ShopItem) {
        if item.isPremiumOnly && !premiumUnlocked {
            showPaywall = true
            return
        }
        if item.isPurchased {
            if item.isReusable { withAnimation(.snappy) { vm.resetShopItem(item) } }
            return
        }
        if item.cost >= 150 {
            pending = item
        } else {
            purchase(item)
        }
    }

    private func purchase(_ item: ShopItem) {
        vm.buyItem(item)
        let bought = vm.shopItems.first(where: { $0.id == item.id })?.isPurchased == true
        guard bought else {
            shopError = "Nie udało się kupić: \(item.title). Sprawdź, czy masz dość złota."
            return
        }
        purchaseTick += 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { toast = item.title }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if toast == item.title {
                withAnimation(.easeInOut) { toast = nil }
            }
        }
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Label("Kupiono: \(toast)", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.green.gradient))
                .shadow(color: Color.green.opacity(0.4), radius: 10, x: 0, y: 4)
                .padding(.top, isPresented ? 8 : hudTopInset)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: - Karta złota (jak HeaderCardView)
    private var goldCard: some View {
        let goal = vm.shopItems
            .filter { !$0.isPurchased && $0.cost > vm.gold }
            .min(by: { $0.cost < $1.cost })

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("Twoje złoto", systemImage: "dollarsign.circle.fill")
                    .font(.headline)
                Spacer(minLength: 0)
                Text("\(vm.gold)")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.orange)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: vm.gold)
            }
            if let goal {
                HStack {
                    Text("Najbliższy cel: \(goal.title)")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Spacer()
                    Text("brakuje \(goal.cost - vm.gold)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.orange)
                }
                KenneyProgressBar(progress: Double(vm.gold) / Double(max(goal.cost, 1)),
                                  tint: .orange, height: 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .orange)
        .padding(.horizontal)
    }

    // MARK: - Karta Premium (jak lockedStatsCard)
    private var premiumCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.purple)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.purple.opacity(0.14)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Przedmioty Premium")
                    .font(.subheadline.weight(.bold))
                Text("4 najpotężniejsze rzeczy w sklepie")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button { showPaywall = true } label: {
                Text("Odblokuj")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.purple))
            }
            .buttonStyle(KenneyPressStyle())
        }
        .kenneyCard(accent: .purple, padding: 12)
        .padding(.horizontal)
    }

    // MARK: - Dla Ciebie teraz (wiersze, nie siatka)
    @ViewBuilder
    private var picksSection: some View {
        let items = picks
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("Dla Ciebie teraz", systemImage: "sparkles").font(.headline)
                ForEach(items) { item in
                    ShopRow(item: item, gold: vm.gold) { tap(item) }
                    if item.id != items.last?.id { Divider() }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .kenneyCard(accent: .purple)
            .padding(.horizontal)
        }
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                shopChip("Stać mnie", icon: "checkmark.seal.fill", color: .green,
                         isSelected: affordableOnly) {
                    withAnimation(.snappy) { affordableOnly.toggle() }
                }
                ForEach(ShopCategory.allCases, id: \.self) { cat in
                    shopChip(cat.rawValue, icon: cat.icon, color: cat.swiftUIColor,
                             isSelected: selectedCategory == cat) {
                        withAnimation(.snappy) {
                            selectedCategory = (selectedCategory == cat) ? nil : cat
                        }
                    }
                }
                shopChip("Wszystkie", icon: "square.grid.2x2.fill", color: .gray,
                         isSelected: selectedCategory == nil) {
                    withAnimation(.snappy) { selectedCategory = nil }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func shopChip(_ label: String, icon: String, color: Color,
                          isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                Text(label)
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(isSelected ? Color.white : color)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                Capsule().fill(isSelected ? AnyShapeStyle(color.gradient)
                                          : AnyShapeStyle(color.opacity(0.12)))
            }
            .overlay {
                Capsule().strokeBorder(color.opacity(isSelected ? 0 : 0.35), lineWidth: 1)
            }
        }
        .buttonStyle(KenneyPressStyle())
        .animation(.snappy, value: isSelected)
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Label("Nic więcej na teraz", systemImage: "checkmark.seal.fill").font(.headline)
            Text("Zbieraj złoto albo pokaż wszystkie przedmioty.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if affordableOnly || selectedCategory != nil {
                Button {
                    withAnimation(.snappy) {
                        affordableOnly = false
                        selectedCategory = nil
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Pokaż wszystko")
                        Image(systemName: "chevron.right").font(.caption2.weight(.bold))
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.orange)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .kenneyCard(accent: .orange)
        .padding(.horizontal)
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

    // MARK: - Sekcja kategorii (karta + lista jak Atrybuty/Skille)
    private func shopSection(category: ShopCategory, items: [ShopItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(category.rawValue, systemImage: category.icon).font(.headline)
                Spacer()
                Text("\(items.filter { $0.isPurchased }.count)/\(items.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            ForEach(sortedForDisplay(items)) { item in
                ShopRow(item: item, gold: vm.gold,
                        premiumLocked: item.isPremiumOnly && !premiumUnlocked) { tap(item) }
                if item.id != sortedForDisplay(items).last?.id { Divider() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: category.swiftUIColor)
        .padding(.horizontal)
    }

    // MARK: - Kolekcja
    private var collectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Twoja kolekcja", systemImage: "backpack.fill").font(.headline)
                Spacer()
                Text("\(purchasedItems.count)").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            if purchasedItems.isEmpty {
                Text("Jeszcze nic tu nie ma. Kup pierwszy przedmiot w sklepie!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(purchasedItems) { item in
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(item.shopTint.gradient))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.subheadline.weight(.bold))
                            Text(item.category.rawValue).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.green)
                    }
                    Divider()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .teal)
        .padding(.horizontal)
    }
}

// MARK: - Wiersz przedmiotu
private struct ShopRow: View {
    let item: ShopItem
    let gold: Int
    var premiumLocked: Bool = false
    let onTap: () -> Void

    private var tint: Color { item.shopTint }
    private var locked: Bool { !item.isPurchased && gold < item.cost && !premiumLocked }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: item.icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(tint.gradient))
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(2)
                    if !item.description.isEmpty {
                        Text(item.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 8)
                trailing
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(locked)
        .opacity(locked ? 0.6 : 1)
        .animation(.snappy, value: item.isPurchased)
    }

    @ViewBuilder
    private var trailing: some View {
        if item.isPurchased && !item.isReusable {
            Image(systemName: "checkmark.seal.fill")
                .font(.title3)
                .foregroundStyle(Color.green)
        } else if item.isPurchased {
            Label("Użyte", systemImage: "arrow.counterclockwise")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.green)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Capsule().fill(Color.green.opacity(0.14)))
        } else if premiumLocked {
            Label("PREMIUM", systemImage: "lock.fill")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Color.purple)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Capsule().fill(Color.purple.opacity(0.12)))
        } else if locked {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(Color(.systemFill)))
        } else {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(.footnote.weight(.heavy))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(Color.orange))
        }
    }
}

// MARK: - Kolor przedmiotu
fileprivate extension ShopItem {
    var shopTint: Color {
        guard category == .reward else { return category.swiftUIColor }
        let palette: [Color] = [.purple, .pink, .orange, .teal, .blue, .green]
        let sum = title.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return palette[sum % palette.count]
    }
}

// MARK: - Rozszerzenia modelu
extension ShopItem {
    var isReusable: Bool {
        category == .reward || isConsumable || isCustom
    }
}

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
                            Button { selectedIcon = icon } label: {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(RoundedRectangle(cornerRadius: 10)
                                        .fill(selectedIcon == icon ? Color.yellow.opacity(0.3) : Color(.systemFill)))
                                    .overlay(RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(selectedIcon == icon ? Color.yellow : Color.clear, lineWidth: 2))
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

extension AppViewModel {
    func addMissingShopDefaults() {
        let have = Set(shopItems.map { $0.id })
        var missing = ShopItem.defaults.filter { !have.contains($0.id) && $0.category != .avatar }
        missing += ShopItem.premiumDefaults.filter { !have.contains($0.id) }
        if !missing.isEmpty { shopItems.append(contentsOf: missing) }
    }
}
