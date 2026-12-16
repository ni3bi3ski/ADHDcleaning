import SwiftUI

// MARK: - Sprity pixel art (siatka 16x16)
enum PixelSprites {
    static let body: [String] = [
        "................",
        "................",
        "....ssssssss....",
        "....ssssssss....",
        "....ssssssss....",
        "....ssessess....",
        "....spssssps....",
        "....sssmmsss....",
        ".....ssssss.....",
        "....ssssssss....",
        "...ssssssssss...",
        "...ssssssssss...",
        "...s.ssssss.s...",
        ".....ssssss.....",
        ".....ss..ss.....",
        "....sss..sss....",
    ]
    static let shirt: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....hhh..hhh....",
        "...hhhhhhhhhh...",
        "...hhhhhhhhhh...",
        "....HHHHHHHH....",
        "................",
        "................",
        "................",
    ]
    static let pants: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".....pppppp.....",
        ".....pp..pp.....",
        "................",
    ]
    static let shoes: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....ooo..ooo....",
    ]
    static let hair: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "....hhhhhhhh....",
        "....hh....hh....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let cap: [String] = [
        "................",
        ".....cccccc.....",
        "....cccccccc....",
        "....cccccccc....",
        "....BBBBBBBB....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let crown: [String] = [
        "....y..yy..y....",
        "....yyyyyyyy....",
        "....yRyyyyRy....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let glasses: [String] = [
        "................",
        "................",
        "................",
        "................",
        ".....kkkkkk.....",
        ".....k.kk.k.....",
        ".....kkkkkk.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let trophy: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".............yyy",
        ".............yyy",
        "..............y.",
        ".............yyy",
        "................",
        "................",
        "................",
        "................",
    ]
}

private func pixelColor(_ name: String) -> Color {
    switch name {
    case "white": return Color(red: 0.96, green: 0.96, blue: 0.97)
    case "black": return Color(red: 0.17, green: 0.17, blue: 0.21)
    case "brown": return Color(red: 0.60, green: 0.40, blue: 0.20)
    default:      return Color.appColor(named: name)
    }
}

private func pixelShade(_ color: Color, _ factor: CGFloat) -> Color {
    let ui = UIColor(color)
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    ui.getRed(&r, green: &g, blue: &b, alpha: &a)
    return Color(red: Double(min(max(r * factor, 0), 1)),
                 green: Double(min(max(g * factor, 0), 1)),
                 blue: Double(min(max(b * factor, 0), 1)))
}

private func drawPixels(_ ctx: inout GraphicsContext, rows: [String], palette: [Character: Color],
                        origin: CGPoint, unit: CGFloat, bob: Int) {
    for (r, row) in rows.enumerated() {
        let dy = r <= 12 ? bob : 0
        for (c, ch) in row.enumerated() {
            guard ch != ".", let color = palette[ch] else { continue }
            let rect = CGRect(x: origin.x + CGFloat(c) * unit,
                              y: origin.y + CGFloat(r + dy) * unit,
                              width: unit, height: unit)
            ctx.fill(Path(rect), with: .color(color))
        }
    }
}

