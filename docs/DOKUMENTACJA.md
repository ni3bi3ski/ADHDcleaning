# Focus Master — dokumentacja aplikacji

Wersja dokumentu: 1.0
Dotyczy wydania: 1.5.0 (build 1)
Repozytorium: `ni3bi3ski/ADHDcleaning`, gałąź `main`
Autor aplikacji: Jarek Żurawski

## 1. Czym jest aplikacja

Focus Master to grawalizowana aplikacja do organizacji zadań i skupienia, stworzona z myślą o osobach z ADHD. Realizacja codziennych obowiązków przekłada się na rozwój bohatera: doświadczenie, poziomy, złoto, ekwipunek i umiejętności. Aplikacja działa na iPhone'ie, iPadzie oraz na Macu przez Mac Catalyst.

Trzy filary produktu:

- **Zadania i questy** — lista zadań dnia, szybkie akcje, filtry i rozbicie dużych zadań na mniejsze kroki.
- **Gra** — bohater, ekwipunek, sklep, bossowie, osiągnięcia, fabuła i wyzwania tygodnia.
- **Wsparcie** — przypomnienia, powiadomienia, tryb skupienia Pomodoro i czat drużyny.

## 2. Stos technologiczny

| Element | Technologia |
| --- | --- |
| Język i UI | Swift, SwiftUI |
| Stan aplikacji | `@Observable`, `ObservableObject`, Combine |
| Logowanie | Firebase Auth, Sign in with Apple |
| Dane w chmurze | Cloud Firestore |
| Powiadomienia | UserNotifications, Firebase Cloud Messaging |
| Zakupy | StoreKit 2 |
| Ekran blokady | ActivityKit (Live Activity) |
| Assety | pakiety graficzne w `Assets/ui-pack`, Git LFS |
| Minimalny system | iOS 18 / macOS przez Catalyst |

Projekt Xcode: `FocusMaster.xcodeproj`, scheme `aplikacjadonauki`.

## 3. Struktura repozytorium

```
ADHDcleaning/
├── aplikacjadonauki/          # projekt Xcode
│   ├── aplikacjadonauki/      # kod aplikacji (Swift)
│   ├── PomodoroWidget/        # rozszerzenie Live Activity
│   └── FocusMaster.xcodeproj
├── Assets/                    # assety graficzne (LFS)
├── Assets-source/             # źródła assetów
├── Scripts/                   # skrypty pomocnicze
├── Configuration.storekit     # konfiguracja StoreKit do testów
└── LICENSE
```

## 4. Architektura

Aplikacja korzysta z jednego głównego modelu widoku (`AppViewModel`) oraz kilku współdzielonych magazynów stanu dostępnych jako singletony.

| Warstwa | Odpowiedzialność | Pliki |
| --- | --- | --- |
| Wejście | konfiguracja Firebase, powiadomień, motywu | `aplikacjadonaukiApp.swift`, `AppDelegate.swift` |
| Stan | zadania, gra, postęp, ustawienia | `AppViewModel.swift`, `Models.swift`, `GameCore.swift` |
| Nawigacja | pięć zakładek, układ adaptacyjny | `ContentView.swift` |
| Synchronizacja | zapis i odczyt danych konta | `CloudSyncManager.swift` |
| Zakupy | Premium, przywracanie, trial | `SettingsStore.swift`, `AccessGate.swift` |
| Motywy | palety, typografia, odstępy | `DesignTokens.swift`, `FocusTheme.swift`, `KenneyTheme.swift`, `FantasyTheme.swift` |

Zakładki: **Główna**, **Questy**, **Statystyki**, **Sklep**, **Profil**. Na iPadzie i Macu zakładki przechodzą w układ boczny dzięki `.tabViewStyle(.sidebarAdaptable)`.

## 5. Kluczowe moduły

### Zadania i questy
`TasksTabView.swift`, `TaskRowView.swift`, `QuestBreakdown.swift`, `RecommendedTask.swift`

- Lista zadań z filtrami i szybkimi akcjami.
- Rozbicie zadania na mniejsze kroki (Quest Breakdown).
- Rekomendowane zadanie dnia.
- Wiersz zadania z opisem stanu dla VoiceOver.

### Gra i progresja
`GameCore.swift`, `RPGProgression.swift`, `Equipment.swift`, `MissionsAndBoss.swift`, `Rewards.swift`, `Story.swift`

- 30 poziomów doświadczenia.
- Statystyki bohatera rozwijane wraz z poziomem.
- Ekwipunek: sloty, bonusy, przedmioty premium z efektami.
- Umiejętności działające 24 godziny, z plakietką czasu.
- Misje bohatera, bossowie, fabuła i wyzwania tygodnia.
- Kara HP za niewykonane zadania (zmieniona na zaproszenie zamiast kary w nowszych wersjach).

### Sklep
`ShopView.swift`, `PremiumShopItems.swift`, `BulkChests.swift`

- Zakupy za złoto zdobywane w grze.
- Filtry kategorii i oznaczenie „Stać mnie”.
- Paczki skrzyń.
- Animacja zakupu z dźwiękiem i haptyką.

### Skupienie
`Pomodoro.swift`, `PomodoroLive.swift`, `PomodoroActivityAttributes.swift`, `PomodoroWidget/`

- Timer Pomodoro z Live Activity na ekranie blokady i w Dynamic Island.
- Rozszerzenie budowane tylko dla iOS (na Catalyst API wymaga nowszego systemu).

