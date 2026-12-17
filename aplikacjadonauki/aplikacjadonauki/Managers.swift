import SwiftUI
import AudioToolbox
import AVFoundation
import WidgetKit

// MARK: - HapticManager
class HapticManager {
    enum Style { case medium, light, rigid, soft, heavy }

    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "settings.haptics") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "settings.haptics") }
    }

    static func impact(_ style: Style) {
        guard enabled else { return }
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .medium: generator = UIImpactFeedbackGenerator(style: .medium)
        case .light:  generator = UIImpactFeedbackGenerator(style: .light)
        case .rigid:  generator = UIImpactFeedbackGenerator(style: .rigid)
        case .soft:   generator = UIImpactFeedbackGenerator(style: .soft)
        case .heavy:  generator = UIImpactFeedbackGenerator(style: .heavy)
        }
        generator.impactOccurred()
    }

    static func selection() {
        guard enabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func notification(_ success: Bool) {
        guard enabled else { return }
        UINotificationFeedbackGenerator()
            .notificationOccurred(success ? .success : .error)
    }
}

// MARK: - SoundManager
class SoundManager {
    static let shared = SoundManager()
    private init() {}

    func playCoin()   { GameAudio.shared.play(.coin) }
    func playTick()   { GameAudio.shared.play(.tick) }
    func playMagic()  { GameAudio.shared.play(.magic) }
    func playWhoosh() { GameAudio.shared.play(.whoosh) }
}

// MARK: - GameAudio (efekty + muzyka generowane w kodzie)
private enum SynthWave {
    case square(Double)
    case triangle
    case sine
    case noise
}

final class GameAudio: @unchecked Sendable {
    static let shared = GameAudio()

    enum Effect: Hashable {
        case coin, tick, magic, whoosh, levelUp, achievement, purchase
        case chestShake, chestOpen, reward, tap
    }

