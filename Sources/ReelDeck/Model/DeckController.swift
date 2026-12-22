import AppKit
import DeckCore
import SwiftUI
import UniformTypeIdentifiers

/// Lo stato di tutto il deck: sorgente, trasporto, comandi, animazioni.
@MainActor
final class DeckController: ObservableObject {
    // MARK: Stato visibile

    @Published var mode: DeckMode { didSet { modeChanged(from: oldValue) } }
    @Published private(set) var source: SourceKind = .local
    @Published private(set) var transport: TransportState = .stopped
    @Published private(set) var isLoaded = false

    @Published private(set) var title = ""
    @Published private(set) var artist = ""
    @Published private(set) var position: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var trackIndex = 0
    @Published private(set) var trackCount = 0
    /// Messaggio mostrato sul display al posto del titolo (errori, istruzioni).
    @Published private(set) var message: String?

    /// Posizione degli aghi dei VU, 0…1.
    @Published private(set) var needles: (left: Double, right: Double) = (0, 0)
    /// Passo dello scorrimento del titolo.
    @Published private(set) var marqueeStep = 0

    /// Angoli (gradi) delle bobine o dei mozzi della cassetta e del piatto.
    @Published private(set) var supplyAngle: Double = 0
    @Published private(set) var takeUpAngle: Double = 0
    @Published private(set) var platterAngle: Double = 0
    /// Braccio del giradischi appoggiato sul disco.
    @Published private(set) var tonearmDown = false

    @Published var volume: Double { didSet { volumeChanged() } }
    @Published var tapeType: TapeType { didSet { settingChanged(); save() } }
    @Published var speed: TurntableSpeed { didSet { settingChanged(); save() } }
    @Published var tapeOn: Bool { didSet { settingChanged(); save() } }
    @Published var warmOn: Bool { didSet { settingChanged(); save() } }
    @Published var mechOn: Bool { didSet { save() } }
    @Published var nrOn: Bool { didSet { settingChanged(); save() } }
    @Published var crackleOn: Bool { didSet { settingChanged(); save() } }

    /// Il foglio di scelta della sorgente (tasto LOAD/EJECT).
    @Published var showSourcePicker = false

    // MARK: Geometria condivisa con le viste

    /// Nastro in unità relative al raggio della bobina.
    static let reelTape = TapeGeometry(hub: 0.3, full: 0.93)
    /// Nastro attorno ai mozzi della cassetta, in unità relative al raggio massimo.
    static let cassetteTape = TapeGeometry(hub: 0.42, full: 1.0)

    var progress: Double {
        if duration <= 0 { return isLoaded ? 0.35 : 0 }
        return Progress.of(position: position, duration: duration)
    }

    var isPlaying: Bool { transport == .playing }

    // MARK: Parti interne

    private let audio = AudioEngine()
    private let nowPlaying = NowPlaying()
    private var machine = TransportMachine()
    private var playlist: [URL] = []
    private var external: ExternalPlayer?
    private var tapMeter: AnyObject?
    private var lastTapAttempt = Date.distantPast
    /// Ultima volta che l'ascolto dell'app esterna ha dato un segnale non nullo.
    private var lastTapSignal = Date.distantPast
    /// Attesa prima di rifare un ascolto muto: cresce a ogni tentativo a vuoto.
    private var tapRetryDelay: Double = 3
    /// Fino a quando un errore di comando resta sul display anche se l'app esterna risponde.
    private var messageHeldUntil = Date.distantPast

    private var timer: Timer?
    private var lastTick = Date()
    private var lastRefresh = Date.distantPast
    private var lastMarquee = Date()
    private var lastSearchStep = Date.distantPast
    private var searchPosition: Double = 0
    private var resumeAfterSearch = false
    private var lastLevelsAt = Date.distantPast
    private var rawLevels: (Float, Float) = (0, 0)
    private var leftNeedle = NeedleBallistics()
    private var rightNeedle = NeedleBallistics()
    /// Velocità di motori e piatto, con inerzia (0 fermo, 1 velocità normale, ±12 in avvolgimento).
    private var reelSpeed: Double = 0
    private var platterSpeed: Double = 0
    private var lastExternalVolume: Double = -1

    private let defaults = UserDefaults.standard

    // MARK: Avvio

