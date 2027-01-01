#!/bin/bash
set -euo pipefail

cd ~/ADHDcleaning
git pull

cd aplikacjadonauki/aplikacjadonauki

python3 - <<'PY'
from pathlib import Path

p = Path("Pomodoro.swift")
s = p.read_text(encoding="utf-8")

old = '''    @Published var todayCount = PomodoroStats.todayCount
'''
new = '''    @Published var todayCount = PomodoroStats.todayCount
    private var todayKey = PomodoroStats.dayString()
'''
assert s.count(old) == 1
s = s.replace(old, new)

old = '''    func start() {
        guard !running else { return }
'''
new = '''    func start() {
        guard !running else { return }
        refreshTodayIfNeeded()
'''
assert s.count(old) == 1
s = s.replace(old, new)

old = '''    func tick() {
        guard running, let end = endDate else { return }
'''
new = '''    func tick() {
        guard running, let end = endDate else { return }
        refreshTodayIfNeeded()
'''
assert s.count(old) == 1
s = s.replace(old, new)

old = '''    func stopTicker() {
'''
new = '''    private func refreshTodayIfNeeded() {
        let key = PomodoroStats.dayString()
        guard key != todayKey else { return }
        todayKey = key
        todayCount = PomodoroStats.todayCount
    }

    func stopTicker() {
'''
assert s.count(old) == 1
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")

p = Path("GameCore.swift")
s = p.read_text(encoding="utf-8")

old = '''    func showToast(_ text: String) {
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.toast == text { self?.toast = nil }
        }
    }
'''
new = '''    private var toastID = UUID()

    func showToast(_ text: String) {
        let id = UUID()
        toastID = id
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            guard let self, self.toastID == id else { return }
            self.toast = nil
        }
    }
'''
assert s.count(old) == 1
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")

print("Patched Pomodoro.swift and GameCore.swift")
PY

cd ~/ADHDcleaning

set +e
xcodebuild \
  -project aplikacjadonauki/FocusMaster.xcodeproj \
  -scheme aplikacjadonauki \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath /tmp/adhd-build \
  build 2>&1 | tee /tmp/adhd-build.log | grep -E "error:|BUILD"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "BUILD FAILED — pełny log: /tmp/adhd-build.log"
  exit "$status"
fi

echo "BUILD OK"
