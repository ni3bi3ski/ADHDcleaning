import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Kreator postaci
struct CharacterCreationView: View {
    @ObservedObject var vm: AppViewModel
    var editing: Bool = false
    @Environment(\.dismiss) private var dismiss

    @State private var step = 0
    @State private var name = ""
    @State private var race: PlayerRace = .human
    @State private var playerClass: PlayerClass = .warrior
    @State private var skin = "tan"
    @State private var hair = "Krótkie"
    @State private var hairColor = "brown"
    @State private var showLogin = false
    @State private var confirm = false
    @State private var gender: PlayerGender = .female

    private let hairStyles = ["Krótkie", "Kolczaste", "Długie", "Kucyk", "Irokez", "Kok", "Afro", "Bob", "Warkocz", "Loki", "Łysy"]
    private let hairColors = ["brown", "black", "blond", "ginger", "silver", "white", "neonPink", "violet", "aqua", "crimson"]
    private let stepTitles = ["Imię i rasa", "Klasa", "Wygląd", "Podsumowanie"]

    private var isExisting: Bool { vm.profile.totalTasksCompleted > 0 || vm.experience > 0 }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canContinue: Bool { step > 0 || cleanName.count >= 2 }

    private var preview: [AvatarLayer: AvatarItem] {
        [
            .body:  AvatarItem(name: "Ciało", layer: .body, symbol: "person.fill", colorName: skin),
            .hair:  AvatarItem(name: hair, layer: .hair, symbol: "comb.fill", colorName: hairColor),
            .shirt: AvatarItem(name: "Biała koszulka", layer: .shirt, symbol: "tshirt.fill", colorName: "white")
        ]
    }

    private func swatch(_ n: String) -> Color {
        switch n {
        case "pale":   return Color(red: 0.99, green: 0.83, blue: 0.70)
        case "tan":    return Color(red: 0.93, green: 0.74, blue: 0.52)
        case "brown":  return Color(red: 0.40, green: 0.26, blue: 0.14)
        case "black":  return Color(red: 0.17, green: 0.17, blue: 0.21)
        case "green":  return Color(red: 0.55, green: 0.78, blue: 0.45)
        case "blue":   return Color(red: 0.62, green: 0.78, blue: 0.95)
        case "blond":  return Color(red: 0.95, green: 0.80, blue: 0.40)
        case "ginger": return Color(red: 0.82, green: 0.38, blue: 0.14)
        case "silver": return Color(red: 0.78, green: 0.80, blue: 0.86)
        case "white":  return Color(red: 0.96, green: 0.96, blue: 0.97)
        case "neonPink": return Color(red: 0.96, green: 0.45, blue: 0.70)
        case "violet":   return Color(red: 0.60, green: 0.38, blue: 0.85)
        case "aqua":     return Color(red: 0.20, green: 0.72, blue: 0.72)
        case "crimson":  return Color(red: 0.78, green: 0.14, blue: 0.20)
        default:       return Color.gray
        }
    }

