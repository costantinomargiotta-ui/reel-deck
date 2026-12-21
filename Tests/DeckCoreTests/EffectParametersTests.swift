import XCTest
@testable import DeckCore

final class EffectParametersTests: XCTestCase {
    private func settings(_ mode: DeckMode, tapeType: TapeType = .chrome, tape: Bool = false, warm: Bool = false,
                          nr: Bool = false, crackle: Bool = false, speed: TurntableSpeed = .rpm33) -> EffectSettings {
        EffectSettings(mode: mode, tapeType: tapeType, tape: tape, warm: warm, noiseReduction: nr, crackle: crackle, speed: speed)
    }

    func testSpeedOnlyAppliesToVinyl() {
        XCTAssertEqual(EffectParameters.from(settings(.cassette, speed: .rpm45)).rate, 1)
        XCTAssertEqual(EffectParameters.from(settings(.reel, speed: .rpm45)).rate, 1)
        XCTAssertEqual(EffectParameters.from(settings(.vinyl, speed: .rpm45)).rate, Float(45.0 / 33.333), accuracy: 0.001)
        XCTAssertEqual(EffectParameters.from(settings(.vinyl, speed: .rpm33)).rate, 1)
    }

    func testCrackleOnlyOnVinyl() {
        XCTAssertEqual(EffectParameters.from(settings(.cassette, crackle: true)).crackleLevel, 0)
        XCTAssertEqual(EffectParameters.from(settings(.vinyl, crackle: true)).crackleLevel, 0.02)
        XCTAssertEqual(EffectParameters.from(settings(.vinyl, crackle: false)).crackleLevel, 0)
    }

    func testTapeWowAndSaturation() {
        let on = EffectParameters.from(settings(.reel, tape: true))
        XCTAssertEqual(on.wowDepth, 0.0015)
        XCTAssertEqual(on.flutterDepth, 0.0005)
        XCTAssertEqual(on.saturationMix, 15)
        let vinyl = EffectParameters.from(settings(.vinyl, tape: true))
        XCTAssertEqual(vinyl.wowDepth, 0)
        XCTAssertEqual(vinyl.saturationMix, 0)
        XCTAssertEqual(EffectParameters.from(settings(.reel, tape: false)).saturationMix, 0)
    }

    func testWarmAndTapeType() {
        let warm = EffectParameters.from(settings(.reel, warm: true))
        XCTAssertEqual(warm.lowShelfGain, 2)
        XCTAssertEqual(warm.highShelfGain, -1.5)
        XCTAssertEqual(EffectParameters.from(settings(.cassette, tapeType: .normal)).highShelfGain, -2)
        XCTAssertEqual(EffectParameters.from(settings(.cassette, tapeType: .metal)).highShelfGain, 1.5)
        XCTAssertEqual(EffectParameters.from(settings(.cassette, tapeType: .metal, warm: true)).highShelfGain, 0, accuracy: 0.0001)
        XCTAssertEqual(EffectParameters.from(settings(.reel, tapeType: .metal)).highShelfGain, 0)
    }

    func testHiss() {
        XCTAssertEqual(EffectParameters.from(settings(.cassette)).hissLevel, 0.004)
        XCTAssertEqual(EffectParameters.from(settings(.cassette, nr: true)).hissLevel, 0.001)
        XCTAssertEqual(EffectParameters.from(settings(.reel)).hissLevel, 0.002)
        XCTAssertEqual(EffectParameters.from(settings(.vinyl)).hissLevel, 0)
    }
}
