import json, re
CAT = "aplikacjadonauki/aplikacjadonauki/Localizable.xcstrings"
d = json.load(open(CAT))
pl = re.compile("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
zle = []
for k, v in d["strings"].items():
    en = v.get("localizations", {}).get("en", {}).get("stringUnit", {}).get("value", "")
    if pl.search(en):
        zle.append((k, en))
print("wpisów z polskim tekstem w angielskim:", len(zle))
for k, en in zle[:80]:
    print(repr(k), "->", repr(en))
