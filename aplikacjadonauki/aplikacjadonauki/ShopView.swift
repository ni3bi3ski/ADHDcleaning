import SwiftUI

struct ShopView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) private var isPresented
    @State private var showAddItem = false
    @State private var selectedCategory: ShopCategory? = nil
    @State private var affordableOnly = true
    @State private var pending: ShopItem? = nil
    @State private var toast: String? = nil
    @State private var purchaseTick = 0
    @State private var didPickCategory = false
    @State private var showPaywall = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var premiumUnlocked: Bool { PurchaseManager.shared.isFullUnlocked }

    private func canBuyNow(_ item: ShopItem) -> Bool {
        !item.isPurchased
            && item.cost <= vm.gold
            && !(item.isPremiumOnly && !premiumUnlocked)
    }

    private var picks: [ShopItem] {
        Array(vm.shopItems.filter { canBuyNow($0) }.sorted { $0.cost > $1.cost }.prefix(3))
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
                    if !premiumUnlocked { premiumBanner }
                    picksSection
                    categoryFilter
                    if groupedItems.isEmpty {
                        emptyState
                    } else {
                        ForEach(groupedItems, id: \.0.rawValue) { group in
                            shopSection(category: group.0, items: group.1)
                        }
                    }
                }
                .padding(.top, isPresented ? 16 : hudTopInset)
                .padding(.bottom, isPresented ? 40 : 170)
            }
            .background(KenneyBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: purchaseTick)
                    .padding(.top, 160)
            }
            .overlay(alignment: .top) { toastView }
            .navigationTitle(isPresented ? "Sklep" : "")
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
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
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

    // MARK: - Domyślna kategoria (pierwsza, w której coś kupisz)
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
        if item.isPremiumOnly && !premiumUnlocked {
            showPaywall = true
            return
        }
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
                        .shadow(color: Color.orange.opacity(0.45), radius: 10, x: 0, y: 4)
                    PixelGlyphIconView(emoji: "coin", size: 22)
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
                        HStack(spacing: 4) {
                            Text("brakuje \(goal.cost - vm.gold)")
                            PixelGlyphIconView(emoji: "coin", size: 12)
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.orange)
                    }
                    KenneyProgressBar(progress: Double(vm.gold) / Double(max(goal.cost, 1)), tint: .orange, height: 10)
                }
            }
        }
        .kenneyCard(accent: .orange)
        .padding(.horizontal)
    }

    // MARK: - Pasek premium
    private var premiumBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.purple)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.purple.opacity(0.14)))
            VStack(alignment: .leading, spacing: 3) {
                Text("Kilka przedmiotów jest w pełnej wersji")
                    .font(.subheadline.weight(.bold))
                Text("Smocze jajo, Zlota zbroja, Krysztalowa kula i Peleryna bohatera maja plakietke PREMIUM.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button("Odblokuj") { showPaywall = true }
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.purple))
        }
        .kenneyCard(accent: .purple, padding: 12)
        .padding(.horizontal)
    }

    // MARK: - Dla Ciebie teraz
    @ViewBuilder
    private var picksSection: some View {
        let items = picks
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color.orange)
                    Text("Dla Ciebie teraz")
                        .font(.headline)
                    Spacer()
                }
                .padding(.horizontal, 16)
                VStack(spacing: 8) {
                    ForEach(items) { item in
                        ShopCard(item: item, gold: vm.gold, premiumLocked: false) { tap(item) }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - Filtry (Stać mnie, kategorie, Wszystkie)
    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(label: "Stać mnie", icon: "checkmark.seal.fill", color: .green,
                           isSelected: affordableOnly) {
                    withAnimation(.snappy) { affordableOnly.toggle() }
                }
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

    // MARK: - Pusty stan
    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("Nic więcej na teraz")
                .font(.headline)
            Text("Zbieraj złoto albo pokaż wszystkie przedmioty.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if affordableOnly || selectedCategory != nil {
                KenneyPrimaryButton(title: "Pokaż wszystko", color: .blue, compact: true) {
                    withAnimation(.snappy) {
                        affordableOnly = false
                        selectedCategory = nil
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .kenneyCard(accent: .orange)
        .padding(.horizontal)
    }

    // MARK: - Kolejnosc: do kupienia, za drogie, kupione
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

    // MARK: - Shop Section (siatka)
    private func shopSection(category: ShopCategory, items: [ShopItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: category.icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(category.swiftUIColor.gradient))
                Text(category.rawValue)
                    .font(.headline)
                Spacer()
                KenneyStatusBadge(text: "\(items.filter { $0.isPurchased }.count)/\(items.count)", color: category.swiftUIColor)
            }
            .padding(.horizontal, 16)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(sortedForDisplay(items)) { item in
                    ShopTile(item: item, gold: vm.gold,
                             premiumLocked: item.isPremiumOnly && !premiumUnlocked) { tap(item) }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Kolor przedmiotu (Nagrody mają różne kolory)
fileprivate extension ShopItem {
    var shopTint: Color {
        guard category == .reward else { return category.swiftUIColor }
        let palette: [Color] = [.purple, .pink, .orange, .teal, .blue, .green]
        let sum = title.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return palette[sum % palette.count]
    }
}

// MARK: - Shop Tile (kafelek w siatce)
private struct ShopTile: View {
    let item: ShopItem
    let gold: Int
    let premiumLocked: Bool
    let onTap: () -> Void

    private var tint: Color { item.shopTint }
    private var locked: Bool { !item.isPurchased && gold < item.cost && !premiumLocked }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 48, height: 48)
                    .background {
                        Image("kenneyButtonSquare")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.75)
                            .colorMultiply(tint)
                    }
                Text(item.title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .top)
                priceLabel
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background { ShopRowBackground(tint: tint, purchased: item.isPurchased) }
            .overlay(
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(item.isPurchased ? Color.green.opacity(0.3) : tint.opacity(0.25), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(locked)
        .opacity(locked ? 0.6 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title), \(item.cost) złota. \(item.description)")
    }

    @ViewBuilder
    private var priceLabel: some View {
        if item.isPurchased && !item.isReusable {
            Image("kenneyCheckmark")
                .resizable()
                .scaledToFit()
                .frame(width: 26, height: 26)
                .frame(minHeight: 34)
        } else if item.isPurchased {
            Label("Użyte", systemImage: "arrow.counterclockwise")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.green)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(Capsule().fill(Color.green.opacity(0.14)))
        } else if premiumLocked {
            Label("PREMIUM", systemImage: "lock.fill")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Color.purple)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(Capsule().fill(Color.purple.opacity(0.12)))
        } else if locked {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(Capsule().fill(Color(.systemFill)))
        } else {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(.footnote.weight(.heavy))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background {
                Image("kenneyButtonBlue")
                    .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
            }
            .clipShape(Capsule())
        }
    }
}

// MARK: - Shop Card (kompaktowy wiersz, używany w „Dla Ciebie teraz”)
private struct ShopCard: View {
    let item: ShopItem
    let gold: Int
    let premiumLocked: Bool
    let onTap: () -> Void

    private var tint: Color { item.shopTint }
    private var canAfford: Bool { gold >= item.cost }
    private var locked: Bool { !item.isPurchased && !canAfford }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(width: 40, height: 40)
                .background {
                Image("kenneyButtonSquare")
                    .resizable()
                    .scaledToFit()
                    .opacity(0.75)
                    .colorMultiply(tint)
            }
                .symbolEffect(.bounce, value: item.isPurchased)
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
            }
            Spacer(minLength: 8)
            actionButton
        }
        .padding(10)
        .background { ShopRowBackground(tint: tint, purchased: item.isPurchased) }
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(item.isPurchased ? Color.green.opacity(0.3) : tint.opacity(0.18), lineWidth: 1)
        )
        .opacity(locked ? 0.7 : 1)
        .animation(.snappy, value: item.isPurchased)
    }

    @ViewBuilder
    private var actionButton: some View {
        if item.isPurchased && !item.isReusable {
            Image("kenneyCheckmark")
                .resizable()
                .scaledToFit()
                .frame(width: 26, height: 26)
                .frame(minWidth: 78)
        } else if item.isPurchased {
            Button(action: onTap) {
                Label("Użyte", systemImage: "arrow.counterclockwise")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.green)
                    .frame(minWidth: 78, minHeight: 36)
                    .background(Capsule().fill(Color.green.opacity(0.14)))
            }
            .buttonStyle(PressableStyle())
        } else if premiumLocked {
            Label("PREMIUM", systemImage: "lock.fill")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Color.purple)
                .frame(minWidth: 78, minHeight: 36)
                .background(Capsule().fill(Color.purple.opacity(0.12)))
        } else if locked {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(minWidth: 78, minHeight: 36)
            .background(Capsule().fill(Color(.systemFill)))
        } else {
            Button(action: onTap) {
                HStack(spacing: 4) {
                    PixelGlyphIconView(emoji: "coin", size: 12)
                    Text("\(item.cost)")
                }
                .font(.footnote.weight(.heavy))
                .foregroundStyle(Color.white)
                .frame(minWidth: 78, minHeight: 36)
                .background {
                    Image("kenneyButtonBlue")
                        .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
                }
                .clipShape(Capsule())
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
    var isPremium: Bool {
        switch self {
        case .pet, .skill, .item, .avatar: return true
        case .reward, .potion:             return false
        }
    }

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
        var missing = ShopItem.defaults.filter { !have.contains($0.id) && $0.category != .avatar }
        missing += ShopItem.premiumDefaults.filter { !have.contains($0.id) }
        if !missing.isEmpty { shopItems.append(contentsOf: missing) }
    }
}

// MARK: - Tło wiersza sklepu
private struct ShopRowBackground: View {
    var tint: Color
    var purchased: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                .fill(FocusPalette.surface)
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(0.12)
            RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                .fill(purchased ? Color.green.opacity(0.14) : tint.opacity(0.14))
        }
        .clipShape(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous))
    }
}
