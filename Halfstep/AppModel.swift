import Foundation
import Observation

enum ShiftMode: String {
    case semitones, tunings
}

enum ListenMode {
    case original, shifted
}

/// User-facing state of Halfstep. Everything except `listen` is saved between launches.
@Observable
final class AppModel {
    let audioGraph = AudioGraph()

    private(set) var isOn = false

    // Clamped in setters over stored values: assigning inside an @Observable property's own didSet
    // re-enters it endlessly.
    var shift: Int {
        get { storedShift }
        set {
            storedShift = min(max(newValue, -12), 12)
            defaults.set(storedShift, forKey: Key.shift)
            applySemitones()
        }
    }

    var cents: Int {
        get { storedCents }
        set {
            storedCents = min(max(newValue, -50), 50)
            defaults.set(storedCents, forKey: Key.cents)
            applySemitones()
        }
    }

    var mode: ShiftMode {
        didSet {
            defaults.set(mode.rawValue, forKey: Key.mode)
            applyTunings()
        }
    }

    var songTuning: Tuning {
        didSet {
            defaults.set(songTuning.rawValue, forKey: Key.songTuning)
            applyTunings()
        }
    }

    var myTuning: Tuning {
        didSet {
            defaults.set(myTuning.rawValue, forKey: Key.myTuning)
            applyTunings()
        }
    }

    var listen = ListenMode.shifted {
        didSet { applySemitones() }
    }

    private var storedShift: Int
    private var storedCents: Int
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        storedShift = min(max(defaults.integer(forKey: Key.shift), -12), 12)
        storedCents = min(max(defaults.integer(forKey: Key.cents), -50), 50)
        mode = ShiftMode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .semitones
        songTuning = Tuning(rawValue: defaults.string(forKey: Key.songTuning) ?? "") ?? .eStandard
        myTuning = Tuning(rawValue: defaults.string(forKey: Key.myTuning) ?? "") ?? .eStandard
        applySemitones()
        if defaults.bool(forKey: Key.isOn) { setOn(true) }
    }

    /// Turning on can fail; Halfstep then stays off so normal audio is never left muted.
    func setOn(_ on: Bool) {
        if on {
            audioGraph.start()
        } else {
            audioGraph.stop()
        }
        isOn = audioGraph.isRunning
        defaults.set(isOn, forKey: Key.isOn)
    }

    /// Value next to the menu bar icon; nil when only the icon should show.
    var menuBarValue: String? {
        guard isOn else { return nil }
        if shift != 0 { return ShiftText.signed(shift) }
        if cents != 0 { return ShiftText.signed(cents) + "c" }
        return nil
    }

    var statusLine: String {
        if !isOn { return "Off · audio plays normally" }
        if listen == .original { return "Playing the original to compare" }
        if shift == 0 && cents == 0 { return "On · no shift applied" }
        guard let latency = audioGraph.latencyMilliseconds else { return "Shifting all audio" }
        return "Shifting all audio · ~\(Int(latency.rounded())) ms delay"
    }

    private func applyTunings() {
        guard mode == .tunings else { return }
        shift = myTuning.semitones - songTuning.semitones
    }

    private func applySemitones() {
        audioGraph.semitones = listen == .original ? 0 : Float(shift) + Float(cents) / 100
    }

    private enum Key {
        static let isOn = "isOn"
        static let shift = "shift"
        static let cents = "cents"
        static let mode = "mode"
        static let songTuning = "songTuning"
        static let myTuning = "myTuning"
    }
}

enum ShiftText {
    /// "+2", "−1" (U+2212 minus sign) or "0".
    static func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : value < 0 ? "−\(-value)" : "0"
    }

    static func caption(semitones: Int) -> String {
        if semitones == 0 { return "no shift" }
        let unit = abs(semitones) == 1 ? "semitone" : "semitones"
        return "\(abs(semitones)) \(unit) \(semitones > 0 ? "up" : "down")"
    }

    static func spoken(semitones: Int) -> String {
        if semitones == 0 { return "no shift" }
        let unit = abs(semitones) == 1 ? "semitone" : "semitones"
        return "\(semitones > 0 ? "plus" : "minus") \(abs(semitones)) \(unit)"
    }

    static func cents(_ value: Int) -> String {
        value == 0 ? "±0 cents" : "\(signed(value)) cents"
    }
}
