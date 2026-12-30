import json, re, subprocess
CAT = "aplikacjadonauki/aplikacjadonauki/Localizable.xcstrings"
EN = {
"Wszystkie rozdziały przeczytane":"All chapters read",
"Wszystkie zadania na dziś są odhaczone.":"All of today's tasks are checked off.",
"Wszystko na dziś zrobione":"Everything done for today",
"Wybór możesz zmienić w każdej chwili.":"You can change your choice at any time.",
"Wyzwanie ukończone!":"Challenge complete!",
"Za każdą sesję: XP, złoto i cios w bossa. Timer działa także po zamknięciu tego okna.":"For every session: XP, gold and a hit on the boss. The timer keeps running after you close this window.",
"Zaloguj się, aby Twoje nawyki, XP i gold były na każdym urządzeniu.":"Sign in so your habits, XP and gold are on every device.",
"Załóż ligę":"Create a league","Założone":"Equipped",
"Zamień sprzątanie w grę":"Turn cleaning into a game",
"Zaproś do 20 znajomych i rywalizujcie zdobytym XP.":"Invite up to 20 friends and compete on earned XP.",
"Zaproś znajomych kodem i porównujcie zdobyte XP. Wymaga zalogowanego konta.":"Invite friends with a code and compare earned XP. Requires a signed-in account.",
"Zasady czatu: bez wulgaryzmów i hejtu. Nadużycia zgłoś przez menu ⋯ przy wiadomości albo zablokuj użytkownika.":"Chat rules: no profanity or hate. Report abuse via the ⋯ menu on a message or block the user.",
"Zbieraj złoto albo pokaż wszystkie przedmioty.":"Earn gold or show all items.",
"Żeby grać w drużynie, zaloguj się w Ustawieniach (sekcja Synchronizacja).":"To play on a team, sign in in Settings (Sync section).",
"Zły dzień: tryb minimum":"Bad day: minimum mode",
"Zostaje po jednym egzemplarzu każdego przedmiotu, założone nie są ruszane. Najpierw łącz, potem złomuj.":"One copy of each item stays, equipped ones are untouched. Combine first, then scrap.",
}
d = json.load(open(CAT)); n = 0
for k, v in EN.items():
    if k in d["strings"]:
        d["strings"][k]["localizations"] = {"en": {"stringUnit": {"state": "translated", "value": v}}}; n += 1
json.dump(d, open(CAT, "w"), ensure_ascii=False, indent=2)
pl = re.compile("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
left = [k for k, v in d["strings"].items()
        if pl.search(v.get("localizations", {}).get("en", {}).get("stringUnit", {}).get("value", ""))]
print("poprawiono", n, "zostało polskich", len(left), "razem", len(d["strings"]))
subprocess.run(["git","add",CAT], check=True)
subprocess.run(["git","commit","-m","Tłumaczenia 1.7: ostatnie teksty"], check=True)
subprocess.run(["git","push","origin","feature/localization-1.7"], check=True)