    private let engine = AVAudioEngine()
    private let audioQueue = DispatchQueue(label: "game.audio", qos: .userInitiated)
    private let musicNode = AVAudioPlayerNode()
    private let sfxNode = AVAudioPlayerNode()
    private let sampleRate: Double = 22050
    private var format: AVAudioFormat
    private var effects: [Effect: AVAudioPCMBuffer] = [:]
    private var musicBuffer: AVAudioPCMBuffer?
    private var configured = false

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!
    }

    // MARK: Konfiguracja
    private func configure() {
        guard !configured else { return }
        configured = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        try? AVAudioSession.sharedInstance().setActive(true)
        engine.attach(musicNode)
        engine.attach(sfxNode)
        engine.connect(musicNode, to: engine.mainMixerNode, format: format)
        engine.connect(sfxNode, to: engine.mainMixerNode, format: format)
        musicNode.volume = 0.22
        sfxNode.volume = 0.75
        engine.prepare()
    }

    private func startEngine() {
        if !engine.isRunning {
            engine.prepare()
            try? engine.start()
        }
    }

    // MARK: API
    func play(_ effect: Effect) {
        guard GameStore.shared.sfxOn else { return }
        audioQueue.async { [self] in playOnQueue(effect) }
    }

    private func playOnQueue(_ effect: Effect) {
        configure()
        startEngine()
        let buffer: AVAudioPCMBuffer
        if let cached = effects[effect] {
            buffer = cached
        } else {
            let built = makeBuffer(buildEffect(effect))
            effects[effect] = built
            buffer = built
        }
        sfxNode.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !sfxNode.isPlaying { sfxNode.play() }
    }

    func startMusic() {
        guard GameStore.shared.musicOn else { return }
        audioQueue.async { [self] in startMusicOnQueue() }
    }

    private func startMusicOnQueue() {
        configure()
        if musicBuffer == nil { musicBuffer = makeBuffer(renderMusic()) }
        guard let buffer = musicBuffer else { return }
        startEngine()
        musicNode.stop()
        musicNode.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        musicNode.play()
    }

    func stopMusic() {
        audioQueue.async { [self] in musicNode.stop() }
    }

    func musicSettingChanged() {
        if GameStore.shared.musicOn { startMusic() } else { stopMusic() }
    }

    func pause() {
        audioQueue.async { [self] in
            guard configured else { return }
            musicNode.pause()
            engine.pause()
        }
    }

    func resume() {
        let musicOn = GameStore.shared.musicOn
        audioQueue.async { [self] in
            guard configured else { return }
            if musicOn { startMusicOnQueue() }
        }
    }

    // MARK: Bufory
    private func makeBuffer(_ samples: [Float]) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(samples.count)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let channel = buffer.floatChannelData![0]
        for i in 0..<samples.count { channel[i] = samples[i] }
        return buffer
    }

    private func hz(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    private func waveSample(_ wave: SynthWave, phase: Double, noise: inout UInt32) -> Double {
        switch wave {
        case .square(let duty): return phase < duty ? 1.0 : -1.0
        case .triangle:         return 4.0 * abs(phase - 0.5) - 1.0
        case .sine:             return sin(2.0 * Double.pi * phase)
        case .noise:
            noise = noise &* 1664525 &+ 1013904223
            return Double(noise >> 16) / 32768.0 - 1.0
        }
    }

    private func addNote(_ out: inout [Float], start: Double, dur: Double, midi: Int,
                         vol: Double, wave: SynthWave, decay: Double) {
        let s0 = Int(start * sampleRate)
        let n = Int(dur * sampleRate)
        guard n > 0 else { return }
        let freq = hz(midi)
        var noise: UInt32 = 12345 &+ UInt32(truncatingIfNeeded: s0)
        for k in 0..<n {
            let idx = s0 + k
            if idx >= out.count { break }
            let t = Double(k) / sampleRate
            let phase = (freq * t).truncatingRemainder(dividingBy: 1.0)
            var env = min(1.0, t / 0.006) * exp(-t * decay)
            if k > n - 160 { env *= Double(n - k) / 160.0 }
            out[idx] += Float(waveSample(wave, phase: phase, noise: &noise) * vol * env)
        }
    }

    // MARK: Efekty
    private func sequence(_ segs: [(notes: [Int], dur: Double, vol: Double)], wave: SynthWave, decay: Double = 5) -> [Float] {
        let total = segs.reduce(0.0) { $0 + $1.dur } + 0.05
        var out = [Float](repeating: 0, count: Int(total * sampleRate))
        var cursor = 0.0
        for seg in segs {
            for note in seg.notes {
                addNote(&out, start: cursor, dur: seg.dur, midi: note, vol: seg.vol / Double(max(1, seg.notes.count)) * 1.4,
                        wave: wave, decay: decay)
            }
            cursor += seg.dur
        }
        return out
    }

    private func buildEffect(_ effect: Effect) -> [Float] {
        switch effect {
        case .coin:
            return sequence([([83], 0.06, 0.45), ([88], 0.22, 0.45)], wave: .square(0.5), decay: 7)
        case .tick:
            return sequence([([96], 0.035, 0.35)], wave: .square(0.5), decay: 20)
        case .tap:
            return sequence([([81], 0.025, 0.3)], wave: .sine, decay: 20)
        case .magic:
            return sequence([([72], 0.07, 0.4), ([76], 0.07, 0.4), ([79], 0.07, 0.4), ([84], 0.07, 0.4), ([88, 91], 0.25, 0.4)],
                            wave: .triangle, decay: 6)
        case .whoosh:
            var out = [Float](repeating: 0, count: Int(0.3 * sampleRate))
            addNote(&out, start: 0, dur: 0.28, midi: 60, vol: 0.28, wave: .noise, decay: 9)
            return out
        case .levelUp:
            return sequence([([72], 0.09, 0.4), ([76], 0.09, 0.4), ([79], 0.09, 0.4), ([84], 0.09, 0.4),
                             ([88], 0.09, 0.4), ([91], 0.09, 0.4), ([72, 76, 79, 84], 0.55, 0.45)],
                            wave: .square(0.25), decay: 4)
        case .achievement:
            return sequence([([79], 0.09, 0.4), ([79], 0.09, 0.4), ([79], 0.09, 0.4), ([84], 0.12, 0.4),
                             ([72, 76, 79, 84], 0.5, 0.45)],
                            wave: .square(0.25), decay: 4)
        case .purchase:
            return sequence([([88], 0.07, 0.4), ([93], 0.22, 0.4)], wave: .square(0.5), decay: 7)
        case .chestShake:
            return sequence([([45], 0.08, 0.6), ([0], 0.04, 0.0), ([47], 0.08, 0.6), ([0], 0.04, 0.0),
                             ([45], 0.08, 0.6), ([0], 0.04, 0.0), ([48], 0.1, 0.6)],
                            wave: .sine, decay: 8)
        case .chestOpen:
            return sequence([([76], 0.06, 0.4), ([79], 0.06, 0.4), ([83], 0.06, 0.4), ([88], 0.06, 0.4),
                             ([91], 0.06, 0.4), ([95], 0.06, 0.4), ([84, 88, 91], 0.6, 0.45)],
                            wave: .triangle, decay: 4)
        case .reward:
            return sequence([([72], 0.1, 0.4), ([76], 0.1, 0.4), ([79], 0.1, 0.4), ([84], 0.35, 0.45)],
                            wave: .square(0.25), decay: 5)
        }
    }

    // MARK: Muzyka (chiptune, pętla ~16 s)
    private func renderMusic() -> [Float] {
        let bpm = 104.0
        let step = 60.0 / bpm / 2.0
        let bars = 8
        let total = Int(Double(bars * 8) * step * sampleRate)
        var out = [Float](repeating: 0, count: total)

        let chords: [(bass: Int, tones: [Int])] = [
            (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [53, 57, 60]), (43, [55, 59, 62]),
            (48, [60, 64, 67]), (45, [57, 60, 64]), (41, [53, 57, 60]), (43, [55, 59, 62]),
        ]
        let leadA: [[(Int, Int, Int)]] = [
            [(0, 76, 2), (2, 79, 2), (4, 76, 2), (6, 72, 2)],
            [(0, 76, 2), (2, 81, 2), (4, 79, 2), (6, 76, 2)],
            [(0, 77, 2), (2, 81, 2), (4, 77, 2), (6, 72, 2)],
            [(0, 74, 2), (2, 79, 2), (4, 83, 2), (6, 79, 2)],
        ]
        let leadB: [[(Int, Int, Int)]] = [
            [(0, 79, 2), (2, 84, 2), (4, 79, 2), (6, 76, 2)],
            [(0, 81, 2), (2, 84, 2), (4, 81, 2), (6, 76, 2)],
            [(0, 81, 2), (2, 84, 2), (4, 81, 2), (6, 77, 2)],
            [(0, 74, 2), (2, 77, 2), (4, 74, 2), (6, 71, 2)],
        ]

        for bar in 0..<bars {
            let barStart = Double(bar * 8) * step
            let chord = chords[bar]
            let lead = bar < 4 ? leadA[bar] : leadB[bar - 4]

            for note in lead {
                addNote(&out, start: barStart + Double(note.0) * step, dur: Double(note.2) * step * 0.95,
                        midi: note.1, vol: 0.30, wave: .square(0.25), decay: 3.0)
            }
            for s in 0..<8 {
                let pattern = [0, 1, 2, 1, 0, 1, 2, 1]
                addNote(&out, start: barStart + Double(s) * step, dur: step * 0.9,
                        midi: chord.tones[pattern[s]], vol: 0.11, wave: .square(0.125), decay: 7.0)
            }
            for q in 0..<4 {
                addNote(&out, start: barStart + Double(q * 2) * step, dur: step * 1.9,
                        midi: chord.bass, vol: 0.42, wave: .triangle, decay: 2.0)
            }
            for s in stride(from: 1, to: 8, by: 2) {
                addNote(&out, start: barStart + Double(s) * step, dur: 0.04,
                        midi: 60, vol: 0.05, wave: .noise, decay: 40)
            }
        }

        var peak: Float = 0
        for v in out { peak = max(peak, abs(v)) }
        if peak > 0 {
            let gain = 0.8 / peak
            for i in 0..<out.count { out[i] *= gain }
        }
        return out
    }
}