    init() {
        let d = UserDefaults.standard
        mode = DeckMode(rawValue: d.string(forKey: "mode") ?? "") ?? .reel
        volume = d.object(forKey: "volume") as? Double ?? 7
        tapeType = TapeType(rawValue: d.string(forKey: "tapeType") ?? "") ?? .metal
        speed = d.string(forKey: "speed") == "45" ? .rpm45 : .rpm33
        tapeOn = d.object(forKey: "tapeOn") as? Bool ?? true
        warmOn = d.object(forKey: "warmOn") as? Bool ?? true
        mechOn = d.object(forKey: "mechOn") as? Bool ?? true
        nrOn = d.object(forKey: "nrOn") as? Bool ?? true
        crackleOn = d.object(forKey: "crackleOn") as? Bool ?? true

        audio.onLevels = { [weak self] l, r in self?.receiveLevels(l, r) }
        audio.onFinished = { [weak self] in self?.trackFinished() }
        audio.onFailed = { [weak self] error in self?.playbackFailed(error) }
        settingChanged()
        volumeChanged()
        restoreLastSource()

        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func restoreLastSource() {
        let last = SourceKind(rawValue: defaults.string(forKey: "source") ?? "") ?? .local
        if last == .local, let path = defaults.string(forKey: "folder") {
            loadFolder(URL(fileURLWithPath: path), playSound: false)
        } else if last != .local {
            select(last)
        } else {
            message = idleMessage
        }
    }

    private var idleMessage: String {
        mode == .vinyl ? "PREMI LOAD PER UN DISCO" : "PREMI LOAD PER UN NASTRO"
    }

    // MARK: Sorgenti

    /// Sceglie la sorgente dal foglio del tasto LOAD.
    func select(_ kind: SourceKind) {
        showSourcePicker = false
        if kind == .local {
            openFolder()
            return
        }
        stopEverything()
        playlist = []
        source = kind
        defaults.set(kind.rawValue, forKey: "source")
        external = ExternalPlayers.make(kind)
        isLoaded = true
        nowPlaying.deactivate()
        lastExternalVolume = -1
        messageHeldUntil = .distantPast
        tapRetryDelay = 3
        title = kind.label
        artist = ""
        trackIndex = 0
        trackCount = 0
        position = 0
        duration = 0
        mech(.load)
        refreshExternal()
        startTapMeter()
    }

    /// Apre il pannello di scelta di una cartella (o di singoli brani).
    func openFolder() {
        showSourcePicker = false
        let panel = NSOpenPanel()
        panel.title = "Scegli la cartella con i brani"
        panel.prompt = "Carica"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.audio, .folder]
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return }
        if panel.urls.count == 1 {
            loadFolder(panel.urls[0], playSound: true)
        } else {
            loadFiles(panel.urls, folder: nil)
        }
    }

    /// Espelle nastro o disco.
    func eject() {
        showSourcePicker = false
        stopEverything()
        isLoaded = false
        playlist = []
        external = nil
        source = .local
        title = ""
        artist = ""
        position = 0
        duration = 0
        trackCount = 0
        nowPlaying.deactivate()
        defaults.removeObject(forKey: "folder")
        defaults.set(SourceKind.local.rawValue, forKey: "source")
        message = idleMessage
        mech(.load)
    }

    private func loadFolder(_ url: URL, playSound: Bool) {
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        if isDirectory.boolValue {
            let contents = (try? FileManager.default.contentsOfDirectory(
                at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
            loadFiles(contents, folder: url, playSound: playSound)
        } else {
            loadFiles([url], folder: url, playSound: playSound)
        }
    }

    private func loadFiles(_ urls: [URL], folder: URL?, playSound: Bool = true) {
        let files = PlaylistFilter.audioFiles(urls)
        stopEverything()
        external = nil
        source = .local
        defaults.set(SourceKind.local.rawValue, forKey: "source")
        if let folder { defaults.set(folder.path, forKey: "folder") }
        guard !files.isEmpty else {
            playlist = []
            isLoaded = false
            show(.emptyFolder)
            return
        }
        playlist = files
        trackCount = files.count
        guard loadFirstPlayable(from: 0) else {
            // Nessun file leggibile: loadTrack ha già scritto il motivo sul display.
            playlist = []
            trackCount = 0
            isLoaded = false
            return
        }
        isLoaded = true
        activateNowPlaying()
        if playSound { mech(.load) }
    }

    /// Carica il primo brano leggibile da `index` in poi, saltando i file rovinati.
    private func loadFirstPlayable(from index: Int) -> Bool {
        playlist.indices.dropFirst(index).contains { loadTrack($0) }
    }

    /// Falso se il file non si può leggere.
    @discardableResult
    private func loadTrack(_ index: Int) -> Bool {
        guard playlist.indices.contains(index) else { return false }
        let url = playlist[index]
        do {
            duration = try audio.load(url)
            trackIndex = index
            position = 0
            title = PlaylistFilter.title(for: url)
            artist = url.deletingLastPathComponent().lastPathComponent
            message = nil
            return true
        } catch {
            show(.unsupported)
            return false
        }
    }

    // MARK: Trasporto

    private func startPlayback() {
        do {
            try audio.play()
        } catch {
            playbackFailed(error as? SourceError ?? .unsupported)
        }
    }

    /// Il brano locale non può suonare: il deck si ferma e lo dice sul display.
    private func playbackFailed(_ error: SourceError) {
        machine.handle(.stop)
        transport = machine.state
        show(error)
        updateNowPlaying()
    }

    func command(_ c: TransportCommand) {
        if c != .release { mech(.button) }
        guard isLoaded else {
            if c != .release { message = idleMessage }
            return
        }
        switch source {
        case .local: localCommand(c)
        default: externalCommand(c)
        }
    }

    private func localCommand(_ c: TransportCommand) {
        let before = machine.state
        switch c {
        case .play:
            machine.handle(.play)
            if machine.state == .playing {
                message = nil
                startPlayback()
            } else {
                audio.pause()
            }
        case .stop:
            machine.handle(.stop)
            audio.pause()
        case .rewind, .fastForward:
            if !before.isSearching {
                resumeAfterSearch = before == .playing
                searchPosition = audio.position
                audio.pause()
            }
            machine.handle(c)
        case .release:
            guard before.isSearching else { return }
            machine.handle(.release)
            audio.seek(to: searchPosition)
            position = searchPosition
            if resumeAfterSearch, machine.state == .playing { startPlayback() }
        case .skip:
            nextTrack()
        }
        transport = machine.state
        updateNowPlaying()
    }

    private func externalCommand(_ c: TransportCommand) {
        guard let external else { return }
        do {
            switch c {
            case .play:
                try external.playPause()
                machine.handle(.play)
            case .stop:
                try external.pause()
                machine.handle(.stop)
            case .rewind, .fastForward:
                machine.handle(c)
                lastSearchStep = .distantPast
            case .release:
                machine.handle(.release)
            case .skip:
                try external.next()
            }
            transport = machine.state
            message = nil
            messageHeldUntil = .distantPast
            lastRefresh = .distantPast
        } catch {
            showCommandError(error)
        }
    }

    private func nextTrack() {
        guard !playlist.isEmpty else { return }
        let wasPlaying = machine.state == .playing
        audio.stop()
        if loadFirstPlayable(from: trackIndex + 1) {
            if wasPlaying { startPlayback() }
        } else {
            machine.handle(.stop)
            _ = loadFirstPlayable(from: 0)
        }
        transport = machine.state
        updateNowPlaying()
    }

    private func previousTrack() {
        guard !playlist.isEmpty else { return }
        let wasPlaying = machine.state == .playing
        if position > 3 || trackIndex == 0 {
            audio.seek(to: 0)
            position = 0
        } else {
            audio.stop()
            // Il precedente leggibile, oppure di nuovo il brano attuale.
            if !(0..<trackIndex).reversed().contains(where: { loadTrack($0) }) { loadTrack(trackIndex) }
            if wasPlaying { startPlayback() }
        }
        updateNowPlaying()
    }

    private func trackFinished() {
        if loadFirstPlayable(from: trackIndex + 1) {
            startPlayback()
        } else {
            machine.handle(.stop)
            transport = machine.state
            _ = loadFirstPlayable(from: 0)
        }
        updateNowPlaying()
    }

    private func stopEverything() {
        audio.stop()
        machine.handle(.stop)
        transport = .stopped
        stopTapMeter()
        rawLevels = (0, 0)
    }

    // MARK: Sorgenti esterne

    private func refreshExternal() {
        guard let external else { return }
        do {
            if let track = try external.refresh() {
                title = track.title
                artist = track.artist
                duration = track.duration
                if !machine.state.isSearching { position = track.position }
                if !machine.state.isSearching {
                    let state: TransportState = track.isPlaying ? .playing
                        : (machine.state == .stopped ? .stopped : .paused)
                    machine.sync(to: state)
                    transport = state
                }
            } else {
                title = external.kind.label
                artist = ""
                duration = 0
                position = 0
                if !machine.state.isSearching {
                    machine.sync(to: .stopped)
                    transport = .stopped
                }
            }
            if Date() >= messageHeldUntil { message = nil }
        } catch let error as SourceError {
            // Alla riapertura l'app ha un nuovo processo audio: la misura va rifatta da capo.
            if case .appNotRunning = error { stopTapMeter() }
            show(error)
        } catch {
            show(.unsupported)
        }
    }

    private func startTapMeter() {
        guard #available(macOS 14.2, *), let external else { return }
        stopTapMeter()
        lastTapAttempt = Date()
        let meter = ProcessTapMeter(bundleID: external.bundleID)
        do {
            try meter.start { [weak self] l, r in
                Task { @MainActor in self?.receiveTapLevels(l, r) }
            }
            tapMeter = meter
        } catch {
            // L'app non sta ancora suonando: si riprova più tardi dal ciclo.
            tapMeter = nil
        }
    }

    private func receiveTapLevels(_ l: Float, _ r: Float) {
        guard tapMeter != nil else { return }
        if max(l, r) > 0.000_01 {
            lastTapSignal = Date()
            tapRetryDelay = 3
        }
        receiveLevels(l, r)
    }

    /// Se l'app suona ma l'ascolto resta muto, lo rifà da capo: succede quando il permesso arriva
    /// dopo l'avvio dell'ascolto, o quando l'app apre un nuovo processo audio alla partenza del brano.
    private func restartSilentTapMeter(now: Date) {
        guard tapMeter != nil, transport == .playing,
              now.timeIntervalSince(max(lastTapSignal, lastTapAttempt)) > tapRetryDelay else { return }
        tapRetryDelay = min(30, tapRetryDelay * 2)
        startTapMeter()
    }

    private func stopTapMeter() {
        if #available(macOS 14.2, *), let meter = tapMeter as? ProcessTapMeter {
            meter.stop()
        }
        tapMeter = nil
    }

    // MARK: Comandi e impostazioni

    private var effectSettings: EffectSettings {
        EffectSettings(mode: mode, tapeType: tapeType, tape: tapeOn, warm: warmOn,
                       noiseReduction: nrOn, crackle: crackleOn, speed: speed)
    }

    private func settingChanged() {
        audio.apply(EffectParameters.from(effectSettings))
    }

    /// Da chiamare quando l'utente usa un deviatore, per il rumore della leva.
    func leverMoved() { mech(.lever) }

    private func modeChanged(from old: DeckMode) {
        guard old != mode else { return }
        settingChanged()
        save()
        mech(.lever)
        if !isLoaded { message = idleMessage }
    }

    private func volumeChanged() {
        let fraction = max(0, min(10, volume)) / 10
        audio.volume = Float(pow(fraction, 1.6))
        save()
        if let scripted = external as? ScriptedPlayer, abs(fraction - lastExternalVolume) >= 0.01 {
            lastExternalVolume = fraction
            try? scripted.setVolume(fraction)
        }
    }

    private func mech(_ sound: MechSound) {
        guard mechOn else { return }
        audio.playMech(sound)
    }

    private func show(_ error: SourceError) {
        message = SourceMessage.text(for: error)
    }

    /// Un errore di comando resta leggibile per qualche secondo: la rilettura dello stato non lo cancella.
    private func showCommandError(_ error: Error) {
        show(error as? SourceError ?? .unsupported)
        messageHeldUntil = Date().addingTimeInterval(4)
    }

    private func save() {
        defaults.set(mode.rawValue, forKey: "mode")
        defaults.set(volume, forKey: "volume")
        defaults.set(tapeType.rawValue, forKey: "tapeType")
        defaults.set(speed == .rpm45 ? "45" : "33", forKey: "speed")
        defaults.set(tapeOn, forKey: "tapeOn")
        defaults.set(warmOn, forKey: "warmOn")
        defaults.set(mechOn, forKey: "mechOn")
        defaults.set(nrOn, forKey: "nrOn")
        defaults.set(crackleOn, forKey: "crackleOn")
    }

    // MARK: Tasti multimediali

    private func activateNowPlaying() {
        nowPlaying.activate(.init(
            toggle: { [weak self] in self?.command(.play) },
            play: { [weak self] in if self?.transport != .playing { self?.command(.play) } },
            pause: { [weak self] in if self?.transport == .playing { self?.command(.play) } },
            next: { [weak self] in self?.command(.skip) },
            previous: { [weak self] in self?.previousTrack() },
            seek: { [weak self] seconds in
                self?.audio.seek(to: seconds)
                self?.position = seconds
            }
        ))
        updateNowPlaying()
    }

    private func updateNowPlaying() {
        guard source == .local else { return }
        nowPlaying.update(title: title, artist: artist, duration: duration,
                          position: audio.position, playing: transport == .playing)
    }

    // MARK: Ciclo di animazione

    private func receiveLevels(_ l: Float, _ r: Float) {
        rawLevels = (l, r)
        lastLevelsAt = Date()
    }

    private func tick() {
        let now = Date()
        let dt = min(0.1, now.timeIntervalSince(lastTick))
        lastTick = now

        // Posizione
        if source == .local {
            if transport.isSearching {
                let direction: Double = transport == .rewinding ? -1 : 1
                searchPosition = min(max(0, searchPosition + direction * 50 * dt), max(0, duration - 0.5))
                position = searchPosition
            } else if transport == .playing {
                position = audio.position
            }
        } else if external != nil {
            if transport == .playing { position += dt }
            if duration > 0 { position = min(position, duration) }
            if transport.isSearching, now.timeIntervalSince(lastSearchStep) > 0.3 {
                lastSearchStep = now
                do {
                    try external?.seek(by: transport == .rewinding ? -10 : 10)
                } catch {
                    showCommandError(error)
                }
            }
            if now.timeIntervalSince(lastRefresh) > 0.5 {
                lastRefresh = now
                refreshExternal()
            }
            if tapMeter == nil, now.timeIntervalSince(lastTapAttempt) > 2 {
                startTapMeter()
            }
            restartSilentTapMeter(now: now)
        }

        // Aghi dei VU
        if now.timeIntervalSince(lastLevelsAt) > 0.3 { rawLevels = (0, 0) }
        let l = leftNeedle.step(target: LevelScale.needle(rms: rawLevels.0), dt: dt)
        let r = rightNeedle.step(target: LevelScale.needle(rms: rawLevels.1), dt: dt)
        if abs(l - needles.left) > 0.0005 || abs(r - needles.right) > 0.0005 { needles = (l, r) }

        // Bobine e mozzi: la velocità angolare dipende dal raggio del nastro avvolto.
        let targetReel: Double = switch transport {
        case .playing: 1
        case .rewinding: -12
        case .fastForwarding: 12
        default: 0
        }
        reelSpeed += (targetReel - reelSpeed) * min(1, dt * (abs(targetReel) > 1 ? 2.5 : 8))
        if abs(reelSpeed) > 0.001, mode != .vinyl {
            let geometry = mode == .reel ? Self.reelTape : Self.cassetteTape
            let radii = geometry.radii(progress: progress)
            let linear = mode == .reel ? 0.9 : 0.55
            let degrees = 180 / Double.pi
            supplyAngle = (supplyAngle + linear / radii.supply * reelSpeed * dt * degrees).truncatingRemainder(dividingBy: 360)
            takeUpAngle = (takeUpAngle + linear / radii.takeUp * reelSpeed * dt * degrees).truncatingRemainder(dividingBy: 360)
        }

        // Piatto del giradischi con avvio e arresto graduali.
        let platterTarget: Double = (mode == .vinyl && isLoaded && transport != .stopped && transport != .paused) ? 1 : 0
        platterSpeed += (platterTarget - platterSpeed) * min(1, dt * (platterTarget > platterSpeed ? 3 : 1.2))
        if platterSpeed > 0.001 {
            platterAngle = (platterAngle + speed.rpm * 6 * platterSpeed * dt).truncatingRemainder(dividingBy: 360)
        }
        let armDown = mode == .vinyl && isLoaded && transport != .stopped
        if armDown != tonearmDown { tonearmDown = armDown }

        // Scorrimento del titolo
        if now.timeIntervalSince(lastMarquee) > 0.22 {
            lastMarquee = now
            marqueeStep += 1
        }
    }
}
