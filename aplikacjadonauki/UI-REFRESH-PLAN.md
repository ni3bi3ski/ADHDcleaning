# UI Refresh — plan wdrożenia (warstwa prezentacji)

Branch: `ui/readability-refresh` (z `dev-1.0.1`)
Cel: czytelniejszy UI przy zachowaniu klimatu gry. Bez zmian w logice, modelach, synchronizacji i API.

## Co jest na tym branchu
- `DesignTokens.swift` — addytywny plik z tokenami: skala `DS` (spacing/radius/size/layout), typografia Dynamic Type (`Font.ds*`), `Color(light:dark:)`, `dsReadableOn`, `DSPalette` + `EnvironmentKey`, `dsTheme(accent:fantasy:)`, `DSCardModifier` / `.dsCard`, `DSPrimaryButtonStyle`, `DSSecondaryButtonStyle`, `DSProgressBar`, `dsDecorative()`.
- Bez modyfikacji istniejących plików. Kompiluje się obok obecnego design systemu (`.card`, `PressableStyle` zostają).

## Kolejne PR-y

| # | PR | Rozmiar | Ryzyko | Zależności |
|---|---|---|---|---|
| 1 | Reduce Motion i `Calm` w `ConfettiBurst`, `GainPop`, `EmberField`, `TitleScreen` | S | Niskie | – |
| 2 | Wpięcie `.dsTheme` w `ContentView` + `.card` jako wrapper na `DSCardModifier` | M | Średnie (globalny wygląd kart) | DesignTokens |
| 3 | Kontrast: `dsReadableOn` w `FilterChip`, `nowCard`, `claimBar`, kapsule XP; koniec `.tertiary` na treści | S | Niskie | 2 |
| 4 | `TaskRowView` v2 (a11y, Dynamic Type, bez `.caption2`) | M | Niskie | 2 |
| 5 | `HomeTab.swift` v2 (wydzielenie z `ContentView`, usunięcie martwego `showShop`) | M | Średnie | 2, 4 |
| 6 | `GameLayer`: brak auto-sheeta nagród przy każdym `.active` | S | Średnie (zachowanie) | 5 |
| 7 | `TasksTabView`: wydzielenie `AddTaskView`/`RandomQuestView`, jeden `ForEach`, picker zamiast chipów, szybkie dodawanie | L | Średnie | 4 |
| 8 | `FeedbackCenter` — jedna kolejka powiadomień/toastów | L | Wysokie (wiele flag) | 2, 5 |
| 9 | `GameHUD` odchudzony + Reduce Transparency + VO | M | Średnie | 2 |
| 10 | Stats / Shop / Profil — tokeny, stany puste, dostępność | L | Średnie | 2, 4 |
| 11 | Tryb spokojny w UI + teksty kar („Dziennik”) | S–M | Niskie | 8 |

## Zasady
- Każdy PR: build + Accessibility Inspector + Dynamic Type XXL + VoiceOver + Reduce Motion.
- Zero nowych zależności.
- Fantasy zostaje jako skóra (powierzchnie, ramki, akcent), nie struktura.

## Do weryfikacji w kodzie (założenia)
- Definicje `HUDPlacement` i `FantasyPalette` (używane w `DesignTokens.swift`).
- API startu w `PomodoroEngine` (skrót Pomodoro do 1 tapnięcia).
- Zawartość `StatsTabView`, `ShopView`, `ProfileTabView`, `MissionsAndBoss`, `Tutorial`, `CharacterViews`.
