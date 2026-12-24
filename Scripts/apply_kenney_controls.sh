#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

perl -0pi -e 's{ProgressView\(value: Double\(done\), total: Double\(max\(daily\.count, 1\)\)\)\s*\.tint\(accentColor\)\s*\.frame\(width: 84\)}{KenneyProgressBar(progress: Double(done) / Double(max(daily.count, 1)), tint: accentColor, height: 10)\n                    .frame(width: 84)}' "$APP/ContentView.swift"

perl -0pi -e 's{Image\(systemName: "checkmark\.seal\.fill"\)\s*\.font\(\.system\(size: 52\)\)\s*\.foregroundStyle\(\.green\)}{Image("kenneyCheckmark")\n                        .resizable()\n                        .scaledToFit()\n                        .frame(width: 52, height: 52)}' "$APP/TasksTabView.swift"

perl -0pi -e 's{\.frame\(width: 220, height: 220\)}{.frame(width: 220, height: 220)\n\n                KenneyProgressBar(progress: engine.progress, tint: engine.phase.color, height: 12)\n                    .frame(width: 220)}' "$APP/Pomodoro.swift"

echo "Gotowe. Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyProgressBar|kenneyCheckmark|kenneyButtonBlue'"
