# Liga znajomych – backend (Firebase)

Projekt Firebase: `adhdcleaning-5bf36`. Region funkcji: `europe-west1`. Wymagany plan Blaze.

## Wdrożenie funkcji

```
cd firebase/functions
npm install
cd ..
firebase login
firebase use adhdcleaning-5bf36
firebase deploy --only functions
```

Funkcje wywoływane z aplikacji: `createLeague`, `joinLeague`, `leaveLeague`.
W Xcode trzeba dodać produkt `FirebaseFunctions` (Swift Package Manager) i wołać
`Functions.functions(region: "europe-west1")`.

Argumenty:

- `createLeague`: `name`, `nick`, `weekId` (np. `2026-W53`), opcjonalnie `appearance`
- `joinLeague`: `code` (6 znaków), `nick`, `weekId`, opcjonalnie `appearance`
- `leaveLeague`: bez argumentów

## Reguły Firestore

1. Dopisz zawartość `league.rules.fragment` do istniejących reguł (wewnątrz
   `match /databases/{database}/documents`).
2. W istniejącej regule dla `users/{uid}` dodaj do zapisu i aktualizacji warunek
   `!request.resource.data.diff(resource.data).affectedKeys().hasAny(['leagueId'])`,
   a przy `create` warunek `!('leagueId' in request.resource.data)`.
   Bez tego gracz mógłby sam ustawić `leagueId` i obejść limit jednej ligi.
3. Limit 500 punktów na jedną aktualizację `weeklyExp` jest umowny – dopasuj go do
   największej realnej nagrody.

## Przed usunięciem konta

`AccountDeletion.swift` powinien wywołać `leaveLeague`.