    private func skinSwatch(_ n: String) -> Color {
        switch n {
        case "brown": return Color(red: 0.58, green: 0.38, blue: 0.24)
        case "black": return Color(red: 0.36, green: 0.23, blue: 0.15)
        default:      return swatch(n)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.09, blue: 0.20), Color.black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: FocusSpace.m) {
                progressHeader

                PixelAvatarHD(equipped: preview, size: 120, animated: true, gender: gender)
                    .frame(width: 130, height: 130)
                    .environment(\.avatarRace, race)
                    .background(Circle().fill(Color.white.opacity(0.08)))
                    .accessibilityHidden(true)

                ScrollView(showsIndicators: false) {
                    stepContent
                        .padding(.horizontal, FocusSpace.l)
                        .padding(.bottom, FocusSpace.s)
                }

                footer
            }
            .frame(maxWidth: 560)
            .padding(.vertical, FocusSpace.s)
        }
        .foregroundStyle(Color.white)
        .preferredColorScheme(.dark)
        .onChange(of: race) { _, new in
            if !new.skinOptions.contains(skin) { skin = new.skinOptions[0] }
        }
        .onAppear {
            if isExisting {
                if cleanName.isEmpty { name = vm.profile.name }
                playerClass = vm.profile.playerClass
                if let r = vm.profile.race { race = r }
                let opts = race.skinOptions
                if let s = vm.profile.equippedAvatar[.body]?.colorName, opts.contains(s) {
                    skin = s
                } else {
                    skin = opts[1 % opts.count]
                }
                if let h = vm.profile.equippedAvatar[.hair] { hair = h.name; hairColor = h.colorName }
            } else {
                skin = race.skinOptions[1 % race.skinOptions.count]
            }
        }
        .onAppear {
            if editing {
                if name.isEmpty { name = vm.profile.name }
                gender = vm.profile.gender
            }
        }
        .sheet(isPresented: $showLogin) {
            NavigationStack {
                Form { AccountSyncSection(vm: vm) }
                    .navigationTitle("Logowanie")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Zamknij") { showLogin = false }
                        }
                    }
            }
        }
        .confirmationDialog("Utworzyć bohatera?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Tak, tworzę „\(cleanName)”") {
                SoundManager.shared.playMagic()
                withAnimation {
                    if editing {
                        vm.updateAppearance(skin: skin, hair: hair, hairColor: hairColor, gender: gender)
                    } else if isExisting {
                        vm.finalizeExistingCharacter(name: cleanName, race: race,
                                                     skin: skin, hair: hair, hairColor: hairColor,
                                                     gender: gender)
                    } else {
                        vm.createCharacter(name: cleanName, race: race, playerClass: playerClass,
                                           skin: skin, hair: hair, hairColor: hairColor,
                                           gender: gender)
                    }
                }
                if editing { dismiss() }
            }
            Button("Wróć", role: .cancel) {}
        } message: {
            Text("Imienia, rasy i klasy nie będzie można później zmienić.")
        }
    }

    // MARK: - Postęp

    private var progressHeader: some View {
        VStack(spacing: FocusSpace.s) {
            Text("Krok \(step + 1) z 4")
                .font(FocusType.metaStrong)
                .foregroundStyle(Color.white.opacity(0.6))

            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.yellow : Color.white.opacity(0.2))
                        .frame(width: i == step ? 28 : 14, height: 6)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Krok \(step + 1) z 4: \(stepTitles[step])")

            Text(stepTitles[step])
                .font(.title3.weight(.bold))
        }
        .padding(.top, FocusSpace.s)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0:  identityStep
        case 1:  classStep
        case 2:  lookStep
        default: summaryStep
        }
    }

    private var identityStep: some View {
        VStack(alignment: .leading, spacing: FocusSpace.m) {
            Text("Jak masz na imię, bohaterze?")
                .font(FocusType.section)

            VStack(alignment: .leading, spacing: 4) {
                TextField("Imię (2–16 znaków)", text: $name)
                    .padding(FocusSpace.m)
                    .background(RoundedRectangle(cornerRadius: FocusRadius.control)
                        .fill(Color.white.opacity(0.10)))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.words)
                    .onChange(of: name) { _, v in
                        if v.count > 16 { name = String(v.prefix(16)) }
                    }
                Text(cleanName.count < 2
                     ? "Wpisz co najmniej 2 znaki, żeby przejść dalej."
                     : "\(cleanName.count)/16 znaków")
                    .font(FocusType.meta)
                    .foregroundStyle(cleanName.count < 2 ? Color.orange : Color.white.opacity(0.55))
            }

            Text("Płeć")
                .font(FocusType.section)
                .padding(.top, FocusSpace.s)

            Picker("Płeć", selection: $gender) {
                ForEach(PlayerGender.allCases, id: \.self) { g in
                    Text(g.label).tag(g)
                }
            }
            .pickerStyle(.segmented)

            Text("Rasa")
                .font(FocusType.section)
                .padding(.top, FocusSpace.s)

            ForEach(PlayerRace.allCases) { r in
                optionRow(icon: r.icon, title: r.localizedName,
                          subtitle: r.localizedBonusText + " · +1 " + L10n.name(r.bonusStat.rawValue),
                          selected: race == r) { race = r }
            }
        }
    }

    private var classStep: some View {
        VStack(alignment: .leading, spacing: FocusSpace.m) {
            Text("Wybierz klasę")
                .font(FocusType.section)
            Text("Klasa wpływa na to, jaki sprzęt daje Ci większy bonus.")
                .font(FocusType.meta)
                .foregroundStyle(Color.white.opacity(0.65))

            if isExisting {
                optionRow(icon: playerClass.icon, title: playerClass.localizedName,
                          subtitle: playerClass.localizedBonusText + (L10n.isEnglish ? " · class stays the same" : " · klasa zostaje bez zmian"),
                          selected: true) {}
                Label("Twoja klasa jest już związana z postępem, więc jej nie zmieniasz.",
                      systemImage: "lock.fill")
                    .font(FocusType.meta)
                    .foregroundStyle(Color.orange)
            } else {
                ForEach(PlayerClass.allCases, id: \.self) { c in
                    optionRow(icon: c.icon, title: c.localizedName,
                              subtitle: c.localizedBonusText + " · +1 " + L10n.name(c.bonusStat.rawValue),
                              selected: playerClass == c) { playerClass = c }
                }
            }
        }
    }

    private var lookStep: some View {
        VStack(alignment: .leading, spacing: FocusSpace.m) {
            Text("Kolor skóry")
                .font(FocusType.section)

            if race.skinOptions.count > 1 {
                HStack(spacing: FocusSpace.m) {
                    ForEach(race.skinOptions, id: \.self) { s in
                        swatchButton(skinSwatch(s), label: s, selected: skin == s) { skin = s }
                    }
                }
            } else {
                Text(L10n.isEnglish ? "Skin color is determined by race: \(race.localizedName)." : "Kolor skóry wynika z rasy: \(race.rawValue).")
                    .font(FocusType.meta)
                    .foregroundStyle(Color.white.opacity(0.7))
            }

            Text("Fryzura")
                .font(FocusType.section)
                .padding(.top, FocusSpace.s)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: FocusSpace.s)],
                      spacing: FocusSpace.s) {
                ForEach(hairStyles, id: \.self) { h in
                    Button { hair = h } label: {
                        Text(L10n.name(h))
                            .font(FocusType.metaStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, FocusSpace.s)
                            .background(Capsule().fill(Color.white.opacity(hair == h ? 0.28 : 0.08)))
                            .overlay(Capsule().strokeBorder(hair == h ? Color.yellow.opacity(0.7) : Color.clear,
                                                            lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(hair == h ? [.isSelected] : [])
                }
            }

            Text("Kolor włosów")
                .font(FocusType.section)
                .padding(.top, FocusSpace.s)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: FocusSpace.s)],
                      spacing: FocusSpace.s) {
                ForEach(hairColors, id: \.self) { c in
                    swatchButton(swatch(c), label: c, selected: hairColor == c) { hairColor = c }
                }
            }

            HStack(spacing: FocusSpace.s) {
                Button { randomizeLook() } label: {
                    Label("Losuj wygląd", systemImage: "dice.fill")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(.yellow)

                Button { resetLook() } label: {
                    Label("Resetuj", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
            .padding(.top, FocusSpace.s)
        }
    }

    private func randomizeLook() {
        skin = race.skinOptions.randomElement() ?? skin
        hair = hairStyles.randomElement() ?? hair
        hairColor = hairColors.randomElement() ?? hairColor
        HapticManager.impact(.light)
    }

    private func resetLook() {
        skin = race.skinOptions[1 % race.skinOptions.count]
        hair = "Krótkie"
        hairColor = "brown"
        HapticManager.impact(.light)
    }

    private var summaryStep: some View {
        VStack(spacing: FocusSpace.m) {
            Text(cleanName.isEmpty ? "Bohater" : cleanName)
                .font(.title.bold())

            Text("\(race.icon) \(race.localizedName) · \(playerClass.icon) \(playerClass.localizedName)")
                .font(.headline)

            VStack(alignment: .leading, spacing: FocusSpace.s) {
                summaryLine(L10n.isEnglish ? "Race" : "Rasa", race.localizedBonusText)
                summaryLine(L10n.isEnglish ? "Class" : "Klasa", playerClass.localizedBonusText)
                summaryLine("Start", isExisting
                            ? "+1 \(L10n.name(race.bonusStat.rawValue))"
                            : "+1 \(L10n.name(race.bonusStat.rawValue)), +1 \(L10n.name(playerClass.bonusStat.rawValue))")
                summaryLine(L10n.isEnglish ? "Power" : "Moc", race.ability.localizedTitle + ": " + race.ability.localizedDetail)
                summaryLine(L10n.isEnglish ? "Look" : "Wygląd", "\(L10n.name(hair)), \(L10n.isEnglish ? "hair" : "włosy"): \(hairColor), \(L10n.isEnglish ? "skin" : "skóra"): \(skin)")
            }
            .padding(FocusSpace.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: FocusRadius.card)
                .fill(Color.white.opacity(0.08)))

            Label("Imię, rasa i klasa będą na stałe.", systemImage: "lock.fill")
                .font(FocusType.metaStrong)
                .foregroundStyle(Color.orange)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private func summaryLine(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: FocusSpace.s) {
            Text(title)
                .font(FocusType.metaStrong)
                .foregroundStyle(Color.white.opacity(0.6))
                .frame(width: 62, alignment: .leading)
            Text(value)
                .font(FocusType.meta)
                .foregroundStyle(Color.white.opacity(0.9))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var footer: some View {
        VStack(spacing: FocusSpace.s) {
            HStack(spacing: FocusSpace.s) {
                if step > 0 {
                    Button("Wstecz") {
                        withAnimation(.snappy) { step -= 1 }
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                    .frame(minWidth: 88, minHeight: 44)
                }

                Button {
                    if step < 3 {
                        withAnimation(.snappy) { step += 1 }
                    } else {
                        if editing {
                            vm.updateAppearance(skin: skin, hair: hair, hairColor: hairColor, gender: gender)
                            dismiss()
                        } else {
                            confirm = true
                        }
                    }
                } label: {
                    Text(step < 3 ? "Dalej" : "Rozpocznij przygodę")
                        .bold()
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .disabled(!canContinue)
            }
            .padding(.horizontal, FocusSpace.l)

            Button("Mam już konto: zaloguj się") { showLogin = true }
                .font(FocusType.meta)
        }
    }

    private func optionRow(icon: String, title: String, subtitle: String,
                           selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: FocusSpace.m) {
                Text(icon)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.10)))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(FocusType.bodyStrong)
                    Text(subtitle)
                        .font(FocusType.meta)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: FocusSpace.s)

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.yellow : Color.white.opacity(0.4))
            }
            .padding(FocusSpace.m)
            .frame(minHeight: 64)
            .background(RoundedRectangle(cornerRadius: FocusRadius.control)
                .fill(Color.white.opacity(selected ? 0.16 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: FocusRadius.control)
                .strokeBorder(selected ? Color.yellow.opacity(0.7) : Color.clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func swatchButton(_ color: Color, label: String, selected: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 44, height: 44)
                .overlay(Circle().strokeBorder(selected ? Color.yellow : Color.white.opacity(0.3),
                                               lineWidth: selected ? 3 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

// MARK: - Karta bohatera (tylko do odczytu)
struct CharacterSheetView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var equipment = EquipmentStore.shared
    @Environment(\.dismiss) private var dismiss

    private var cls: PlayerClass { vm.profile.playerClass }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.l) {
                    HeroAvatarView(vm: vm, size: 130)
                        .accessibilityHidden(true)

                    VStack(spacing: 4) {
                        Text(L10n.name(vm.profile.name))
                            .font(.title.bold())
                            .foregroundStyle(FocusPalette.text)
                        Text("Poziom \(vm.level)")
                            .font(FocusType.metaStrong)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }

                    bonusRow

                    VStack(spacing: FocusSpace.s) {
                        if let race = vm.profile.race {
                            infoCard(icon: race.icon,
                                     title: L10n.isEnglish ? "Race: \(race.localizedName)" : "Rasa: \(race.rawValue)",
                                     text: race.localizedBonusText + " · +1 " + L10n.name(race.bonusStat.rawValue))
                        }
                        infoCard(icon: vm.profile.playerClass.icon,
                                 title: L10n.isEnglish ? "Class: \(vm.profile.playerClass.localizedName)" : "Klasa: \(vm.profile.playerClass.rawValue)",
                                 text: vm.profile.playerClass.localizedBonusText + " · +1 " + L10n.name(vm.profile.playerClass.bonusStat.rawValue))
                    }

                    equippedCard

                    Label("Imię, rasa i klasa są na stałe.", systemImage: "lock.fill")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                .padding(FocusSpace.l)
            }
            .background(KenneyBackground(accent: .orange))
            .navigationTitle("Bohater")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private var bonusRow: some View {
        let b = equipment.bonuses(for: cls)
        let xp = Int((b.xp * 100).rounded())
        let gold = Int((b.gold * 100).rounded())

        return HStack(spacing: FocusSpace.s) {
            bonusTile(icon: "star.fill", value: "+\(xp)%", label: "XP", tint: .purple)
            bonusTile(icon: "dollarsign.circle.fill", value: "+\(gold)%", label: "Gold", tint: .orange)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.isEnglish ? "Equipment bonus: plus \(xp) percent XP, plus \(gold) percent gold" : "Bonus ze sprzętu: plus \(xp) procent XP, plus \(gold) procent złota")
    }

    private func bonusTile(icon: String, value: String, label: String, tint: Color) -> some View {
        HStack(spacing: FocusSpace.s) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(FocusPalette.text)
                Text(label)
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(FocusSpace.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(tint.opacity(0.10))
        }
    }

    private var equippedCard: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text("Założony sprzęt")
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)

            ForEach(EquipSlot.allCases) { slot in
                let item = equipment.equippedItem(slot)
                HStack(spacing: FocusSpace.m) {
                    Text(item?.icon ?? slot.icon)
                        .font(.body)
                        .frame(width: 32)
                    Text(L10n.name(slot.title))
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.textSecondary)
                        .frame(width: 70, alignment: .leading)
                    Text(item == nil ? L10n.name("Puste") : L10n.name(item!.name))
                        .font(FocusType.body)
                        .foregroundStyle(item == nil ? FocusPalette.textSecondary : FocusPalette.text)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if let item {
                        Text(L10n.name(item.bonusText(for: cls)))
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                }
                .frame(minHeight: 40)
                .accessibilityElement(children: .combine)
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
    }

    private func infoCard(icon: String, title: String, text: String) -> some View {
        HStack(spacing: FocusSpace.m) {
            Text(icon)
                .font(.largeTitle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(FocusType.bodyStrong)
                    .foregroundStyle(FocusPalette.text)
                Text(text)
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .accessibilityElement(children: .combine)
    }
}
