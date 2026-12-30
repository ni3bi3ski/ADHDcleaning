import json, re, subprocess, pathlib

ROOT = pathlib.Path("aplikacjadonauki/aplikacjadonauki")
CAT = ROOT / "Localizable.xcstrings"

EN = {
 "Zadania":"Tasks","Statystyki":"Stats","Profil":"Profile","Sklep":"Shop",
 "Ustawienia":"Settings","Zapisz":"Save","Anuluj":"Cancel","Dalej":"Next",
 "Gotowe":"Done","Zamknij":"Close","Wstecz":"Back","Dodaj":"Add",
 "Klasa":"Class","Rasa":"Race","Płeć":"Gender","Wygląd":"Appearance",
 "Podsumowanie":"Summary","Fryzura":"Hairstyle","Kolor skóry":"Skin color",
 "Kolor włosów":"Hair color","Poziom":"Level","Bohater":"Hero","Moc":"Power",
 "Tytuł":"Title","Avatar":"Avatar","Ikona":"Icon","Nagroda":"Reward",
 "Kolekcja":"Collection","Użyte":"Used","Puste":"Empty","Widok":"View",
 "Resetuj":"Reset","Logowanie":"Sign in","Edytuj profil":"Edit profile",
 "Nazwa gracza":"Player name","Twoja nazwa":"Your name",
 "Imię bohatera":"Hero name","Wybierz klasę":"Choose a class",
 "Wybierz tytuł":"Choose a title","Losuj wygląd":"Randomize look",
 "Rozpocznij przygodę":"Begin adventure","Nowa nagroda":"New reward",
 "Nazwa nagrody":"Reward name","Twoje złoto":"Your gold",
 "Stać mnie":"Affordable","Pokaż wszystko":"Show all",
 "Twoja kolekcja":"Your collection","Dla Ciebie teraz":"For you now",
 "Nic więcej na teraz":"Nothing more for now","Imię i rasa":"Name and race",
 "Jak masz na imię, bohaterze?":"What is your name, hero?",
 "Imię (2-16 znaków)":"Name (2-16 characters)",
 "Założony sprzęt":"Equipped gear",
 "Mam już konto: zaloguj się":"I already have an account: sign in",
 "Zmień fryzurę i kolory":"Change hairstyle and colors",
 "Liga":"League","Ranking":"Leaderboard","Kod ligi":"League code",
 "Utwórz ligę":"Create league","Dołącz do ligi":"Join league",
 "Miejsce":"Rank","Punkty":"Points","Doświadczenie":"Experience",
 "Powiadomienia":"Notifications","Język":"Language","Motyw":"Theme",
 "Dźwięk":"Sound","Wibracje":"Haptics","Pomoc":"Help",
 "Prywatność":"Privacy","O aplikacji":"About","Wyloguj":"Sign out",
 "Usuń konto":"Delete account","Zaloguj się":"Sign in","Zacznij":"Start",
 "Dziś":"Today","Tydzień":"Week","Miesiąc":"Month","Wszystkie":"All",
 "Nowy dzień, nowy start":"New day, new start",
 "Zacznij od 1 minuty":"Start with 1 minute",
 "Nowy tydzień!":"New week!",
}

polish = re.compile("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
found = set()
for f in ROOT.rglob("*.swift"):
    for m in re.finditer(r'Text\("([^"\\]{2,120})"\)', f.read_text()):
        s = m.group(1)
        if polish.search(s):
            found.add(s)

data = json.loads(CAT.read_text()) if CAT.exists() else {"sourceLanguage":"pl","version":"1.0","strings":{}}
data.setdefault("strings", {})
new = 0
for s in sorted(found):
    if s in data["strings"]:
        continue
    new += 1
    data["strings"][s] = {"localizations": {"en": {"stringUnit": {"state": "translated", "value": EN.get(s, s)}}}}
CAT.write_text(json.dumps(data, ensure_ascii=False, indent=2))

print("znaleziono", len(found), "nowych", new, "razem", len(data["strings"]))
subprocess.run(["git","add",str(CAT)], check=True)
subprocess.run(["git","commit","-m","Tlumaczenia 1.7: pelny katalog tekstow"], check=True)
subprocess.run(["git","push","origin","feature/localization-1.7"], check=True)
