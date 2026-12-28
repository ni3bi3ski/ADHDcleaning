import SwiftUI

// MARK: - Odstęp pod HUD i przyciski zakładek (HUD tylko na Głównej)
var hudTopInset: CGFloat {
    UIDevice.current.userInterfaceIdiom == .pad ? 8 : 8
}

struct TabTitleHeader<Trailing: View>: View {
    let title: String
    let trailing: () -> Trailing

    init(title: String, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.trailing = trailing
    }

    var body: some View {
        HStack {
            if !title.isEmpty {
                Text(title)
                    .font(.largeTitle.weight(.bold))
            }
            Spacer()
            trailing()
        }
        .padding(.horizontal, 20)
    }
}

extension TabTitleHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title, trailing: { EmptyView() })
    }
}

struct ProfileTabView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore
    @ObservedObject private var equipment = EquipmentStore.shared

    @State private var showAchievements = false
    @State private var showEquipment    = false
    @State private var showPets         = false
    @State private var showEditProfile  = false
    @State private var showSettings     = false
    @State private var showDressingRoom = false
    @State private var showTitlePicker  = false
    @State private var showCharacterSheet = false
    @State private var showRooms          = false
    @State private var showWeekSummary    = false

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.l) {
                    TabTitleHeader(title: "Profil") {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.title3)
                                .foregroundStyle(FocusPalette.textSecondary)
                                .frame(width: FocusSpace.touch, height: FocusSpace.touch)
                        }
                        .accessibilityLabel("Ustawienia")
                    }

                    HeroScene(vm: vm, showsAvatar: false)
                        .frame(maxWidth: 560)
                    heroCard
                    AttributesCard(vm: vm)
                        .padding(.horizontal, FocusSpace.l)
                    statsRow
                    collectionSection
                    characterSection
                    accountSection
                }
                .padding(.top, hudTopInset)
                .padding(.bottom, 170)
            }
            .background(KenneyBackground(accent: accent))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAchievements) { AchievementsView(vm: vm) }
            .sheet(isPresented: $showEquipment) { EquipmentView(vm: vm) }
            .sheet(isPresented: $showPets) { PetsView(vm: vm) }
            .sheet(isPresented: $showEditProfile)  { EditProfileView(vm: vm) }
            .sheet(isPresented: $showSettings)     { SettingsView(settings: settings, vm: vm) }
            .sheet(isPresented: $showDressingRoom) { AvatarDressingRoomView(vm: vm) }
            .sheet(isPresented: $showTitlePicker)  { TitlePickerView(vm: vm) }
            .sheet(isPresented: $showCharacterSheet) { CharacterSheetView(vm: vm) }
            .sheet(isPresented: $showRooms) { RoomsView(vm: vm) }
            .sheet(isPresented: $showWeekSummary) { WeekSummaryView(vm: vm) }
            .sensoryFeedback(.selection, trigger: vm.currentMood)
        }
    }

    // MARK: - Pierścień i XP

    private var ringStyle: AnyShapeStyle {
        if vm.isMasterLevel {
            return AnyShapeStyle(AngularGradient(
                colors: [.red, .orange, .yellow, .green, .blue, .purple, .red],
                center: .center))
        }
        return AnyShapeStyle(Color.appColor(named: PlayerProfile.frameColor(for: vm.level)))
    }

    private var xpRemaining: Int {
        vm.isMasterLevel ? 0 : max(0, Int((Double(vm.xpForNextLevel) * (1 - vm.levelProgress)).rounded(.up)))
    }

    private var heroCard: some View {
        VStack(spacing: FocusSpace.m) {
            ZStack(alignment: .bottom) {
                ZStack {
                    PulseRing(color: accent)
                        .frame(width: 120, height: 120)
                    Circle()
                        .stroke(ringStyle, lineWidth: 5)
                        .frame(width: 120, height: 120)
                    HeroAvatarView(vm: vm, size: 96)
                }
                Text(vm.isMasterLevel ? "MAX" : "POZIOM \(vm.level)")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, FocusSpace.m)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(accent.gradient))
                    .offset(y: 12)
            }
            .padding(.bottom, FocusSpace.s)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(vm.profile.name), poziom \(vm.level)")

            Text(vm.profile.name)
                .font(.title.weight(.bold))
                .foregroundStyle(FocusPalette.text)

            HStack(spacing: FocusSpace.s) {
                Button { showTitlePicker = true } label: {
                    HStack(spacing: 5) {
                        Text(vm.profile.displayTitle)
                            .font(FocusType.metaStrong)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, FocusSpace.m)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(accent.opacity(0.13)))
                }
                .buttonStyle(PressableStyle())
                .accessibilityHint("Zmienia tytuł bohatera")

                Button { showCharacterSheet = true } label: {
                    Text(classLine)
                        .font(FocusType.metaStrong)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(FocusPalette.text)
                        .padding(.horizontal, FocusSpace.m)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(FocusPalette.progressTrack))
                }
                .buttonStyle(PressableStyle())
                .accessibilityHint("Otwiera kartę bohatera")
            }

            if !vm.profile.bio.isEmpty {
                Text(vm.profile.bio)
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 4) {
                KenneyProgressBar(progress: vm.isMasterLevel ? 1 : vm.levelProgress,
                                  tint: accent, height: 8)
                HStack {
                    Text(vm.isMasterLevel ? "Maksymalny poziom" : "\(Int(vm.levelProgress * 100))% do poziomu \(vm.level + 1)")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Spacer()
                    if !vm.isMasterLevel {
                        Text("jeszcze \(xpRemaining) XP")
                            .font(FocusType.metaStrong)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(vm.isMasterLevel
                                ? "Maksymalny poziom"
                                : "Do następnego poziomu brakuje \(xpRemaining) punktów doświadczenia")
        }
        .frame(maxWidth: .infinity)
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .padding(.horizontal, FocusSpace.l)
    }

    private var classLine: String {
        (vm.profile.race.map { $0.icon + " " + $0.rawValue + " · " } ?? "")
            + vm.profile.playerClass.icon + " " + vm.profile.playerClass.rawValue
    }

    // MARK: - Statystyki

    private var statsRow: some View {
        HStack(spacing: FocusSpace.s) {
            statTile(value: "\(vm.unlockedAchievements.count)", label: "osiągnięcia",
                     icon: "trophy.fill", tint: .yellow)
            statTile(value: "\(equipment.owned.count)", label: "przedmioty",
                     icon: "backpack.fill", tint: .brown)
            statTile(value: "\(vm.profile.pets.count)", label: "pety",
                     icon: "pawprint.fill", tint: .pink)
        }
        .padding(.horizontal, FocusSpace.l)
    }

    private func statTile(value: String, label: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.footnote.weight(.bold))
                .foregroundStyle(tint)
            Text(value)
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)
            Text(label)
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(value) \(label)")
    }

    // MARK: - Kolekcja

    private var achievementsPreview: some View {
        let recent = Array(vm.unlockedAchievements
            .sorted { ($0.unlockedDate ?? .distantPast) > ($1.unlockedDate ?? .distantPast) }
            .prefix(5))
        return Button { showAchievements = true } label: {
            VStack(spacing: FocusSpace.s) {
                HStack {
                    Label("Osiągnięcia", systemImage: "trophy.fill")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                    Spacer()
                    Text("\(vm.unlockedAchievements.count)/\(vm.achievements.count)")
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                KenneyProgressBar(progress: Double(vm.unlockedAchievements.count) / Double(max(vm.achievements.count, 1)),
                                  tint: .yellow, height: 8)

                if recent.isEmpty {
                    Text("Ukończ zadania, żeby odblokować pierwsze osiągnięcie.")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: FocusSpace.s) {
                        ForEach(recent) { ach in
                            Image(systemName: ach.icon)
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(Color.white)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(ach.swiftUIColor.gradient))
                                .accessibilityLabel(ach.title)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(FocusSpace.l)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .fill(FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .strokeBorder(FocusPalette.border, lineWidth: 1)
            }
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal, FocusSpace.l)
    }

    private var collectionSection: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text("Kolekcja")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.textSecondary)
                .padding(.horizontal, FocusSpace.l + FocusSpace.xs)
            achievementsPreview
        }
    }

    // MARK: - Postać

    private var characterSection: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text("Postać")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.textSecondary)
                .padding(.horizontal, FocusSpace.l + FocusSpace.xs)

            VStack(spacing: 0) {
                characterRow(icon: "tshirt.fill", color: .teal, title: "Szatnia awatara",
                             subtitle: "\(vm.profile.equippedAvatar.keys.filter { $0 != .body }.count) elementów ubrania") {
                    showDressingRoom = true
                }
                Divider().padding(.leading, 62)
                characterRow(icon: "backpack.fill", color: .brown, title: "Ekwipunek",
                             subtitle: "\(equipment.owned.count) przedmiotów · \(equipment.owned.filter { equipment.equipped.values.contains($0.id) }.count) założone") {
                    showEquipment = true
                }
                Divider().padding(.leading, 62)
                characterRow(icon: "pawprint.fill", color: .pink, title: "Pety",
                             subtitle: petsSubtitle) {
                    showPets = true
                }
                Divider().padding(.leading, 62)
                characterRow(icon: "house.fill", color: .green, title: "Pokoje",
                             subtitle: roomsSubtitle) {
                    showRooms = true
                }
                Divider().padding(.leading, 62)
                characterRow(icon: "chart.bar.fill", color: .purple, title: "Twój tydzień",
                             subtitle: "Podsumowanie i udostępnianie") {
                    showWeekSummary = true
                }
            }
            .padding(.vertical, FocusSpace.xs)
            .background { ProfileSectionBackground() }
            .padding(.horizontal, FocusSpace.l)
        }
    }

    private func characterRow(icon: String, color: Color, title: String, subtitle: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 34, height: 34)
                    .background {
                        Image("kenneyButtonSquare")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.85)
                            .colorMultiply(color)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                    Text(subtitle)
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: FocusSpace.s)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, FocusSpace.m)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
    }

    // MARK: - Konto

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text("Konto")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.textSecondary)
                .padding(.horizontal, FocusSpace.l + FocusSpace.xs)

            VStack(spacing: 0) {
                characterRow(icon: "pencil", color: accent, title: "Edytuj profil",
                             subtitle: "Imię, opis, kolor") {
                    showEditProfile = true
                }
                Divider().padding(.leading, 62)
                characterRow(icon: "gearshape.fill", color: .gray, title: "Ustawienia",
                             subtitle: "Wygląd, przypomnienia, konto") {
                    showSettings = true
                }
            }
            .padding(.vertical, FocusSpace.xs)
            .background { ProfileSectionBackground() }
            .padding(.horizontal, FocusSpace.l)
        }
    }

    private var roomsSubtitle: String {
        let rooms = vm.profile.rooms
        if rooms.isEmpty { return "Dodaj pierwsze pomieszczenie" }
        return vm.canAddRoom ? "\(rooms.count) pomieszczeń" : "\(rooms.count) · limit darmowej wersji"
    }

    private var petsSubtitle: String {
        let pets = vm.profile.pets
        if pets.isEmpty { return "Kup pierwszego peta w Sklepie" }
        if pets.contains(where: { $0.isOnExpedition && $0.expeditionReady }) { return "Wyprawa wróciła, odbierz nagrodę" }
        return "\(pets.count) · karmienie i wyprawy"
    }
}

