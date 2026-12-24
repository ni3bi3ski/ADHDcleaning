#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import re, sys
from pathlib import Path

app = Path(sys.argv[1])

def patch(path, pairs):
    text = path.read_text()
    for old, new, label in pairs:
        if new in text:
            print(f"Już jest: {label}")
        elif old in text:
            text = text.replace(old, new, 1)
            print(f"OK: {label}")
        else:
            print(f"NIE ZNALEZIONO: {label}")
    path.write_text(text)

content = app / "ContentView.swift"
patch(content, [
    (
        "                        nowCard\n                        moreQuestsButton\n",
        "                        nowCard\n                        upNextSection\n                        moreQuestsButton\n",
        "podgląd kolejnych questów na Pulpicie",
    ),
    (
        "let more = max(0, vm.pendingTasks.count - 1)",
        "let more = max(0, vm.pendingTasks.count - 3)",
        "przycisk tylko gdy więcej niż 2 kolejne questy",
    ),
    (
        'Text("Kolejne questy (\\(more))")',
        'Text("Zobacz wszystkie (+\\(more))")',
        "tekst przycisku",
    ),
    (
        'Image(systemName: "chevron.up").font(.caption)',
        'Image(systemName: "chevron.right").font(.caption)',
        "chevron przycisku",
    ),
    (
        "                .foregroundStyle(.secondary)\n                .padding(.horizontal, 14)\n                .frame(minHeight: 44)\n",
        "                .foregroundStyle(.secondary)\n                .kenneyCard(accent: accentColor, padding: 12)\n                .frame(minHeight: 44)\n",
        "karta Kenney pod przyciskiem",
    ),
    (
        '                        Text("\\(task.exp) XP · \\(task.exp / 3) 🪙")\n                            .font(.caption).foregroundStyle(.secondary)\n',
        '                        HStack(spacing: 3) {\n                            Text("\\(task.exp) XP · \\(task.exp / 3)")\n                            Image(systemName: "bitcoinsign.circle.fill")\n                                .foregroundStyle(.yellow)\n                        }\n                        .font(.caption)\n                        .foregroundStyle(.secondary)\n',
        "ikona monety w karcie Teraz",
    ),
])

bar = r'''struct KenneyProgressBar: View {
    var progress: Double
    var tint: Color = .green
    var height: CGFloat = 14

    private var clamped: Double { min(max(progress, 0), 1) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.14))
                Capsule()
                    .fill(LinearGradient(colors: [tint.opacity(0.80), tint],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: max(height, geo.size.width * clamped))
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(Color.white.opacity(0.28))
                            .frame(height: height * 0.28)
                            .padding(.horizontal, height * 0.3)
                            .padding(.top, height * 0.12)
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: clamped)
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
    }
}

'''

theme = app / "KenneyTheme.swift"
text = theme.read_text()
pattern = re.compile(r"struct KenneyProgressBar: View \{.*?(?=// MARK: - Małe elementy)", re.S)
if "Capsule()\n                    .fill(Color.primary.opacity(0.14))" in text:
    print("Już jest: pasek postepu")
elif pattern.search(text):
    theme.write_text(pattern.sub(lambda m: bar, text, count=1))
    print("OK: pasek postepu")
else:
    print("NIE ZNALEZIONO: pasek postepu")
PY

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