### Czat drużyny
`TeamChat.swift`, `TeamBoss.swift`

- Czat w ramach drużyny identyfikowanej kodem.
- Wiadomości w Firestore: `teams/{KOD}/messages`.
- Filtr wulgaryzmów (`ChatModeration`) działający też na treści przychodzące.
- Zgłaszanie wiadomości do kolekcji `reports` i blokowanie użytkowników lokalnie.
- Kontakt z twórcą z menu czatu.

### Powiadomienia
`NotificationManager.swift`, `SmartNotifications.swift`, `NotificationSettingsSection.swift`, `Reminders.swift`

- Zgoda proszona po drugim ukończonym queście, nie przy pierwszym uruchomieniu.
- Przypomnienia dzienne i inteligentne powiadomienia.
- Tryb ciszy nocnej.
- Push przez FCM, token wypisywany tylko w buildzie Debug.
- Kliknięcie powiadomienia przenosi do właściwej zakładki.

### Konto
`StartLoginView.swift`, `AccountAuthView.swift`, `AppleSignIn.swift`, `AccountDeletion.swift`

- Rejestracja e-mailem lub przez Sign in with Apple.
- Usuwanie konta z poziomu Ustawień.
- Reset sesji przy pierwszej instalacji, także w Release.

## 6. Model danych w Firestore

| Ścieżka | Zawartość |
| --- | --- |
| `users/{uid}` | profil, postęp gry, zadania, ustawienia |
| `teams/{kod}` | dane drużyny |
| `teams/{kod}/messages` | wiadomości czatu |
| `reports` | zgłoszenia wiadomości z czatu |

Dane lokalne trzymane są w `UserDefaults` oraz w App Group `group.pl.jarekzurawski.focusmaster`, współdzielonej z rozszerzeniem widgetu.

## 7. Monetyzacja

- **Premium** to jednorazowy zakup (non-consumable).
- Uprawnienie sprawdzane przez `Transaction.currentEntitlements`, z przywracaniem `AppStore.sync()`.
- **Trial** trwa 7 dni i działa lokalnie, bez udziału StoreKit.
- Po trialu dalsze korzystanie wymaga zakupu; ekran blokady czeka na wynik sprawdzenia zakupu.
- W buildzie Debug `AccessGate` zawsze zwraca `true`, więc blokady Premium testuje się wyłącznie na buildzie Release.

## 8. Prywatność

Manifest `PrivacyInfo.xcprivacy` deklaruje pięć typów danych, wszystkie powiązane z użytkownikiem, bez śledzenia, w celu działania funkcji aplikacji:

- adres e-mail,
- imię,
- identyfikator użytkownika,
- identyfikator urządzenia,
- inne treści tworzone przez użytkownika.

Polityka prywatności: https://jarekzurawski.pl/focusmaster-privacy.html
Regulamin: https://jarekzurawski.pl/focusmaster-terms.html
Kontakt: kontakt@jarekzurawski.pl

## 9. Budowanie i wydawanie

Wersja i numer buildu są ustawiane w `project.pbxproj` dla czterech targetów:

```bash
grep -E "MARKETING_VERSION|CURRENT_PROJECT_VERSION" FocusMaster.xcodeproj/project.pbxproj | sort | uniq -c
```

Build debugowy na symulator:

```bash
xcodebuild -project FocusMaster.xcodeproj -scheme aplikacjadonauki \\
  -configuration Debug \\
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \\
  -derivedDataPath ~/Desktop/DD build 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"
```

Archiwum wydania:

```bash
xcodebuild -project FocusMaster.xcodeproj -scheme aplikacjadonauki \\
  -configuration Release -destination 'generic/platform=iOS' \\
  -archivePath ~/Desktop/FocusMaster.xcarchive archive
```

Proces wydania:

1. Podbij `MARKETING_VERSION` i `CURRENT_PROJECT_VERSION`.
2. Zbuduj archiwum Release i wyślij przez Organizer → Distribute App → App Store Connect.
3. Przetestuj build w TestFlight na prawdziwym urządzeniu.
4. Uzupełnij App Privacy i notatki dla recenzenta.
5. Wyślij do review, a po zatwierdzeniu opublikuj wersję.

## 10. Gałęzie i wersjonowanie

- `main` — gałąź domyślna, stan aktualnie wydanej wersji.
- `release-build-X.Y` — gałęzie wydań, tworzone z `main` przed archiwum.
- `feature/...` — praca nad funkcjami, scalana do `main` przez pull request.
- Tagi `vX.Y.Z` oznaczają dokładny kod wydania.

## 11. Znane ograniczenia

- Trial nie jest produktem w App Store Connect, więc nie jest rozliczany przez Apple.
- Reguły bezpieczeństwa Firestore nie są wersjonowane w repozytorium i wymagają ręcznej weryfikacji w konsoli.
- Live Activity nie działa na Mac Catalyst.
- Haptyka i część animacji są wyłączone na Macu.
- Tryb ciemny interfejsu jest wymuszony na jasny; ciemny motyw występuje tylko w motywie Fantasy.

## 12. Kierunki rozwoju

- Produkt subskrypcyjny lub trial po stronie StoreKit.
- Dalsze rozszerzanie fabuły i bossów drużynowych.
- Eksport statystyk i integracja z Kalendarzem.
- Automatyczne testy reguł Firestore i UI.
