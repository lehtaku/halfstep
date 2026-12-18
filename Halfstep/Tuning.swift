enum Tuning: String, CaseIterable, Identifiable {
    case eStandard, eFlatStandard, dStandard, cSharpStandard, cStandard, bStandard
    case dropD, dropCSharp, dropC

    var id: Self { self }

    var name: String {
        switch self {
        case .eStandard: "E standard"
        case .eFlatStandard: "E♭ standard"
        case .dStandard: "D standard"
        case .cSharpStandard: "C♯ standard"
        case .cStandard: "C standard"
        case .bStandard: "B standard"
        case .dropD: "Drop D"
        case .dropCSharp: "Drop C♯"
        case .dropC: "Drop C"
        }
    }

    /// Semitones relative to E standard; drop tunings use their base tuning.
    var semitones: Int {
        switch self {
        case .eStandard, .dropD: 0
        case .eFlatStandard, .dropCSharp: -1
        case .dStandard, .dropC: -2
        case .cSharpStandard: -3
        case .cStandard: -4
        case .bStandard: -5
        }
    }
}
