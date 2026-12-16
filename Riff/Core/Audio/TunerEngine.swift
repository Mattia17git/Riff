import AVFoundation
import Accelerate

struct PitchEstimate {
    let frequency: Double
    let clarity: Double
    let level: Float
}

final class PitchDetector {
    private let size: Int
    private var difference: [Float]

    init(size: Int) {
        self.size = size
        difference = [Float](repeating: 1, count: size / 2 + 2)
    }

    func estimate(_ samples: UnsafePointer<Float>, sampleRate: Double, minimumFrequency: Double = 55, maximumFrequency: Double = 1400) -> PitchEstimate? {
        let window = size / 2
        var level: Float = 0
        vDSP_rmsqv(samples, 1, &level, vDSP_Length(size))
        guard level > 0.004 else { return nil }

        let tauMin = max(2, Int(sampleRate / maximumFrequency))
        let tauMax = min(window - 2, Int(sampleRate / minimumFrequency))
        guard tauMax > tauMin + 2 else { return nil }

        var energyStart: Float = 0
        vDSP_svesq(samples, 1, &energyStart, vDSP_Length(window))

        var runningSum: Float = 0
        difference[0] = 1
        for tau in 1...(tauMax + 1) {
            var energyLag: Float = 0
            vDSP_svesq(samples + tau, 1, &energyLag, vDSP_Length(window))
            var cross: Float = 0
            vDSP_dotpr(samples, 1, samples + tau, 1, &cross, vDSP_Length(window))
            let value = max(0, energyStart + energyLag - 2 * cross)
            runningSum += value
            difference[tau] = runningSum > 0 ? value * Float(tau) / runningSum : 1
        }

        var chosen = -1
        var tau = tauMin
        while tau <= tauMax {
            if difference[tau] < 0.15 {
                while tau + 1 <= tauMax && difference[tau + 1] < difference[tau] {
                    tau += 1
                }
                chosen = tau
                break
            }
            tau += 1
        }

        if chosen < 0 {
            var best = tauMin
            for candidate in tauMin...tauMax where difference[candidate] < difference[best] {
                best = candidate
            }
            guard difference[best] < 0.3 else { return nil }
            chosen = best
        }

        let previous = difference[chosen - 1]
        let current = difference[chosen]
        let next = difference[chosen + 1]
        let denominator = previous - 2 * current + next
        let shift = abs(denominator) > 1e-9 ? 0.5 * (previous - next) / denominator : 0
        let refined = Double(chosen) + Double(max(-1, min(1, shift)))
        guard refined > 0 else { return nil }
        return PitchEstimate(frequency: sampleRate / refined, clarity: Double(1 - current), level: level)
    }
}

enum TunerError: Error {
    case noInput
}

final class TunerEngine {
    var onEstimate: ((PitchEstimate?) -> Void)?

    private let engine = AVAudioEngine()
    private let detector = PitchDetector(size: 4096)
    private let synth = PluckSynth(voiceCount: 1)
    private let queue = DispatchQueue(label: "riff.tuner.analysis", qos: .userInitiated)
    private var samples = [Float](repeating: 0, count: 4096)
    private var synthAttached = false
    private var configurationObserver: NSObjectProtocol?
    private(set) var isRunning = false

    init() {
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            self?.restart()
        }
    }

    deinit {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
    }

    func start() throws {
        guard !isRunning else { return }
        try AudioSession.activateForListening()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw TunerError.noInput }
        let sampleRate = format.sampleRate

        if !synthAttached {
            let node = synth.makeNode(sampleRate: sampleRate)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: synth.format)
            synthAttached = true
        }

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
            self?.receive(buffer, sampleRate: sampleRate)
        }
        engine.prepare()
        try engine.start()
        isRunning = true
    }

    func stop() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
    }

    func playReference(frequency: Double) {
        synth.pluck([frequency])
    }

    private func restart() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        try? start()
    }

    private func receive(_ buffer: AVAudioPCMBuffer, sampleRate: Double) {
        guard let channel = buffer.floatChannelData?[0] else { return }
        let incoming = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
        queue.async { [weak self] in
            self?.analyze(incoming, sampleRate: sampleRate)
        }
    }

    private func analyze(_ incoming: [Float], sampleRate: Double) {
        let size = samples.count
        if incoming.count >= size {
            samples = Array(incoming.suffix(size))
        } else {
            samples.removeFirst(incoming.count)
            samples.append(contentsOf: incoming)
        }
        let estimate = samples.withUnsafeBufferPointer { pointer in
            detector.estimate(pointer.baseAddress!, sampleRate: sampleRate)
        }
        DispatchQueue.main.async { [weak self] in
            self?.onEstimate?(estimate)
        }
    }
}

final class MetronomeEngine {
    var onBeat: ((Int) -> Void)?

    private let engine = AVAudioEngine()
    private var node: AVAudioSourceNode?
    private var sampleRate: Double = 44100
    private var tempo: Double = 100
    private var beatsPerBar = 4
    private var samplesUntilBeat = 0
    private var beatIndex = 0
    private var clickPhase: Double = 0
    private var clickRemaining = 0
    private var clickLength = 1
    private var clickFrequency: Double = 1000
    private(set) var isRunning = false

    func configure(tempo: Double, beatsPerBar: Int) {
        self.tempo = max(30, min(300, tempo))
        self.beatsPerBar = max(1, beatsPerBar)
    }

    func start() throws {
        guard !isRunning else { return }
        try AudioSession.activateForPlayback(mixWithOthers: true)
        if node == nil {
            let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
            sampleRate = rate > 0 ? rate : 44100
            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
            let source = AVAudioSourceNode(format: format) { [unowned self] _, _, frameCount, bufferList in
                self.render(frames: Int(frameCount), bufferList: bufferList)
                return noErr
            }
            engine.attach(source)
            engine.connect(source, to: engine.mainMixerNode, format: format)
            node = source
        }
        samplesUntilBeat = 0
        beatIndex = 0
        clickRemaining = 0
        engine.prepare()
        try engine.start()
        isRunning = true
    }

    func stop() {
        guard isRunning else { return }
        engine.stop()
        isRunning = false
    }

    private func render(frames: Int, bufferList: UnsafeMutablePointer<AudioBufferList>) {
        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        let samplesPerBeat = max(1, Int(sampleRate * 60 / tempo))
        let bar = beatsPerBar
        for frame in 0..<frames {
            if samplesUntilBeat <= 0 {
                let beat = beatIndex % bar
                clickFrequency = beat == 0 ? 1760 : 1100
                clickLength = Int(sampleRate * (beat == 0 ? 0.045 : 0.03))
                clickRemaining = clickLength
                clickPhase = 0
                beatIndex = beat + 1
                samplesUntilBeat = samplesPerBeat
                DispatchQueue.main.async { [weak self] in
                    self?.onBeat?(beat)
                }
            }
            samplesUntilBeat -= 1
            var sample: Float = 0
            if clickRemaining > 0 {
                let progress = Double(clickLength - clickRemaining) / Double(clickLength)
                let envelope = pow(1 - progress, 3)
                sample = Float(sin(clickPhase) * envelope * 0.85)
                clickPhase += 2 * Double.pi * clickFrequency / sampleRate
                clickRemaining -= 1
            }
            for buffer in buffers {
                guard let data = buffer.mData else { continue }
                data.assumingMemoryBound(to: Float.self)[frame] = sample
            }
        }
    }
}
