import SwiftUI

struct ShopView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) private var isPresented

    @State private var showAddItem = false
    @State private var selectedCategory: ShopCategory? = nil
    @State private var affordableOnly = false
    @State private var pending: ShopItem? = nil
    @State private var toast: String? = nil
    @State private var purchaseTick = 0
    @State private var showPaywall = false
    @State private var goldPulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var premiumUnlocked: Bool { PurchaseManager.shared.isFullUnlocked }

    private func canBuyNow(_ item: ShopItem) -> Bool {
        !item.isPurchased
            && item.cost <= vm.gold
            && !(item.isPremiumOnly && !premiumUnlocked)
    }

    private var totalCount: Int {
        vm.shopItems.filter { !$0.isPremiumOnly || premiumUnlocked }.count
    }

    private var ownedCount: Int {
        vm.shopItems.filter { $0.isPurchased }.count
    }

    private var visibleGroups: [(ShopCategory, [ShopItem])] {
        let pool = vm.shopItems.filter { affordableOnly ? canBuyNow($0) : true }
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
                VStack(spacing: FocusSpace.l) {
                    goldHeader
                    categoryChips
                    if visibleGroups.isEmpty {
                        emptyState
                    } else {
                        ForEach(visibleGroups, id: \.0.rawValue) { group in
                            shopSection(category: group.0, items: group.1)
                        }
                    }
                }
                .padding(.horizontal, FocusSpace.l)
                .padding(.top, isPresented ? FocusSpace.l : hudTopInset)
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
                    .accessibilityLabel("Dodaj własną nagrodę")
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showAddItem) { AddShopItemView(vm: vm) }
            .sensoryFeedback(.success, trigger: purchaseTick)
            .onAppear { vm.addMissingShopDefaults() }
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

    // MARK: - Złoto i najbliższy cel

    private var goldHeader: some View {
        let goal = vm.shopItems
            .filter { !$0.isPurchased && $0.cost > vm.gold && (!$0.isPremiumOnly || premiumUnlocked) }
            .min(by: { $0.cost < $1.cost })

        return VStack(alignment: .leading, spacing: FocusSpace.s) {
            HStack(alignment: .firstTextBaseline, spacing: FocusSpace.s) {
                PixelGlyphIconView(emoji: "coin", size: 22)
                Text("\(vm.gold)")
                    .font(Font.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(FocusPalette.text)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: vm.gold)
                    .scaleEffect(goldPulse ? 1.08 : 1.0)
                    .animation(.spring(response: 0.28, dampingFraction: 0.5),
                               value: goldPulse)
                Text("złota")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                Spacer()
                Text("\(ownedCount) z \(totalCount)")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }

            if let goal {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Najbliższy cel: \(goal.title)")
                            .font(FocusType.metaStrong)
                            .foregroundStyle(FocusPalette.text)
                            .lineLimit(1)
                        Spacer(minLength: FocusSpace.s)
                        Text("brakuje \(goal.cost - vm.gold)")
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                    KenneyProgressBar(
                        progress: Double(vm.gold) / Double(max(goal.cost, 1)),
                        tint: .orange,
                        height: 8
                    )
                }
            }
        }
        .padding(FocusSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Masz \(vm.gold) złota, kupione \(ownedCount) z \(totalCount) przedmiotów")
    }

    // MARK: - Kategorie

    private var categoryChips: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: FocusSpace.s) {
                    FilterChip(label: "Wszystko", icon: "square.grid.2x2.fill", color: .gray,
                               isSelected: selectedCategory == nil) {
                        withAnimation(.snappy) { selectedCategory = nil }
                    }
                    ForEach(ShopCategory.allCases, id: \.self) { cat in
                        FilterChip(label: cat.rawValue, icon: cat.icon, color: cat.swiftUIColor,
                                   isSelected: selectedCategory == cat) {
                            withAnimation(.snappy) { selectedCategory = cat }
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            Toggle("Tylko mnie stać", isOn: $affordableOnly)
                .font(FocusType.metaStrong)
                .tint(FocusPalette.action)
        }
    }

    // MARK: - Sekcja kategorii

    private func shopSection(category: ShopCategory, items: [ShopItem]) -> some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            HStack(spacing: FocusSpace.s) {
                Image(systemName: category.icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(category.swiftUIColor.gradient))
                Text(category.rawValue)
                    .font(FocusType.section)
                    .foregroundStyle(FocusPalette.text)
                Spacer()
                Text("\(items.filter { $0.isPurchased }.count)/\(items.count)")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            .padding(.horizontal, FocusSpace.xs)

            LazyVStack(spacing: FocusSpace.s) {
                ForEach(items) { item in
                    row(item)
                }
            }
        }
    }

    // MARK: - Wiersz przedmiotu

    private func row(_ item: ShopItem) -> some View {
        let premiumLocked = item.isPremiumOnly && !premiumUnlocked
        let tooExpensive = !item.isPurchased && vm.gold < item.cost && !premiumLocked

        return Button {
            tap(item)
        } label: {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: item.icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 44, height: 44)
                    .background {
                        Image("kenneyButtonSquare")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.8)
                            .colorMultiply(item.shopTint)
                    }
                    .symbolEffect(.bounce, options: .nonRepeating, value: item.isPurchased)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if !item.description.isEmpty {
                        Text(item.description)
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }

                Spacer(minLength: FocusSpace.s)

                statusBadge(item: item, premiumLocked: premiumLocked, tooExpensive: tooExpensive)
            }
            .padding(FocusSpace.m)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(item.isPurchased ? FocusPalette.canvas : FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(item.isPurchased ? FocusPalette.success.opacity(0.35)
                                                  : item.shopTint.opacity(0.25),
                                  lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(tooExpensive)
        .opacity(tooExpensive ? 0.65 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(item: item, premiumLocked: premiumLocked))
        .accessibilityHint(item.isPurchased ? "Podwójne dotknięcie oznacza nagrodę jako dostępną ponownie"
                                            : "Podwójne dotknięcie kupuje przedmiot")
    }

    @ViewBuilder
    private func statusBadge(item: ShopItem, premiumLocked: Bool, tooExpensive: Bool) -> some View {
        if item.isPurchased && !item.isReusable {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(FocusPalette.success)
        } else if item.isPurchased {
            Label("Użyj", systemImage: "arrow.counterclockwise")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.success)
                .padding(.horizontal, FocusSpace.s)
                .padding(.vertical, 6)
                .background(Capsule().fill(FocusPalette.success.opacity(0.14)))
        } else if premiumLocked {
            Label("PREMIUM", systemImage: "lock.fill")
                .font(FocusType.meta)
                .foregroundStyle(.purple)
                .padding(.horizontal, FocusSpace.s)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.purple.opacity(0.12)))
        } else {
            HStack(spacing: 4) {
                PixelGlyphIconView(emoji: "coin", size: 12)
                Text("\(item.cost)")
            }
            .font(FocusType.metaStrong)
            .foregroundStyle(tooExpensive ? FocusPalette.textSecondary : Color.white)
            .padding(.horizontal, FocusSpace.s)
            .padding(.vertical, 6)
            .background {
                if tooExpensive {
                    Capsule().fill(FocusPalette.progressTrack)
                } else {
                    Capsule().fill(FocusPalette.action)
                }
            }
        }
    }

    private func accessibilityLabel(item: ShopItem, premiumLocked: Bool) -> String {
        if item.isPurchased {
            return "\(item.title), kupione"
        }
        if premiumLocked {
            return "\(item.title), dostępne w Premium"
        }
        let afford = vm.gold >= item.cost ? "stać Cię" : "brakuje \(item.cost - vm.gold) złota"
        return "\(item.title), \(item.cost) złota, \(afford)"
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
        SoundManager.shared.playCoin()
        HapticManager.notification(true)
        withAnimation(.snappy) { vm.buyItem(item) }
        purchaseTick += 1

        if !reduceMotion {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { goldPulse = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { goldPulse = false }
            }
        }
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
                .font(FocusType.metaStrong)
                .foregroundStyle(Color.white)
                .padding(.horizontal, FocusSpace.l)
                .padding(.vertical, FocusSpace.s)
                .background(Capsule().fill(FocusPalette.success.gradient))
                .padding(.top, isPresented ? 8 : hudTopInset)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityAddTraits(.isStaticText)
        }
    }

    // MARK: - Pusty stan

    private var emptyState: some View {
        VStack(spacing: FocusSpace.s) {
            Image(systemName: "bag")
                .font(.largeTitle)
                .foregroundStyle(FocusPalette.textSecondary)
            Text(affordableOnly ? "Nic Cię teraz nie stać" : "Brak przedmiotów")
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)
            Text(affordableOnly
                 ? "Wyłącz filtr, żeby zobaczyć, na co jeszcze zbierasz."
                 : "Dodaj własną nagrodę plusem w prawym górnym rogu.")
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .multilineTextAlignment(.center)
            if affordableOnly {
                Button("Pokaż wszystkie") {
                    withAnimation(.snappy) { affordableOnly = false }
                }
                .buttonStyle(FocusSecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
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