// MARK: - Sprite awatara (bez tła)
struct PixelAvatarSprite: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 96
    var animated: Bool = true

    var body: some View {
        if animated {
            TimelineView(.animation(minimumInterval: 0.2)) { timeline in
                sprite(time: timeline.date.timeIntervalSinceReferenceDate)
            }
        } else {
            sprite(time: 0)
        }
    }

    private var skin: Color {
        guard let body = equipped[.body] else { return Color(red: 0.90, green: 0.70, blue: 0.52) }
        switch body.colorName {
        case "white", "": return Color(red: 0.99, green: 0.83, blue: 0.70)
        case "brown":     return Color(red: 0.58, green: 0.38, blue: 0.24)
        case "black":     return Color(red: 0.36, green: 0.23, blue: 0.15)
        default:          return Color(red: 0.99, green: 0.83, blue: 0.70)
        }
    }

    private func sprite(time: Double) -> some View {
        let bob = animated ? (Int(time * 1.8) % 2 == 0 ? 0 : 1) : 0
        let blink = animated && time.truncatingRemainder(dividingBy: 3.4) < 0.18
        let skinColor = skin
        let hairColor: Color = equipped[.hair].map { pixelColor($0.colorName) } ?? Color(red: 0.40, green: 0.26, blue: 0.14)

        return Canvas { ctx, canvasSize in
            let unit = max(1, floor(min(canvasSize.width, canvasSize.height) / 16))
            let origin = CGPoint(x: (canvasSize.width - unit * 16) / 2,
                                 y: (canvasSize.height - unit * 16) / 2)

            let bodyPalette: [Character: Color] = [
                "s": skinColor,
                "e": blink ? pixelShade(skinColor, 0.8) : Color(red: 0.12, green: 0.10, blue: 0.15),
                "m": Color(red: 0.65, green: 0.25, blue: 0.25),
                "p": Color(red: 0.98, green: 0.62, blue: 0.62),
            ]
            drawPixels(&ctx, rows: PixelSprites.body, palette: bodyPalette, origin: origin, unit: unit, bob: bob)

            if let pants = equipped[.pants] {
                drawPixels(&ctx, rows: PixelSprites.pants, palette: ["p": pixelColor(pants.colorName)],
                           origin: origin, unit: unit, bob: bob)
            }
            if let shoes = equipped[.shoes] {
                drawPixels(&ctx, rows: PixelSprites.shoes, palette: ["o": pixelColor(shoes.colorName)],
                           origin: origin, unit: unit, bob: bob)
            }
            if let shirt = equipped[.shirt] {
                let c = pixelColor(shirt.colorName)
                drawPixels(&ctx, rows: PixelSprites.shirt, palette: ["h": c, "H": pixelShade(c, 0.78)],
                           origin: origin, unit: unit, bob: bob)
            }

            drawPixels(&ctx, rows: PixelSprites.hair,
                       palette: ["h": hairColor, "H": pixelShade(hairColor, 1.35)],
                       origin: origin, unit: unit, bob: bob)

            if let acc = equipped[.accessory] {
                if acc.symbol == "trophy.fill" {
                    drawPixels(&ctx, rows: PixelSprites.trophy,
                               palette: ["y": Color(red: 0.99, green: 0.80, blue: 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else {
                    drawPixels(&ctx, rows: PixelSprites.glasses,
                               palette: ["k": pixelColor(acc.colorName)],
                               origin: origin, unit: unit, bob: bob)
                }
            }

            if let hat = equipped[.hat] {
                if hat.symbol == "crown.fill" || hat.name.contains("Korona") {
                    drawPixels(&ctx, rows: PixelSprites.crown,
                               palette: ["y": Color(red: 0.99, green: 0.80, blue: 0.20),
                                         "R": Color(red: 0.86, green: 0.20, blue: 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else {
                    let c = pixelColor(hat.colorName)
                    drawPixels(&ctx, rows: PixelSprites.cap,
                               palette: ["c": c, "B": pixelShade(c, 0.7)],
                               origin: origin, unit: unit, bob: bob)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Awatar w kółku (używany w profilu i szatni)
struct AvatarView: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 120

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.55, green: 0.78, blue: 0.98),
                         Color(red: 0.78, green: 0.92, blue: 0.80)],
                startPoint: .top, endPoint: .bottom
            )
            Ellipse()
                .fill(Color.black.opacity(0.18))
                .frame(width: size * 0.5, height: size * 0.07)
                .offset(y: size * 0.40)
            PixelAvatarSprite(equipped: equipped, size: size * 0.9)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 2))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Avatar Dressing Room
struct AvatarDressingRoomView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLayer: AvatarLayer = .shirt
    @State private var equipTick = 0

    private func layerIcon(_ layer: AvatarLayer) -> String {
        switch layer {
        case .body:      return "person.fill"
        case .hair:      return "scissors"
        case .shirt:     return "tshirt.fill"
        case .pants:     return "figure.walk"
        case .shoes:     return "shoeprints.fill"
        case .hat:       return "crown.fill"
        case .accessory: return "eyeglasses"
        }
    }

    private func shopItem(for item: AvatarItem) -> ShopItem? {
        vm.shopItems.first(where: { $0.id == item.shopItemId })
    }

    private func isOwned(_ item: AvatarItem) -> Bool {
        item.shopItemId == nil || shopItem(for: item)?.isPurchased == true
    }

    private var itemsForLayer: [AvatarItem] {
        AvatarItem.allItems.filter { $0.layer == selectedLayer }
    }

    private func preview(for item: AvatarItem) -> [AvatarLayer: AvatarItem] {
        var d: [AvatarLayer: AvatarItem] = [:]
        if let body = vm.profile.equippedAvatar[.body]
            ?? AvatarItem.allItems.first(where: { $0.layer == .body }) {
            d[.body] = body
        }
        if item.layer != .shirt,
           let shirt = AvatarItem.allItems.first(where: { $0.layer == .shirt && $0.shopItemId == nil }) {
            d[.shirt] = shirt
        }
        d[item.layer] = item
        return d
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Podgląd
                ZStack {
                    LinearGradient(
                        colors: [Color.blue.opacity(0.18), Color.purple.opacity(0.14)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    AvatarView(equipped: vm.profile.equippedAvatar, size: 170)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 230)

                // Warstwy
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AvatarLayer.allCases, id: \.self) { layer in
                            FilterChip(label: layer.rawValue, icon: layerIcon(layer), color: .blue,
                                       isSelected: selectedLayer == layer) {
                                selectedLayer = layer
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }

                Divider()

                if itemsForLayer.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("Wkrótce więcej!")
                            .font(.headline)
                        Text("Dla tej części nie ma jeszcze przedmiotów")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(40)
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 14) {
                            if selectedLayer != .body {
                                Button {
                                    vm.unequipAvatar(layer: selectedLayer)
                                    equipTick += 1
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(Color(.systemFill))
                                                .frame(width: 76, height: 76)
                                            Image(systemName: "xmark")
                                                .font(.title2.weight(.bold))
                                                .foregroundStyle(.secondary)
                                        }
                                        Text("Zdejmij")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(PressableStyle())
                            }

                            ForEach(itemsForLayer) { item in
                                itemTile(item)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Szatnia")
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.selection, trigger: equipTick)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }

    private func itemTile(_ item: AvatarItem) -> some View {
        let owned = isOwned(item)
        let selected = vm.profile.equippedAvatar[item.layer]?.id == item.id
        let cost = shopItem(for: item)?.cost

        return Button {
            guard owned else { return }
            vm.equipAvatar(item: item)
            equipTick += 1
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(selected ? Color.blue.opacity(0.18) : Color(.secondarySystemGroupedBackground))
                        .frame(width: 76, height: 76)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(selected ? Color.blue : Color(.separator).opacity(0.4),
                                              lineWidth: selected ? 2.5 : 1)
                        )
                    PixelAvatarSprite(equipped: preview(for: item), size: 64, animated: false)
                        .opacity(owned ? 1 : 0.35)
                    if !owned {
                        Image(systemName: "lock.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.white)
                            .padding(6)
                            .background(Circle().fill(Color.gray))
                    }
                }
                Text(item.name)
                    .font(.caption2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .foregroundColor(owned ? .primary : .secondary)
                if !owned, let cost {
                    Text("🪙 \(cost)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(PressableStyle())
        .disabled(!owned)
    }
}

// MARK: - Wszystkie przedmioty awatara
extension AvatarItem {
    static let allItems: [AvatarItem] = [
        // Domyślne (zawsze dostępne)
        AvatarItem(name: "Białe ciało",       layer: .body,      symbol: "person.fill",     colorName: "white",  shopItemId: nil),
        AvatarItem(name: "Biała koszulka",    layer: .shirt,     symbol: "tshirt.fill",     colorName: "white",  shopItemId: nil),

        // Do kupienia w sklepie
        AvatarItem(name: "Niebieska bluza",   layer: .shirt,     symbol: "tshirt.fill",     colorName: "blue",   shopItemId: AvatarShopIDs.blueShirt),
        AvatarItem(name: "Czerwona koszulka", layer: .shirt,     symbol: "tshirt.fill",     colorName: "red",    shopItemId: AvatarShopIDs.redShirt),
        AvatarItem(name: "Fioletowa bluza",   layer: .shirt,     symbol: "tshirt.fill",     colorName: "purple", shopItemId: AvatarShopIDs.purpleShirt),
        AvatarItem(name: "Czarne spodnie",    layer: .pants,     symbol: "figure.walk",     colorName: "black",  shopItemId: AvatarShopIDs.blackPants),
        AvatarItem(name: "Niebieskie jeansy", layer: .pants,     symbol: "figure.walk",     colorName: "blue",   shopItemId: AvatarShopIDs.blueJeans),
        AvatarItem(name: "Białe buty",        layer: .shoes,     symbol: "shoeprints.fill", colorName: "white",  shopItemId: AvatarShopIDs.whiteShoes),
        AvatarItem(name: "Czerwone buty",     layer: .shoes,     symbol: "shoeprints.fill", colorName: "red",    shopItemId: AvatarShopIDs.redShoes),
        AvatarItem(name: "Czapka z daszkiem", layer: .hat,       symbol: "baseball.fill",   colorName: "black",  shopItemId: AvatarShopIDs.cap),
        AvatarItem(name: "Korona 👑",          layer: .hat,       symbol: "crown.fill",      colorName: "yellow", shopItemId: AvatarShopIDs.crown),
        AvatarItem(name: "Okulary",           layer: .accessory, symbol: "eyeglasses",      colorName: "black",  shopItemId: AvatarShopIDs.glasses),
        AvatarItem(name: "Trofeum",           layer: .accessory, symbol: "trophy.fill",     colorName: "orange", shopItemId: AvatarShopIDs.sword),
    ]
}

// MARK: - ID przedmiotów sklepowych awatara (alias dla zgodności wstecznej)
typealias AvatarShopItems = AvatarShopIDs
