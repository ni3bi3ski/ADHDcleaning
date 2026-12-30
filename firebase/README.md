# Liga znajomych – backend (Firebase, plan Spark)

Projekt Firebase: `adhdcleaning-5bf36`. Bez Cloud Functions, więc nie jest potrzebny plan Blaze.

## Model danych

- `leagues/{KOD}` – `name`, `memberUids` (lista UID, max 20), `maxMembers` (20), `createdAt`.
  `KOD` to 8 losowych znaków z alfabetu `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`. Kod jest jednocześnie
  identyfikatorem dokumentu i zaproszeniem. Nie da się listować lig.
- `leagues/{KOD}/members/{uid}` – `nick`, `weekId` (np. `2026-W53`), `weeklyExp`, `level`,
  `streak`, `appearance`, `joinedAt`, `updatedAt`.
- `users/{uid}.leagueId` – ustawiane przez aplikację po dołączeniu i czyszczone po wyjściu.

## Operacje po stronie aplikacji (WriteBatch)

- Utworzenie: wygeneruj kod, sprawdź czy dokument nie istnieje, potem w jednej paczce:
  utwórz `leagues/{KOD}` z `memberUids: [uid]`, utwórz `members/{uid}` (`weeklyExp: 0`),
  ustaw `users/{uid}.leagueId`.
- Dołączenie: pobierz `leagues/{KOD}`; w jednej paczce zaktualizuj `memberUids` (dopisz swój UID
  na końcu), utwórz `members/{uid}`, ustaw `users/{uid}.leagueId`.
- Wyjście: w jednej paczce usuń swój UID z `memberUids`, usuń `members/{uid}`, usuń pole
  `users/{uid}.leagueId`. Jeśli jesteś ostatni, usuń dokument ligi.
- Przed usunięciem konta `AccountDeletion.swift` powinien wykonać wyjście z ligi.

## Reguły Firestore

Dopisz zawartość `league.rules.fragment` do istniejących reguł w konsoli Firebase
(Firestore → Reguły) i sprawdź w Playground: dołączenie, wyjście, zapis własnego wyniku,
zapis cudzego wyniku (ma być odrzucony), próba listowania lig (ma być odrzucona).

## Ograniczenia

- Limit jednej ligi na gracza pilnuje aplikacja, nie serwer.
- Nie ma właściciela ani wyrzucania członków. Kod traktuj jak hasło do grupy.
- Limit 500 punktów na jedną aktualizację `weeklyExp` jest umowny.
