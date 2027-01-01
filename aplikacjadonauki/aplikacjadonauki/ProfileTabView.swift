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
    @State private var showMood = false

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.l) {

                    profileHeroCard
                        .padding(.horizontal, FocusSpace.l)
                    AttributesCard(vm: vm)
                        .padding(.horizontal, FocusSpace.l)
                    moodCard
                        .padding(.horizontal, FocusSpace.l)
                    collectionSection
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
            .sheet(isPresented: $showMood) { moodSheet }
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

    private var profileHeroCard: some View {
        VStack(spacing: 0) {
            HeroScene(vm: vm, showsAvatar: true, clipsToCard: false, sceneHeight: 190)
            heroCard
        }
        .frame(maxWidth: 560)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 6) {
                heroIconButton("pencil", label: L10n.name("Edytuj profil")) {
                    showEditProfile = true
                }
                heroIconButton("gearshape.fill", label: L10n.name("Ustawienia")) {
                    showSettings = true
                }
                heroIconButton("tshirt.fill", label: L10n.name("Szatnia awatara")) {
                    showDressingRoom = true
                }
                heroIconButton("backpack.fill", label: L10n.name("Ekwipunek")) {
                    showEquipment = true
                }
                heroIconButton("pawprint.fill", label: L10n.name("Pety")) {
                    showPets = true
                }
            }
            .padding(10)
        }
    }

    private func heroIconButton(_ icon: String, label: String,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Color.black.opacity(0.28)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(vm.isMasterLevel ? "MAX" : "LVL \(vm.level)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(accent.gradient))

                Text(L10n.name(vm.profile.name))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(FocusPalette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 0)
            }

            HStack(spacing: 6) {
                Button { showTitlePicker = true } label: {
                    HStack(spacing: 4) {
                        Text(L10n.name(vm.profile.displayTitle))
                            .font(FocusType.metaStrong)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(accent.opacity(0.13)))
                }
                .buttonStyle(.plain)
                .accessibilityHint(L10n.name("Zmienia tytuł bohatera"))

                Button { showCharacterSheet = true } label: {
                    Text(classLine)
                        .font(FocusType.metaStrong)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(FocusPalette.text)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(FocusPalette.progressTrack))
                }
                .buttonStyle(.plain)
                .accessibilityHint(L10n.name("Otwiera kartę bohatera"))

                Spacer(minLength: 0)
            }

            if !vm.profile.bio.isEmpty {
                Text(vm.profile.bio)
                    .font(.caption)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 3) {
                KenneyProgressBar(progress: vm.isMasterLevel ? 1 : vm.levelProgress,
                                  tint: accent, height: 6)
                HStack {
                    Text(vm.isMasterLevel
                         ? L10n.name("Maksymalny poziom")
                         : (L10n.isEnglish
                            ? "\(Int(vm.levelProgress * 100))% to level \(vm.level + 1)"
                            : "\(Int(vm.levelProgress * 100))% do poziomu \(vm.level + 1)"))
                        .font(.caption2)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Spacer()
                    if !vm.isMasterLevel {
                        Text(L10n.isEnglish ? "\(xpRemaining) XP to go" : "jeszcze \(xpRemaining) XP")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, FocusSpace.m)
        .padding(.vertical, FocusSpace.s)
    }

    private var classLine: String {
        (vm.profile.race.map { $0.icon + " " + $0.localizedName + " · " } ?? "")
            + vm.profile.playerClass.icon + " " + vm.profile.playerClass.localizedName
    }

    // MARK: - Nastrój

    private var moodCard: some View {
        Button {
            HapticManager.impact(.light)
            showMood = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                if let mood = vm.currentMood {
                    MoodIconView(mood: mood, size: 36)
                        .frame(width: 40, height: 40)
                } else {
                    Image(systemName: "face.smiling")
                        .font(.title2)
                        .foregroundStyle(accent)
                        .frame(width: 40, height: 40)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.name("Jak się czujesz?"))
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                    Text(vm.currentMood.map { L10n.name($0.rawValue) } ?? L10n.name("Dotknij, aby zapisać nastrój"))
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                Spacer(minLength: FocusSpace.s)
                Image(systemName: "chevron.right")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .kenneyCard(accent: accent, padding: FocusSpace.m)
        .accessibilityLabel(L10n.isEnglish ? "Mood: \(vm.currentMood.map { L10n.name($0.rawValue) } ?? "not logged")" : "Nastrój: \(vm.currentMood.map { L10n.name($0.rawValue) } ?? "nie zapisano")")
    }

    private var moodSheet: some View {
        VStack(spacing: FocusSpace.l) {
            Text(L10n.name("Jak się dziś czujesz?"))
                .font(FocusType.section)
            HStack(spacing: FocusSpace.s) {
                ForEach(MoodLevel.allCases) { mood in
                    Button {
                        vm.logMood(mood)
                        showMood = false
                    } label: {
                        MoodIconView(mood: mood, size: 44)
                            .frame(width: 56, height: 56)
                            .background {
                                if vm.currentMood == mood {
                                    Circle().fill(accent.opacity(0.25))
                                }
                            }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(L10n.name(mood.rawValue))
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KenneyBackground(accent: accent))
        .presentationDetents([.height(190)])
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
                    Text(L10n.name("Ukończ zadania, żeby odblokować pierwsze osiągnięcie."))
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
            Text(L10n.name("Kolekcja"))
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.textSecondary)
                .padding(.horizontal, FocusSpace.l + FocusSpace.xs)
            achievementsPreview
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


    private var petsSubtitle: String {
        let pets = vm.profile.pets
        if pets.isEmpty { return L10n.name("Kup pierwszego peta w Sklepie") }
        if pets.contains(where: { $0.isOnExpedition && $0.expeditionReady }) { return L10n.name("Wyprawa wróciła, odbierz nagrodę") }
        return L10n.isEnglish ? "\(pets.count) · feeding and expeditions" : "\(pets.count) · karmienie i wyprawy"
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
                        Text(L10n.name("Nie masz jeszcze peta. Kupisz go w Sklepie, w kategorii Pety."))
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
            .navigationTitle(L10n.name("Pety"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.name("Gotowe")) { dismiss() }.bold()
                }
            }
        }
    }

    private func petRow(_ pet: Pet) -> some View {
        HStack(spacing: 12) {
            PixelPetView(name: pet.name, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.name(pet.name))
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
                        Button(L10n.name("Odbierz")) {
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
                    Button(L10n.isEnglish ? "Feed · 5 " : "Nakarm · 5 ") { vm.feedPet(pet) }
                        .buttonStyle(.bordered)
                        .disabled(vm.gold < 5)
                    Button(L10n.name("Wyprawa 8h")) { vm.sendPetOnExpedition(pet) }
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

extension PlayerRace {
    var localizedName: String {
        guard L10n.isEnglish else { return rawValue }
        switch self {
        case .human:  return "Human"
        case .elf:    return "Elf"
        case .dwarf:  return "Dwarf"
        case .orc:    return "Orc"
        case .triton: return "Triton"
        }
    }
}

extension PlayerClass {
    var localizedName: String {
        guard L10n.isEnglish else { return rawValue }
        switch self {
        case .warrior: return "Warrior"
        case .mage:    return "Mage"
        case .rogue:   return "Rogue"
        case .cleric:  return "Cleric"
        case .ranger:  return "Ranger"
        }
    }
}

extension PlayerRace {
    var localizedBonusText: String {
        guard L10n.isEnglish else { return realBonusText }
        switch self {
        case .human:  return "+5% XP and +5% gold per task"
        case .elf:    return "+15% XP for Focus tasks"
        case .dwarf:  return "+15% gold for Kitchen tasks"
        case .orc:    return "+15% XP for Fitness tasks"
        case .triton: return "+10% gold per task"
        }
    }
}

extension PlayerClass {
    var localizedBonusText: String {
        guard L10n.isEnglish else { return realBonusText }
        switch self {
        case .warrior: return "+20% XP in Kitchen and Fitness"
        case .mage:    return "+30% XP in Focus and Bedroom"
        case .rogue:   return "15% chance for double gold"
        case .cleric:  return "+2 HP for Health and Fitness"
        case .ranger:  return "+10% XP and gold with a 3-week streak"
        }
    }
    var localizedHpPenaltyText: String {
        guard L10n.isEnglish else { return hpPenaltyText }
        switch self {
        case .warrior: return "Missed task: −3 HP"
        case .cleric:  return "Missed task: −2 HP"
        default:       return "Missed task: −5 HP"
        }
    }
}

extension RacialAbility {
    var localizedTitle: String {
        guard L10n.isEnglish else { return title }
        switch self {
        case .adaptability: return "Adaptability"
        case .focusTrance:  return "Focus Trance"
        case .stoneGrit:    return "Stone Grit"
        case .fury:         return "Fury"
        case .tide:         return "Tide"
        }
    }
    var localizedDetail: String {
        guard L10n.isEnglish else { return detail }
        switch self {
        case .adaptability: return "Once a day: +20 XP unconditionally."
        case .focusTrance:  return "Once a day: +30 XP if you complete a Pomodoro session."
        case .stoneGrit:    return "Once a day: +15 gold and +10 HP."
        case .fury:         return "Once a day: your next task gives double XP."
        case .tide:         return "Once a day: +25 gold."
        }
    }
}

extension Specialization {
    var localizedTitle: String {
        guard L10n.isEnglish else { return title }
        switch self {
        case .guardian: return "Guardian"; case .berserker: return "Berserker"
        case .archivist: return "Archivist"; case .alchemist: return "Alchemist"
        case .shadow: return "Shadow"; case .treasurer: return "Treasurer"
        case .healer: return "Healer"; case .zealot: return "Zealot"
        case .tracker: return "Tracker"; case .beastmaster: return "Beastmaster"
        }
    }
    var localizedDetail: String {
        guard L10n.isEnglish else { return detail }
        switch self {
        case .guardian: return "HP penalties halved."
        case .berserker: return "+25% XP when your streak is 5 or more."
        case .archivist: return "+15% XP in Bedroom and Focus."
        case .alchemist: return "+20% gold per task."
        case .shadow: return "+15% chance for double gold."
        case .treasurer: return "+15% gold per task."
        case .healer: return "+1 HP for every completed task."
        case .zealot: return "+20% XP in Health and Fitness."
        case .tracker: return "+15% XP when your streak is 3 or more."
        case .beastmaster: return "Pets give an extra +2 XP."
        }
    }
}
