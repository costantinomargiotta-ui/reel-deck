/// Lo stato dei comandi che influiscono sul suono.
public struct EffectSettings: Equatable, Sendable {
    public var mode: DeckMode
    public var tapeType: TapeType
    public var tape: Bool
    public var warm: Bool
    public var noiseReduction: Bool
    public var crackle: Bool
    public var speed: TurntableSpeed

    public init(mode: DeckMode, tapeType: TapeType, tape: Bool, warm: Bool,
                noiseReduction: Bool, crackle: Bool, speed: TurntableSpeed) {
        self.mode = mode
        self.tapeType = tapeType
        self.tape = tape
        self.warm = warm
        self.noiseReduction = noiseReduction
        self.crackle = crackle
        self.speed = speed
    }
}

/// Valori per il motore audio, ricavati dai comandi.
public struct EffectParameters: Equatable, Sendable {
    /// Velocità di riproduzione (1 = normale).
    public var rate: Float = 1
    /// Guadagno in dB dello scaffale sui bassi (200 Hz).
    public var lowShelfGain: Float = 0
    /// Guadagno in dB dello scaffale sugli acuti (10 kHz).
    public var highShelfGain: Float = 0
    /// Percentuale di saturazione mescolata al segnale (0…100).
    public var saturationMix: Float = 0
    /// Ampiezza del fruscio del nastro.
    public var hissLevel: Float = 0
    /// Ampiezza del crepitio del vinile.
    public var crackleLevel: Float = 0
    /// Oscillazione lenta della velocità (0,5 Hz).
    public var wowDepth: Float = 0
    /// Oscillazione rapida della velocità (6 Hz).
    public var flutterDepth: Float = 0

    public init() {}

    public static func from(_ s: EffectSettings) -> EffectParameters {
        var p = EffectParameters()
        let isTape = s.mode != .vinyl

        if s.mode == .vinyl, s.speed == .rpm45 { p.rate = Float(45.0 / 33.333) }

        if isTape, s.tape {
            p.wowDepth = 0.0015
            p.flutterDepth = 0.0005
            p.saturationMix = 15
        }

        if s.warm {
            p.lowShelfGain = 2
            p.highShelfGain = -1.5
        }

        if s.mode == .cassette {
            switch s.tapeType {
            case .normal: p.highShelfGain += -2
            case .chrome: break
            case .metal: p.highShelfGain += 1.5
            }
        }

        switch s.mode {
        case .cassette: p.hissLevel = s.noiseReduction ? 0.001 : 0.004
        case .reel: p.hissLevel = 0.002
        case .vinyl: p.hissLevel = 0
        }

        if s.mode == .vinyl, s.crackle { p.crackleLevel = 0.02 }
        return p
    }
}
