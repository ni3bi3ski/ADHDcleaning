import SwiftUI

struct EditProfileView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name  = ""
    @State private var emoji = ""
    @State private var showAppearance = false

    private let avatarOptions = ["🧹", "🧙", "🦸", "🐱", "🐶", "🦊", "🐉", "🤖", "👾", "🌟"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if vm.profile.characterCreated == true {
                        LabeledContent("Imię bohatera", value: vm.profile.name)
                    } else {
                        TextField("Twoja nazwa", text: $name)
                    }
                } header: {
                    Text("Nazwa gracza")
                } footer: {
                    if vm.profile.characterCreated == true {
                        Text("Imienia, rasy i klasy nie można zmienić.")
                    }
                }
                Section("Avatar") {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible()), count: 5),
                        spacing: 12
                    ) {
                        ForEach(avatarOptions, id: \.self) { av in
                            Button { emoji = av } label: {
                                Text(av)
                                    .font(.largeTitle)
                                    .padding(8)
                                    .background(
                                        Circle().fill(emoji == av
                                                       ? Color.blue.opacity(0.2)
                                                       : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                if vm.profile.characterCreated == true {
                    Section("Wygląd") {
                        Button {
                            showAppearance = true
                        } label: {
                            Label("Zmień fryzurę i kolory", systemImage: "paintpalette.fill")
                        }
                    }
                }
                Section("Tytuł") {
                    Picker("Wybierz tytuł", selection: Binding(
                        get: { vm.profile.selectedTitle ?? vm.profile.earnedTitle },
                        set: { vm.profile.selectedTitle = $0 }
                    )) {
                        ForEach(vm.profile.unlockedTitles, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAppearance) { AvatarDressingRoomView(vm: vm) }
            .navigationTitle("Edytuj profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zapisz") {
                        if !name.isEmpty { vm.updatePlayerName(name) }
                        if !emoji.isEmpty { vm.updatePlayerAvatar(emoji) }
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                name  = vm.profile.name
                emoji = vm.profile.avatarEmoji
            }
        }
    }
}