// MARK: - WidgetBridge (snapshot dla widżetu na ekran blokady)
enum WidgetBridge {
    static var groupID: String { "group." + (Bundle.main.bundleIdentifier ?? "app") }

    struct Snapshot: Codable {
        var name: String
        var level: Int
        var hp: Int
        var streak: Int
        var gold: Int
        var missionsDone: Int
        var missionsTotal: Int
        var bossName: String
        var bossHP: Int
        var bossMax: Int
    }

    static func update(vm: AppViewModel, game: GameStore) {
        let state = game.missionState
        let boss = game.boss
        let snapshot = Snapshot(
            name: vm.profile.name,
            level: vm.level,
            hp: vm.playerHP,
            streak: vm.streak,
            gold: vm.gold,
            missionsDone: state?.missions.filter { $0.done }.count ?? 0,
            missionsTotal: state?.missions.count ?? 0,
            bossName: boss.map { BossCatalog.name($0.kind) } ?? "",
            bossHP: boss?.hp ?? 0,
            bossMax: boss?.maxHP ?? 0
        )
        guard let defaults = UserDefaults(suiteName: groupID),
              let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: "heroSnapshot")
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - BoostBadgeView
struct BoostBadgeView: View {
    let key: String
    let expiry: Date

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "bolt.fill")
                .font(.caption2)
                .foregroundColor(.orange)
            Text(key)
                .font(.caption2).bold()
                .foregroundColor(.orange)
            Text(timeLeft)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(Color.orange.opacity(0.10)))
        .overlay(Capsule().strokeBorder(Color.orange.opacity(0.25), lineWidth: 1))
    }

    private var timeLeft: String {
        let diff = expiry.timeIntervalSinceNow
        guard diff > 0 else { return "wygasł" }
        let h = Int(diff) / 3600
        let m = (Int(diff) % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

// MARK: - HPBarView
struct HPBarView: View {
    let hp: Int
    private let maxHP = 100

    private var color: Color {
        switch hp {
        case 66...: return .green
        case 33...: return .orange
        default:    return .red
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(.systemFill))
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(min(hp, maxHP)) / CGFloat(maxHP))
                    .animation(.spring(response: 0.4), value: hp)
            }
        }
    }
}
