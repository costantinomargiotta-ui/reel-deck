import AVFoundation
import DeckCore

/// Riproduce i brani locali attraverso la catena di effetti analogici.
///
/// lettore → mixer (converte il formato del file) → varispeed → equalizzatore → saturazione → mixer principale
/// fruscio e crepitio → mixer principale; rumori meccanici → mixer principale
@MainActor
final class AudioEngine {
    var onLevels: ((Float, Float) -> Void)?
    var onFinished: (() -> Void)?
    /// La riproduzione si è interrotta da sola, per esempio perché l'uscita audio è sparita.
    var onFailed: ((SourceError) -> Void)?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let inputMixer = AVAudioMixerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private let eq = AVAudioUnitEQ(numberOfBands: 2)
    private let saturation = AVAudioUnitDistortion()
    private let mechPlayer = AVAudioPlayerNode()
    private let noise = NoiseSources()
    private var noiseNode: AVAudioSourceNode?

    private var file: AVAudioFile?
    private var startFrame: AVAudioFramePosition = 0
    private var pausedPosition: Double = 0
    /// Ultima posizione letta durante la riproduzione: serve quando il motore si ferma da solo.
    private var lastKnownPosition: Double = 0
    private var scheduleToken = 0
    private(set) var isPlaying = false

    private var params = EffectParameters()
    private var wobbleTimer: Timer?
    private var wobblePhase: Double = 0
    private var mechBuffers: [MechSound: AVAudioPCMBuffer] = [:]
    private var configObserver: NSObjectProtocol?