// MARK: - Pety (karmienie i wyprawy)
struct PetsView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if vm.profile.pets.isEmpty {
                        Text("Nie masz jeszcze peta. Kupisz go w Sklepie, w kategorii Pety.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(24)
                    }
                    ForEach(vm.profile.pets) { pet in
                        TimelineView(.periodic(from: .now, by: 20)) { _ in
                            petRow(pet)
                                .kenneyCard(accent: .pink, padding: 12)
                        }
                    }
                }
                .padding(16)
            }
            .background(KenneyBackground(accent: .pink))
            .navigationTitle("Pety")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }

    private func petRow(_ pet: Pet) -> some View {
        HStack(spacing: 12) {
            PixelPetView(name: pet.name, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(pet.name)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                Text("Lvl \(pet.level) · \(pet.hp)/100 HP")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                KenneyProgressBar(progress: Double(min(max(pet.hp, 0), 100)) / 100, tint: .pink, height: 8)
            }
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                if pet.isOnExpedition {
                    if pet.expeditionReady {
                        Button("Odbierz") {
                            vm.claimExpeditionReward(pet)
                            if let reward = vm.lastClaimedExpeditionReward {
                                GameStore.shared.showToast("\(pet.name): \(reward)")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    } else if let end = pet.expeditionEndTime {
                        Text("\(end, style: .timer)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Button("Nakarm · 5 ") { vm.feedPet(pet) }
                        .buttonStyle(.bordered)
                        .disabled(vm.gold < 5)
                    Button("Wyprawa 8h") { vm.sendPetOnExpedition(pet) }
                        .buttonStyle(.bordered)
                }
            }
            .controlSize(.small)
        }
    }
}

// MARK: - Tło sekcji profilu
private struct ProfileSectionBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(FocusPalette.surface)
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(0.12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .shadow(color: KenneyTheme.shadow(for: colorScheme), radius: 8, x: 0, y: 3)
    }
}

// MARK: - Pokoje
struct RoomsView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    counterCard
                    if vm.profile.rooms.isEmpty {
                        Text("Dodaj pomieszczenia, które sprzątasz: kuchnia, łazienka, salon.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(20)
                    }
                    ForEach(vm.profile.rooms) { room in
                        HStack(spacing: 12) {
                            Image(systemName: room.icon)
                                .font(.title3)
                                .foregroundStyle(Color.green)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color.green.opacity(0.15)))
                            Text(room.name).font(.subheadline.weight(.semibold))
                            Spacer()
                            Button(role: .destructive) { vm.removeRoom(room) } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                        .kenneyCard(accent: .green, padding: 12)
                    }
                    addCard
                }
                .padding(16)
            }
            .background(KenneyBackground(accent: .green))
            .navigationTitle("Pokoje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
            .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
        }
    }

    private var counterCard: some View {
        let limit = vm.roomsLimit
        return HStack {
            Label("Pomieszczenia", systemImage: "house.fill").font(.headline)
            Spacer()
            KenneyStatusBadge(text: limit == Int.max ? "\(vm.profile.rooms.count) / bez limitu" : "\(vm.profile.rooms.count) / \(limit)",
                              color: vm.canAddRoom ? .green : .orange)
        }
        .kenneyCard(accent: .green, padding: 12)
    }

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Nazwa pomieszczenia", text: $name)
                .textFieldStyle(.roundedBorder)
            if vm.canAddRoom {
                KenneyPrimaryButton(title: "Dodaj pokój", color: .green) {
                    if vm.addRoom(name: name) { name = "" }
                }
            } else {
                Text("Osiągnięto limit 3 pokoi w wersji darmowej.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                KenneyPrimaryButton(title: "Odblokuj pełną wersję", color: .blue) {
                    showPaywall = true
                }
            }
        }
        .kenneyCard(accent: .green, padding: 12)
    }
}
