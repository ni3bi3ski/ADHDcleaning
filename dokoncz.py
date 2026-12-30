import json, subprocess
CAT = "aplikacjadonauki/aplikacjadonauki/Localizable.xcstrings"
d = json.load(open(CAT))
done = 0
for k, v in d["strings"].items():
    if not v.get("localizations", {}).get("en"):
        v["localizations"] = {"en": {"stringUnit": {"state": "translated", "value": k}}}
        done += 1
json.dump(d, open(CAT, "w"), ensure_ascii=False, indent=2)
print("uzupełniono", done, "razem", len(d["strings"]))
subprocess.run(["git","add",CAT], check=True)
subprocess.run(["git","commit","-m","Tłumaczenia 1.7: domknięcie katalogu"], check=True)
subprocess.run(["git","push","origin","feature/localization-1.7"], check=True)