    init() {
        let format = engine.mainMixerNode.outputFormat(forBus: 0)
        let stereo = AVAudioFormat(standardFormatWithSampleRate: format.sampleRate > 0 ? format.sampleRate : 44_100, channels: 2)!

        [player, inputMixer, varispeed, eq, saturation, mechPlayer].forEach { engine.attach($0) }
        let noiseNode = noise.makeNode(format: stereo)
        engine.attach(noiseNode)
        self.noiseNode = noiseNode

        engine.connect(player, to: inputMixer, format: nil)
        engine.connect(inputMixer, to: varispeed, format: stereo)
        engine.connect(varispeed, to: eq, format: stereo)
        engine.connect(eq, to: saturation, format: stereo)
        engine.connect(saturation, to: engine.mainMixerNode, format: stereo)
        engine.connect(noiseNode, to: engine.mainMixerNode, format: stereo)
        engine.connect(mechPlayer, to: engine.mainMixerNode, format: stereo)

        let low = eq.bands[0]
        low.filterType = .lowShelf
        low.frequency = 200
        low.bypass = false
        let high = eq.bands[1]
        high.filterType = .highShelf
        high.frequency = 10_000
        high.bypass = false

        saturation.loadFactoryPreset(.multiDistortedSquared)
        saturation.preGain = -6
        saturation.wetDryMix = 0

        for sound in MechSound.allCases {
            mechBuffers[sound] = MechSynth.buffer(for: sound, format: stereo)
        }

        LevelTap.install(on: saturation) { [weak self] l, r in
            Task { @MainActor in self?.reportLevels(l, r) }
        }

        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.restartAfterDeviceChange() }
        }

        apply(params)
        volume = 0.6
    }

    // MARK: Brano

    /// Carica un file e restituisce la durata in secondi.
    func load(_ url: URL) throws -> Double {
        stopPlayer()
        file = nil
        let newFile = try AVAudioFile(forReading: url)
        guard newFile.length > 0 else { throw SourceError.unsupported }
        file = newFile
        startFrame = 0
        pausedPosition = 0
        engine.disconnectNodeOutput(player)
        engine.connect(player, to: inputMixer, format: newFile.processingFormat)
        return Double(newFile.length) / newFile.processingFormat.sampleRate
    }

    var duration: Double {
        guard let file else { return 0 }
        return Double(file.length) / file.processingFormat.sampleRate
    }

    /// Posizione attuale in secondi.
    var position: Double {
        guard let file else { return 0 }
        guard isPlaying else { return pausedPosition }
        guard let nodeTime = player.lastRenderTime,
              let playerTime = player.playerTime(forNodeTime: nodeTime) else { return lastKnownPosition }
        let frame = startFrame + playerTime.sampleTime
        lastKnownPosition = min(duration, max(0, Double(frame) / file.processingFormat.sampleRate))
        return lastKnownPosition
    }

    func play() throws {
        guard !isPlaying else { return }
        guard file != nil else { throw SourceError.unsupported }
        // AVAudioPlayerNode.play() a motore fermo fa chiudere l'app.
        guard startEngineIfNeeded() else { throw SourceError.noAudioOutput }
        if pausedPosition >= duration { pausedPosition = 0 }
        lastKnownPosition = pausedPosition
        schedule(from: pausedPosition)
        player.play()
        isPlaying = true
        noise.running = true
        startWobble()
    }

    func pause() {
        guard isPlaying else { return }
        pausedPosition = position
        stopPlayer()
    }

    func stop() {
        stopPlayer()
        pausedPosition = 0
    }

    func seek(to seconds: Double) {
        let target = min(max(0, seconds), max(0, duration - 0.05))
        if isPlaying {
            stopPlayer()
            pausedPosition = target
            resume()
        } else {
            pausedPosition = target
        }
    }

    /// Riprende dopo un'interruzione interna; se non riesce avvisa il deck.
    private func resume() {
        do {
            try play()
        } catch {
            onFailed?(error as? SourceError ?? .unsupported)
        }
    }

    private func schedule(from seconds: Double) {
        guard let file else { return }
        let sampleRate = file.processingFormat.sampleRate
        startFrame = min(file.length, AVAudioFramePosition(seconds * sampleRate))
        let remaining = AVAudioFrameCount(max(0, file.length - startFrame))
        guard remaining > 0 else { return }
        scheduleToken += 1
        let token = scheduleToken
        player.scheduleSegment(file, startingFrame: startFrame, frameCount: remaining, at: nil,
                               completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self, self.scheduleToken == token, self.isPlaying else { return }
                self.stopPlayer()
                self.pausedPosition = self.duration
                self.onFinished?()
            }
        }
    }

    private func stopPlayer() {
        // Cambiando il gettone, il completamento provocato da stop() viene ignorato.
        scheduleToken += 1
        player.stop()
        isPlaying = false
        noise.running = false
        wobbleTimer?.invalidate()
        wobbleTimer = nil
        onLevels?(0, 0)
    }

    // MARK: Effetti

    func apply(_ p: EffectParameters) {
        params = p
        eq.bands[0].gain = p.lowShelfGain
        eq.bands[1].gain = p.highShelfGain
        saturation.wetDryMix = p.saturationMix
        noise.hissLevel = p.hissLevel
        noise.crackleLevel = p.crackleLevel
        varispeed.rate = p.rate
    }

    /// Volume 0…1.
    var volume: Float {
        get { engine.mainMixerNode.outputVolume }
        set { engine.mainMixerNode.outputVolume = max(0, min(1, newValue)) }
    }

    /// Oscillazione della velocità del nastro: lenta (wow) e rapida (flutter).
    private func startWobble() {
        wobbleTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.wobbleTick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        wobbleTimer = timer
    }

    private func wobbleTick() {
        wobblePhase += 1.0 / 60
        let wow = Double(params.wowDepth) * sin(2 * .pi * 0.5 * wobblePhase)
        let flutter = Double(params.flutterDepth) * sin(2 * .pi * 6 * wobblePhase)
        varispeed.rate = params.rate * Float(1 + wow + flutter)
    }

    // MARK: Rumori meccanici

    func playMech(_ sound: MechSound) {
        guard let buffer = mechBuffers[sound] else { return }
        guard startEngineIfNeeded() else { return }
        mechPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !mechPlayer.isPlaying { mechPlayer.play() }
    }

    // MARK: Motore

    /// Falso se non c'è un'uscita audio o il motore non parte.
    @discardableResult
    private func startEngineIfNeeded() -> Bool {
        guard !engine.isRunning else { return true }
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.sampleRate > 0, output.channelCount > 0 else { return false }
        engine.prepare()
        do {
            try engine.start()
            return true
        } catch {
            NSLog("Reel Deck: impossibile avviare l'audio: \(error.localizedDescription)")
            return false
        }
    }

    private func restartAfterDeviceChange() {
        let wasPlaying = isPlaying
        let at = wasPlaying ? lastKnownPosition : pausedPosition
        stopPlayer()
        pausedPosition = at
        if wasPlaying { resume() } else { startEngineIfNeeded() }
    }

    private func reportLevels(_ l: Float, _ r: Float) {
        guard isPlaying else { return }
        onLevels?(l, r)
    }
}
