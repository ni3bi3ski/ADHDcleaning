import SwiftUI

// MARK: - Własny nagłówek zakładek (HUD zasłania systemowy pasek nawigacji)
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
            Text(title)
                .font(.largeTitle.weight(.bold))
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

    @State private var showShop         = false
    @State private var showAchievements = false
    @State private var showEditProfile  = false
    @State private var showResetAlert   = false
    @State private var showSettings     = false
    @State private var showDressingRoom = false
    @State private var showTitlePicker  = false
    @State private var showClassPicker  = false
    @State private var showCharacterSheet = false

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TabTitleHeader(title: "Profil") {
                        HStack(spacing: 16) {
                            Button { showSettings = true } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.title2).foregroundColor(.secondary)
                            }
                            .accessibilityLabel("Ustawienia")
                            Button { showEditProfile = true } label: {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.title2).foregroundColor(accent)
                            }
                            .accessibilityLabel("Edytuj profil")
                        }
                    }
                    heroCard
                    statTiles
                    characterSection
                    attributesCard
                    challengeSection
                    weekCard
                    achievementsPreview
                    petsCard
                    moodSection
                    shopButton
                    settingsButton
                    editProfileButton
                    dangerZone
                }
                .padding(.top, hudTopInset)
                .padding(.bottom, 12)
            }
            .background(AppBackground(accent: accent))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showShop)         { ShopView(vm: vm) }
            .sheet(isPresented: $showAchievements) { AchievementsView(vm: vm) }
            .sheet(isPresented: $showEditProfile)  { EditProfileView(vm: vm) }
            .sheet(isPresented: $showSettings)     { SettingsView(settings: settings, vm: vm) }
            .sheet(isPresented: $showDressingRoom) { AvatarDressingRoomView(vm: vm) }
            .sheet(isPresented: $showTitlePicker)  { TitlePickerView(vm: vm) }
            .sheet(isPresented: $showClassPicker)  { ClassPickerView(vm: vm) }
            .sheet(isPresented: $showCharacterSheet) { CharacterSheetView(vm: vm) }
            .alert("Reset wszystkiego?", isPresented: $showResetAlert) {
                Button("Resetuj", role: .destructive) { vm.resetAll() }
                Button("Anuluj", role: .cancel) {}
            } message: {
                Text("Stracisz cały postęp, XP, gold i osiągnięcia. Nie można cofnąć!")
            }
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

    // MARK: - Kafelki statystyk
    private var statTiles: some View {
        HStack(spacing: 10) {
            statTile(icon: "checkmark.circle.fill", color: .green,
                     value: "\(vm.profile.totalTasksCompleted)", label: "Zadań")
            statTile(icon: "flame.fill", color: .orange,
                     value: "\(vm.streak)", label: "Seria tyg.")
            statTile(icon: "dollarsign.circle.fill", color: .yellow,
                     value: "\(vm.gold)", label: "Gold")
            statTile(icon: "star.fill", color: .purple,
                     value: "\(vm.level)", label: "Poziom")
        }
        .padding(.horizontal)
    }

    private func statTile(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(color.gradient))
            Text(value)
                .font(.title3.weight(.heavy))
                .contentTransition(.numericText())
                .animation(.snappy, value: value)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: color.opacity(0.14), radius: 8, x: 0, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(color.opacity(0.18), lineWidth: 1)
        )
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

    // MARK: - Atrybuty
    private var attributesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Atrybuty", systemImage: "chart.bar.xaxis")
                    .font(.headline)
                Spacer()
                if vm.profile.pointsToAllocate > 0 {
                    Text("+\(vm.profile.pointsToAllocate) pkt do rozdania")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.orange.opacity(0.14)))
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(PlayerStat.allCases, id: \.self) { stat in
                    let value = vm.profile.stats[stat] ?? 1
                    VStack(spacing: 4) {
                        Text(stat.icon).font(.title3)
                        Text("\(value)").font(.headline.weight(.heavy))
                        Text(stat.rawValue)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        ProgressView(value: Double(min(value, 10)), total: 10)
                            .tint(accent)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accent.opacity(0.08))
                    )
                }
            }
        }
        .card(accent: accent)
        .padding(.horizontal)
    }

    // MARK: - Wyzwanie
    @ViewBuilder
    private var challengeSection: some View {
        if let challenge = vm.weeklyChallenge {
            WeeklyChallengeCardView(challenge: challenge)
                .padding(.horizontal)
        }
    }

    // MARK: - Ostatnie 7 dni
    private var weekCard: some View {
        let activity = vm.profile.last7DaysActivity
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ostatnie 7 dni", systemImage: "calendar.badge.checkmark")
                    .font(.headline)
                Spacer()
                Text("\(activity.filter { $0 }.count)/7")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(accent)
            }
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let active = i < activity.count ? activity[i] : false
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(active ? AnyShapeStyle(accent.gradient) : AnyShapeStyle(Color(.systemFill)))
                                .frame(width: 34, height: 34)
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Color.white)
                            }
                        }
                        Text(dayLabel(for: i))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            if vm.profile.consecutiveDailyDays > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill").foregroundColor(.orange).font(.caption)
                    Text("Seria dzienna: \(vm.profile.consecutiveDailyDays) dni")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text("Rekord: \(vm.profile.longestStreak)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .card(accent: accent)
        .padding(.horizontal)
    }

    private func dayLabel(for index: Int) -> String {
        let days = ["Pn", "Wt", "Śr", "Cz", "Pt", "Sb", "Nd"]
        let today = Calendar.current.component(.weekday, from: Date())
        let todayIdx = (today + 5) % 7
        let dayIdx = (todayIdx - 6 + index + 7) % 7
        return days[dayIdx]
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

    // MARK: - Pety
    @ViewBuilder
    private var petsCard: some View {
        if !vm.profile.pets.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("Twoje pety", systemImage: "pawprint.fill")
                    .font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(vm.profile.pets) { pet in
                            VStack(spacing: 4) {
                                PixelPetView(name: pet.name, size: 48)
                                Text(pet.name)
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                                Text("Lvl \(pet.level)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(accent)
                            }
                            .frame(width: 92)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(accent.opacity(0.09))
                            )
                        }
                    }
                }
            }
            .card(accent: .pink)
            .padding(.horizontal)
        }
    }

    // MARK: - Nastrój
    private var moodSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Jak się czujesz?", systemImage: "face.smiling")
                .font(.headline)
            HStack(spacing: 8) {
                ForEach(MoodLevel.allCases) { mood in
                    let selected = vm.currentMood == mood
                    Button { vm.logMood(mood) } label: {
                        VStack(spacing: 4) {
                            Text(mood.rawEmoji)
                                .font(.title2)
                                .scaleEffect(selected ? 1.2 : 1)
                            Text(mood.rawValue)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(selected ? Color.primary : Color.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selected ? accent.opacity(0.16) : Color(.systemFill))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(selected ? accent.opacity(0.5) : Color.clear, lineWidth: 1.5)
                        )
                        .animation(.snappy, value: selected)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: accent)
        .padding(.horizontal)
    }

    // MARK: - Sklep
    private var shopButton: some View {
        Button { showShop = true } label: {
            HStack(spacing: 14) {
                Text("🛍️")
                    .font(.title2)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.purple.opacity(0.14)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sklep").font(.headline).foregroundColor(.primary)
                    Text("Wydaj \(vm.gold) 🪙 na nagrody")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .card(accent: .purple)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Ustawienia
    private var settingsButton: some View {
        Button { showSettings = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.gray.gradient))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ustawienia").font(.headline).foregroundColor(.primary)
                    Text("Synchronizacja, dźwięk, motyw").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .card(accent: .gray)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Edycja profilu
    private var editProfileButton: some View {
        Button { showEditProfile = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "pencil")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(accent.gradient))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Edytuj profil").font(.headline).foregroundColor(.primary)
                    Text("Imię, opis, kolor").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .card(accent: accent)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Reset
    private var dangerZone: some View {
        Button { showResetAlert = true } label: {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.red)
                Text("Resetuj wszystko")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.red)
                Spacer()
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.red.opacity(0.07)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.red.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
        .padding(.bottom, 32)
    }
}
