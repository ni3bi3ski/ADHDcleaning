import SwiftUI

// MARK: - Odstęp pod HUD i przyciski zakładek (HUD-bez-naglowkow)
var hudTopInset: CGFloat {
    UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64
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
    @State private var showEditProfile  = false
    @State private var showSettings     = false
    @State private var showDressingRoom = false
    @State private var showTitlePicker  = false
    @State private var showCharacterSheet = false

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroCard
                    characterSection
                    achievementsPreview
                    petsCard
                    accountSection
                }
                .padding(.top, hudTopInset)
                .padding(.bottom, 12)
            }
            .background(AppBackground(accent: accent))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAchievements) { AchievementsView(vm: vm) }
            .sheet(isPresented: $showEquipment) { EquipmentView(vm: vm) }
            .sheet(isPresented: $showEditProfile)  { EditProfileView(vm: vm) }
            .sheet(isPresented: $showSettings)     { SettingsView(settings: settings, vm: vm) }
            .sheet(isPresented: $showDressingRoom) { AvatarDressingRoomView(vm: vm) }
            .sheet(isPresented: $showTitlePicker)  { TitlePickerView(vm: vm) }
            .sheet(isPresented: $showCharacterSheet) { CharacterSheetView(vm: vm) }
            .sensoryFeedback(.selection, trigger: vm.currentMood)
        }
    }

    // MARK: - Hero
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
        VStack(spacing: 14) {
            ZStack(alignment: .bottom) {
                ZStack {
                    PulseRing(color: accent)
                        .frame(width: 120, height: 120)
                    Circle()
                        .stroke(ringStyle, lineWidth: 5)
                        .frame(width: 120, height: 120)
                    HeroAvatarView(vm: vm, size: 96)
                }
                Text(vm.isMasterLevel ? "MAX" : "LVL \(vm.level)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(accent.gradient))
                    .shadow(color: accent.opacity(0.4), radius: 6, x: 0, y: 3)
                    .offset(y: 12)
            }
            .padding(.bottom, 10)

            Text(vm.profile.name)
                .font(.title.weight(.bold))

            HStack(spacing: 8) {
                Button { showTitlePicker = true } label: {
                    HStack(spacing: 5) {
                        Text(vm.profile.displayTitle)
                            .font(.footnote.weight(.semibold))
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(accent.opacity(0.13)))
                }
                .buttonStyle(PressableStyle())

                Button { showCharacterSheet = true } label: {
                    Text((vm.profile.race.map { $0.icon + " " + $0.rawValue + " · " } ?? "") + vm.profile.playerClass.icon + " " + vm.profile.playerClass.rawValue)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundColor(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color(.systemFill)))
                }
                .buttonStyle(PressableStyle())
            }

            if !vm.profile.bio.isEmpty {
                Text(vm.profile.bio)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.systemFill))
                        Capsule()
                            .fill(LinearGradient(colors: [accent, accent.opacity(0.65)],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * (vm.isMasterLevel ? 1 : vm.levelProgress))
                            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: vm.levelProgress)
                    }
                }
                .frame(height: 10)

                HStack {
                    Text("\(vm.experience) XP łącznie")
                    Spacer()
                    Text(vm.isMasterLevel ? "Poziom MAX 🏆" : "Jeszcze \(xpRemaining) XP do poziomu \(vm.level + 1)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .foregroundColor(vm.playerHP < 30 ? .red : .green)
                    .font(.subheadline)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.systemFill))
                        Capsule()
                            .fill(vm.playerHP < 30 ? Color.red : Color.green)
                            .frame(width: geo.size.width * CGFloat(max(0, min(vm.playerHP, 100))) / 100)
                            .animation(.spring(response: 0.5), value: vm.playerHP)
                    }
                }
                .frame(height: 8)
                Text("\(vm.playerHP)/100")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .card(accent: accent, padding: 20)
        .padding(.horizontal)
    }

    // MARK: - Postać
    private var characterSection: some View {
        VStack(spacing: 0) {
            characterRow(icon: "tshirt.fill", color: .teal, title: "Szatnia awatara",
                         subtitle: "\(vm.profile.equippedAvatar.keys.filter { $0 != .body }.count) elementów ubrania") {
                showDressingRoom = true
            }
            Divider().padding(.leading, 62)
            characterRow(icon: "crown.fill", color: .purple, title: "Tytuł",
                         subtitle: vm.profile.displayTitle) {
                showTitlePicker = true
            }
            Divider().padding(.leading, 62)
            characterRow(icon: "shield.lefthalf.filled", color: .orange, title: "Klasa",
                         subtitle: (vm.profile.race.map { $0.rawValue + " · " } ?? "") + vm.profile.playerClass.icon + " " + vm.profile.playerClass.rawValue) {
                showCharacterSheet = true
            }
            Divider().padding(.leading, 62)
            characterRow(icon: "backpack.fill", color: .brown, title: "Ekwipunek",
                         subtitle: "\(equipment.owned.count) przedmiotów") {
                showEquipment = true
            }
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
        .padding(.horizontal)
    }

    private func characterRow(icon: String, color: Color, title: String, subtitle: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 9).fill(color.gradient))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundColor(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Osiągnięcia
    private var achievementsPreview: some View {
        let recent = Array(vm.unlockedAchievements
            .sorted { ($0.unlockedDate ?? .distantPast) > ($1.unlockedDate ?? .distantPast) }
            .prefix(5))
        return Button { showAchievements = true } label: {
            VStack(spacing: 12) {
                HStack {
                    Label("Osiągnięcia", systemImage: "trophy.fill")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    Text("\(vm.unlockedAchievements.count)/\(vm.achievements.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                }
                ProgressView(
                    value: Double(vm.unlockedAchievements.count),
                    total: Double(max(vm.achievements.count, 1))
                )
                .tint(.yellow)

                if recent.isEmpty {
                    Text("Ukończ zadania, żeby odblokować pierwsze osiągnięcie!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: 10) {
                        ForEach(recent) { ach in
                            Image(systemName: ach.icon)
                                .font(.title3)
                                .foregroundStyle(Color.white)
                                .frame(width: 46, height: 46)
                                .background(Circle().fill(ach.swiftUIColor.gradient))
                                .shadow(color: ach.swiftUIColor.opacity(0.35), radius: 5, x: 0, y: 3)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .card(accent: .yellow)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Pety (karmienie i wyprawy)
    @ViewBuilder
    private var petsCard: some View {
        if !vm.profile.pets.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Label("Twoje pety", systemImage: "pawprint.fill")
                    .font(.headline)
                ForEach(vm.profile.pets) { pet in
                    TimelineView(.periodic(from: .now, by: 20)) { _ in
                        petRow(pet)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(accent: .pink)
            .padding(.horizontal)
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
                ProgressView(value: Double(min(max(pet.hp, 0), 100)), total: 100)
                    .tint(.pink)
            }
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                if pet.isOnExpedition {
                    if pet.expeditionReady {
                        Button("Odbierz") {
                            vm.claimExpeditionReward(pet)
                            if let reward = vm.lastClaimedExpeditionReward {
                                GameStore.shared.showToast("🐾 \(pet.name): \(reward)")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    } else if let end = pet.expeditionEndTime {
                        Text("🗺️ \(end, style: .timer)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Button("Nakarm · 5 🪙") { vm.feedPet(pet) }
                        .buttonStyle(.bordered)
                        .disabled(vm.gold < 5)
                    Button("Wyprawa 8h") { vm.sendPetOnExpedition(pet) }
                        .buttonStyle(.bordered)
                }
            }
            .controlSize(.small)
        }
    }

    // MARK: - Konto (edycja profilu i ustawienia)
    private var accountSection: some View {
        VStack(spacing: 0) {
            characterRow(icon: "pencil", color: accent, title: "Edytuj profil",
                         subtitle: "Imię, opis, kolor") {
                showEditProfile = true
            }
            Divider().padding(.leading, 62)
            characterRow(icon: "gearshape.fill", color: .gray, title: "Ustawienia",
                         subtitle: "Synchronizacja, dźwięk, motyw") {
                showSettings = true
            }
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
        .padding(.horizontal)
    }
}
