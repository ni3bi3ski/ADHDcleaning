#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
THEME="$APP/KenneyTheme.swift"

if ! grep -q 'struct KenneyTileBackground' "$THEME"; then
cat >> "$THEME" <<'SWIFT'

// MARK: - Tło kafelka
struct KenneyTileBackground: View {
    var tint: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            Image("kenneyButtonSquare")
                .resizable(
                    capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10),
                    resizingMode: .stretch
                )
                .opacity(0.22)
                .colorMultiply(tint)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(tint.opacity(0.32), lineWidth: 1)
        }
    }
}
SWIFT
echo "Dodano KenneyTileBackground."
else
  echo "KenneyTileBackground już istnieje."
fi

perl -0pi -e 's{\.background\(RoundedRectangle\(cornerRadius: 14, style: \.continuous\)\.fill\(tint\.opacity\(0\.12\)\)\)\s*\.overlay\(RoundedRectangle\(cornerRadius: 14, style: \.continuous\)\s*\.strokeBorder\(tint\.opacity\(0\.25\), lineWidth: 1\)\)}{.background { KenneyTileBackground(tint: tint) }}' "$APP/ContentView.swift"

perl -0pi -e 's{Button \{\n\s*if engine\.running \{ engine\.pause\(\) \} else \{ engine\.start\(\) \}\n\s*\} label: \{\n\s*Label\(engine\.running \? "Pauza" : "Start",\n\s*systemImage: engine\.running \? "pause\.fill" : "play\.fill"\)\n\s*\.font\(\.headline\)\n\s*\.foregroundStyle\(Color\.white\)\n\s*\.frame\(maxWidth: \.infinity\)\n\s*\.padding\(\.vertical, 14\)\n\s*\.background\(Capsule\(\)\.fill\(engine\.phase\.color\.gradient\)\)\n\s*\}\n\s*\.buttonStyle\(PressableStyle\(\)\)}{KenneyPrimaryButton(\n                        title: engine.running ? "Pauza" : "Start",\n                        icon: engine.running ? "pause.fill" : "play.fill",\n                        color: engine.running ? .blue : .green\n                    ) {\n                        if engine.running { engine.pause() } else { engine.start() }\n                    }}s' "$APP/Pomodoro.swift"

perl -0pi -e 's{Text\("\\\(done\)/\\\(total\)"\)\n\s*\.font\(\.caption\)\.bold\(\)\n\s*\.foregroundStyle\(\.secondary\)\n\s*\.padding\(\.horizontal, 10\)\.padding\(\.vertical, 4\)\n\s*\.background\(Capsule\(\)\.fill\(Color\(\.systemFill\)\)\)}{KenneyStatusBadge(text: "\\(done)/\\(total)", color: color)}' "$APP/TasksTabView.swift"

echo
echo "Kontrola zmian:"
grep -n 'KenneyTileBackground' "$APP/ContentView.swift" || true
grep -n 'KenneyPrimaryButton' "$APP/Pomodoro.swift" || true
grep -n 'KenneyStatusBadge(text: "\\(done)' "$APP/TasksTabView.swift" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyTileBackground|KenneyPrimaryButton|KenneyStatusBadge'"
