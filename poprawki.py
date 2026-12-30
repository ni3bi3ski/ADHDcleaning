import json, re, subprocess
CAT = "aplikacjadonauki/aplikacjadonauki/Localizable.xcstrings"
EN = {
"Absolutny ogień! Tak trzymaj ":"Absolute fire! Keep it up ",
"Bez konta postęp zostaje tylko na tym urządzeniu.":"Without an account, progress stays only on this device.",
"Bez limitu zadań, wszystkie motywy i pełne statystyki.":"Unlimited tasks, all themes and full stats.",
"Biegłość zwiększa XP w danej kategorii: +2% przy 10 zadaniach, +4% przy 30, +6% przy 60, +10% przy 100.":"Proficiency increases XP in a category: +2% at 10 tasks, +4% at 30, +6% at 60, +10% at 100.",
"Biegłości":"Proficiencies","Brak questów.":"No quests.",
"Brak wiadomości. Napisz pierwszą!":"No messages. Write the first one!",
"Cel osiągnięty!":"Goal reached!","CZYSTOŚCI":"CLEANLINESS","Dołącz":"Join",
"Dom jest czysty. Kurz wróci.":"The house is clean. Dust will return.",
"DOTKNIJ, ABY ZACZĄĆ":"TAP TO START",
"Dwie minuty minęły. Jeśli jesteś w środku, dokończ. Jeśli nie — odhacz i idź dalej.":"Two minutes have passed. If you are in the middle, finish. If not — check it off and move on.",
"Dzisiejsza nagroda odebrana. Wróć jutro po kolejną!":"Today's reward claimed. Come back tomorrow for another!",
"Dźwięk i dotyk":"Sound and touch",
"Dźwięki respektują przełącznik wyciszenia w telefonie.":"Sounds respect the phone's mute switch.",
"Główna":"Home",
"Imienia, rasy i klasy nie będzie można później zmienić.":"You will not be able to change your name, race or class later.",
"Imienia, rasy i klasy nie można zmienić.":"You cannot change your name, race or class.",
"Jak się czujesz?":"How do you feel?","Jak się dziś czujesz?":"How do you feel today?",
"Jedno krótkie powiadomienie dziennie o Twoim queście. Niezależne od przypomnień ustawionych przy zadaniach.":"One short notification a day about your quest. Independent of the reminders set on tasks.",
"Jedno małe zadanie. Dasz radę!":"One small task. You can do it!",
"Jedno użycie dziennie. Odnawia się o północy.":"One use per day. Resets at midnight.",
"Jeszcze nic nie zdobyłeś, ale to dopiero początek! ":"You have not earned anything yet, but this is just the beginning! ",
"Każdy krok to osobny mały quest. Po wykonaniu znika z listy.":"Each step is its own small quest. It disappears from the list when done.",
"Klasa wpływa na to, jaki sprzęt daje Ci większy bonus.":"Your class affects which gear gives you a bigger bonus.",
"Klasy, rasy i skrzynie z nagrodami odblokujesz w pełnej wersji.":"You unlock classes, races and reward chests in the full version.",
"Kolejne rozdziały odblokowują się wraz z postępem. Wróć tu po każdym awansie.":"New chapters unlock as you progress. Come back after every level up.",
"Komfort powiadomień":"Notification comfort",
"Kroki (możesz je zmienić)":"Steps (you can change them)",
"Kup Premium, aby dalej korzystać z FocusMaster. Jednorazowa płatność, bez odnawiania.":"Buy Premium to keep using FocusMaster. One-time payment, no renewal.",
"Łatwe":"Easy","Łazienka":"Bathroom",
"Masz wszystko, jesteś legendą! ":"You have everything, you are a legend! ",
"Miesięczne":"Monthly","Nagroda z koła!":"Wheel prize!",
"Najmocniejszy dzień":"Strongest day","Następny rozdział zamknięty":"Next chapter closed",
"Nowe osiągnięcie!":"New achievement!",
"odblokowanych osiągnięć":"achievements unlocked",
"Odpocznij albo zaplanuj coś małego na jutro.":"Rest or plan something small for tomorrow.",
"Ogólne":"General","Ogólne powiadomienia":"General notifications",
"Opcjonalne. Po zalogowaniu postęp synchronizuje się między urządzeniami.":"Optional. Once signed in, progress syncs across devices.",
"Otwórz":"Open","Otwórz wszystkie skrzynie":"Open all chests",
"Pięć minut minęło! Kończysz czy jedziesz dalej?":"Five minutes have passed! Are you finishing or carrying on?",
"Po lewej wersja animowana, po prawej statyczna. Przy włączonym Reduce Motion obie powinny być nieruchome.":"Animated on the left, static on the right. With Reduce Motion on, both should be still.",
"Po zakończeniu triala dalsze korzystanie z aplikacji wymaga zakupu Premium.":"After the trial ends, continuing to use the app requires buying Premium.",
"Pomiń — korzystaj bez konta":"Skip — use without an account",
"Porządki w plecaku":"Backpack cleanup",
"Premium aktywne — dziękujemy!":"Premium active — thank you!",
"Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro.":"Items drop from chests, bosses, hard quests and Pomodoro streaks.",
"Przygotowuję misje…":"Preparing missions…",
"Ranking pojawi się, gdy członkowie dołączą do ligi.":"The leaderboard appears when members join the league.",
"Skrzynie dostajesz za awanse, osiągnięcia i czasem za ukończone questy.":"You get chests for level ups, achievements and sometimes for completed quests.",
"Społeczne":"Social",
"Sprawdzimy wiadomość i w razie potrzeby usuniemy treść oraz zablokujemy użytkownika. Możesz też zablokować go od razu.":"We will review the message and, if needed, remove the content and block the user. You can also block them right away.",
"Średnie":"Medium",
"Stracisz cały postęp, XP i gold. Tej operacji nie da się cofnąć.":"You will lose all progress, XP and gold. This cannot be undone.",
"Świetna robota! Wyzwanie tygodnia zaliczone.":"Great job! Weekly challenge complete.",
"Ten tydzień":"This week",
"Trwale usuwa konto i dane w chmurze. Tej operacji nie można cofnąć.":"Permanently deletes the account and cloud data. This cannot be undone.",
"Twój trial się skończył":"Your trial has ended",
"Twój wynik zniknie z rankingu. Możesz dołączyć ponownie kodem.":"Your score will disappear from the leaderboard. You can rejoin with a code.",
"Ukończ zadania, żeby odblokować pierwsze osiągnięcie.":"Complete tasks to unlock your first achievement.",
"Ukończ zadania, żeby zobaczyć statystyki!":"Complete tasks to see your stats!",
"ukończone":"completed","Ukończone questy dziennie":"Completed quests per day",
"Umiejętność rasowa":"Racial ability",
"Ustaw, wróć do Ustawień i wyjdź z aplikacji na ekran główny. Banner pojawi się po 5 sekundach.":"Set it, go back to Settings and leave the app on the home screen. The banner appears after 5 seconds.",
"Usuniemy Twoje konto, postęp, wiadomości w drużynach i dane z chmury. Nie da się tego cofnąć.":"We will delete your account, progress, team messages and cloud data. This cannot be undone.",
"Wiadomość zawiera niedozwolone słowa. Zmień treść i spróbuj ponownie.":"The message contains prohibited words. Change the text and try again.",
"Wibracje działają tylko na iPhonie. Muzyka gra cicho w tle i zatrzymuje się, gdy aplikacja schodzi z ekranu.":"Vibration works only on iPhone. Music plays quietly in the background and stops when the app leaves the screen.",
"Widzisz tylko 3 najłatwiejsze zadania. Dziś nie ma kar, a seria jest bezpieczna.":"You see only the 3 easiest tasks. No penalties today, and your streak is safe.",
"Włącz je w Ustawieniach iOS → FocusMaster → Powiadomienia. Bez tego przypomnienie nie dotrze.":"Enable them in iOS Settings → FocusMaster → Notifications. Otherwise the reminder will not arrive.",
"Włącz lub wyłącz każde z nich i ustaw godzinę.":"Turn each one on or off and set a time.",
"Własne":"Custom","Własny kolor akcentu":"Custom accent color",
}
d = json.load(open(CAT)); n = 0
for k, v in EN.items():
    if k in d["strings"]:
        d["strings"][k]["localizations"] = {"en": {"stringUnit": {"state": "translated", "value": v}}}; n += 1
json.dump(d, open(CAT, "w"), ensure_ascii=False, indent=2)
pl = re.compile("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
left = [(k, v["localizations"]["en"]["stringUnit"]["value"]) for k, v in d["strings"].items()
        if pl.search(v.get("localizations", {}).get("en", {}).get("stringUnit", {}).get("value", ""))]
print("poprawiono", n, "zostało polskich", len(left))
for k, v in left[:25]: print(repr(k), "->", repr(v))
subprocess.run(["git","add",CAT], check=True)
subprocess.run(["git","commit","-m","Poprawki tłumaczeń: brakujące teksty"], check=True)
subprocess.run(["git","push","origin","feature/localization-1.7"], check=True)
