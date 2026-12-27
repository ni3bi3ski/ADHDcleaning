import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Kreator postaci
struct CharacterCreationView: View {
    @ObservedObject var vm: AppViewModel

    @State private var step = 0
    @State private var name = ""
    @State private var race: PlayerRace = .human
    @State private var playerClass: PlayerClass = .warrior
    @State private var skin = "tan"
    @State private var hair = "Krótkie"
    @State private var hairColor = "brown"
    @State private var showLogin = false
    @State private var confirm = false

    private let hairStyles = ["Krótkie", "Kolczaste", "Długie", "Kucyk", "Irokez", "Kok", "Afro", "Bob", "Warkocz", "Loki", "Łysy"]
    private let hairColors = ["brown", "black", "blond", "ginger", "silver", "white", "neonPink", "violet", "aqua", "crimson"]
    private let stepTitles = ["Imię i rasa", "Klasa", "Wygląd", "Podsumowanie"]

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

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
            VStack(spacing: 14) {
                header
                PixelAvatarSprite(equipped: preview, size: 120, animated: true)
                    .frame(width: 120, height: 120)
                    .environment(\.avatarRace, race)
                    .background(Circle().fill(Color.white.opacity(0.08)))
                ScrollView(showsIndicators: false) {
                    stepContent
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }
                footer
            }
            .frame(maxWidth: 560)
            .padding(.vertical, 12)
        }
        .foregroundStyle(Color.white)
        .preferredColorScheme(.dark)
        .onChange(of: race) { _, new in
            if !new.skinOptions.contains(skin) { skin = new.skinOptions[0] }
        }
        .onAppear { skin = race.skinOptions[1 % race.skinOptions.count] }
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
                    vm.createCharacter(name: cleanName, race: race, playerClass: playerClass,
                                       skin: skin, hair: hair, hairColor: hairColor)
                }
            }
            Button("Wróć", role: .cancel) {}
        } message: {
            Text("Imienia, rasy i klasy nie będzie można później zmienić.")
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("Stwórz bohatera").font(.title2.bold())
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.yellow : Color.white.opacity(0.2))
                        .frame(width: i == step ? 28 : 14, height: 6)
                }
            }
            Text(stepTitles[step]).font(.subheadline).foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(.top, 8)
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
        VStack(alignment: .leading, spacing: 10) {
            Text("Jak masz na imię, bohaterze?").font(.headline)
            TextField("Imię (2–16 znaków)", text: $name)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                .autocorrectionDisabled()
                .onChange(of: name) { _, v in
                    if v.count > 16 { name = String(v.prefix(16)) }
                }
            Text("Rasa").font(.headline).padding(.top, 8)
            ForEach(PlayerRace.allCases) { r in
                optionRow(icon: r.icon, title: r.rawValue,
                          subtitle: r.perk + " · +1 " + r.bonusStat.rawValue,
                          selected: race == r) { race = r }
            }
        }
    }

    private var classStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Wybierz klasę").font(.headline)
            ForEach(PlayerClass.allCases, id: \.self) { c in
                optionRow(icon: c.icon, title: c.rawValue,
                          subtitle: c.description + " · +1 " + c.bonusStat.rawValue,
                          selected: playerClass == c) { playerClass = c }
            }
        }
    }

    private var lookStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Skóra").font(.headline)
            if race.skinOptions.count > 1 {
                HStack(spacing: 12) {
                    ForEach(race.skinOptions, id: \.self) { s in
                        swatchButton(skinSwatch(s), selected: skin == s) { skin = s }
                    }
                }
            } else {
                Text("Kolor skóry wynika z rasy: \(race.rawValue).")
                    .font(.footnote).foregroundStyle(Color.white.opacity(0.7))
            }
            Text("Fryzura").font(.headline).padding(.top, 6)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                ForEach(hairStyles, id: \.self) { h in
                    Button { hair = h } label: {
                        Text(h)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(hair == h ? 0.28 : 0.08)))
                            .overlay(Capsule().strokeBorder(hair == h ? Color.yellow.opacity(0.7) : Color.clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Kolor włosów").font(.headline).padding(.top, 6)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(hairColors, id: \.self) { c in
                    swatchButton(swatch(c), selected: hairColor == c) { hairColor = c }
                }
            }
        }
    }

    private var summaryStep: some View {
        VStack(spacing: 10) {
            Text(cleanName.isEmpty ? "Bohater" : cleanName).font(.title.bold())
            Text("\(race.icon) \(race.rawValue) · \(playerClass.icon) \(playerClass.rawValue)")
                .font(.headline)
            Text("Rasa: \(race.perk)").font(.subheadline).foregroundStyle(Color.white.opacity(0.8))
            Text("Klasa: \(playerClass.description)").font(.subheadline).foregroundStyle(Color.white.opacity(0.8))
            Text("Start: +1 \(race.bonusStat.rawValue), +1 \(playerClass.bonusStat.rawValue)")
                .font(.footnote).foregroundStyle(Color.white.opacity(0.6))
            Label("Imię, rasa i klasa będą na stałe.", systemImage: "lock.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.orange)
                .padding(.top, 6)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                if step > 0 {
                    Button("Wstecz") { withAnimation { step -= 1 } }
                        .buttonStyle(.bordered)
                        .tint(.white)
                }
                Button {
                    if step < 3 { withAnimation { step += 1 } } else { confirm = true }
                } label: {
                    Text(step < 3 ? "Dalej" : "Rozpocznij przygodę")
                        .bold()
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .disabled(step == 0 && cleanName.count < 2)
            }
            .padding(.horizontal)
            Button("Mam już konto: zaloguj się") { showLogin = true }
                .font(.footnote)
        }
    }

    private func optionRow(icon: String, title: String, subtitle: String,
                           selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(icon)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.10)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(Color.white.opacity(0.7))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? Color.yellow : Color.white.opacity(0.4))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(selected ? 0.16 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(selected ? Color.yellow.opacity(0.7) : Color.clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func swatchButton(_ color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(selected ? Color.yellow : Color.white.opacity(0.3),
                                               lineWidth: selected ? 3 : 1))
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Edycja wyglądu po utworzeniu postaci
struct AppearanceEditorView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var skin = "tan"
    @State private var hair = "Krótkie"
    @State private var hairColor = "brown"

    private let hairStyles = ["Krótkie", "Kolczaste", "Długie", "Kucyk", "Irokez", "Kok",
                              "Afro", "Bob", "Warkocz", "Loki", "Łysy"]
    private let hairColors = ["brown", "black", "blond", "ginger", "silver", "white",
                              "neonPink", "violet", "aqua", "crimson"]

    private var skinOptions: [String] {
        let opts = vm.profile.race?.skinOptions ?? []
        return opts.isEmpty ? ["pale", "tan"] : opts
    }

    private var preview: [AvatarLayer: AvatarItem] {
        var layers: [AvatarLayer: AvatarItem] = [
            .body: AvatarItem(name: "Ciało", layer: .body, symbol: "person.fill", colorName: skin),
            .hair: AvatarItem(name: hair, layer: .hair, symbol: "comb.fill", colorName: hairColor)
        ]
        if let shirt = vm.profile.equippedAvatar[.shirt] { layers[.shirt] = shirt }
        if let hat = vm.profile.equippedAvatar[.hat] { layers[.hat] = hat }
        if let acc = vm.profile.equippedAvatar[.accessory] { layers[.accessory] = acc }
        return layers
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PixelAvatarSprite(equipped: preview, size: 140, animated: true)
                        .frame(width: 140, height: 140)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }

                Section {
                    if skinOptions.count > 1 {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 10)],
                                  alignment: .leading, spacing: 10) {
                            ForEach(skinOptions, id: \.self) { s in
                                swatch(skinSwatch(s), selected: skin == s) { skin = s }
                            }
                        }
                    } else {
                        Text("Kolor skóry wynika z rasy: \(vm.profile.race?.rawValue ?? "człowiek").")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Skóra")
                }

                Section("Fryzura") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                        ForEach(hairStyles, id: \.self) { h in
                            Button { hair = h } label: {
                                Text(h)
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(hair == h
                                                               ? FocusPalette.action.opacity(0.22)
                                                               : Color.secondary.opacity(0.10)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Kolor włosów") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 10)],
                              alignment: .leading, spacing: 10) {
                        ForEach(hairColors, id: \.self) { c in
                            swatch(swatchColor(c), selected: hairColor == c) { hairColor = c }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Wygląd bohatera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zapisz") {
                        vm.updateAppearance(skin: skin, hair: hair, hairColor: hairColor)
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                skin = vm.profile.equippedAvatar[.body]?.colorName ?? skinOptions.first ?? "tan"
                hair = vm.profile.equippedAvatar[.hair]?.name ?? "Krótkie"
                hairColor = vm.profile.equippedAvatar[.hair]?.colorName ?? "brown"
            }
        }
    }

    private func swatch(_ color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(selected ? FocusPalette.gold : Color.secondary.opacity(0.35),
                                               lineWidth: selected ? 3 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(selected ? "Wybrane" : "Wybierz kolor")
    }

    private func swatchColor(_ n: String) -> Color {
        switch n {
        case "brown":    return Color(red: 0.40, green: 0.26, blue: 0.14)
        case "black":    return Color(red: 0.17, green: 0.17, blue: 0.21)
        case "blond":    return Color(red: 0.95, green: 0.80, blue: 0.40)
        case "ginger":   return Color(red: 0.82, green: 0.38, blue: 0.14)
        case "silver":   return Color(red: 0.78, green: 0.80, blue: 0.86)
        case "white":    return Color(red: 0.96, green: 0.96, blue: 0.97)
        case "neonPink": return Color(red: 0.96, green: 0.45, blue: 0.70)
        case "violet":   return Color(red: 0.60, green: 0.38, blue: 0.85)
        case "aqua":     return Color(red: 0.20, green: 0.72, blue: 0.72)
        case "crimson":  return Color(red: 0.78, green: 0.14, blue: 0.20)
        default:         return .gray
        }
    }

    private func skinSwatch(_ n: String) -> Color {
        switch n {
        case "pale":  return Color(red: 0.99, green: 0.83, blue: 0.70)
        case "tan":   return Color(red: 0.93, green: 0.74, blue: 0.52)
        case "brown": return Color(red: 0.58, green: 0.38, blue: 0.24)
        case "black": return Color(red: 0.36, green: 0.23, blue: 0.15)
        case "green": return Color(red: 0.55, green: 0.78, blue: 0.45)
        case "blue":  return Color(red: 0.62, green: 0.78, blue: 0.95)
        default:      return .gray
        }
    }
}

// MARK: - Karta bohatera (tylko do odczytu)
struct CharacterSheetView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showRPG = false
    @State private var showStory = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HeroAvatarView(vm: vm, size: 120)
                    Button {
                        showRPG = true
                    } label: {
                        Label("Postęp RPG", systemImage: "chart.bar.doc.horizontal")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(FocusPrimaryButtonStyle())

                    Button {
                        showStory = true
                    } label: {
                        Label("Kronika domu", systemImage: "book.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(FocusSecondaryButtonStyle())

                    Text(vm.profile.name).font(.title.bold())
                    if let race = vm.profile.race {
                        infoCard(icon: race.icon, title: "Rasa: \(race.rawValue)",
                                 text: race.perk + " · +1 " + race.bonusStat.rawValue)
                    }
                    infoCard(icon: vm.profile.playerClass.icon,
                             title: "Klasa: \(vm.profile.playerClass.rawValue)",
                             text: vm.profile.playerClass.description + " · +1 " + vm.profile.playerClass.bonusStat.rawValue)
                    Label("Imię, rasa i klasa są na stałe.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Bohater")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showRPG) { RPGSheetView(vm: vm) }
            .sheet(isPresented: $showStory) { StoryView(vm: vm) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private func infoCard(icon: String, title: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(icon).font(.largeTitle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }
}
