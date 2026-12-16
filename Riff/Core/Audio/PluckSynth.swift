import AVFoundation

final class PluckSynth {
    private struct Voice {
        let buffer: UnsafeMutablePointer<Float>
        var length = 2
        var index = 0
        var delay = 0
        var remaining = 0
        var damping: Float = 0.996
        var coefficient: Float = 0
        var lastInput: Float = 0
        var lastOutput: Float = 0
        var gain: Float = 1

        mutating func next() -> Float {
            let current = buffer[index]
            let nextIndex = index + 1 == length ? 0 : index + 1
            let averaged = damping * 0.5 * (current + buffer[nextIndex])
            let tuned = coefficient * averaged + lastInput - coefficient * lastOutput
            lastInput = averaged
            lastOutput = tuned
            buffer[index] = tuned
            index = nextIndex
            remaining -= 1
            let fade: Float = remaining < 2048 ? Float(max(0, remaining)) / 2048 : 1
            return current * gain * fade
        }
    }

    private static let capacity = 4096
    private var voices: [Voice]
    private var pending: [(frequency: Double, delay: Double)] = []
    private var hasPending = false
    private let lock = NSLock()
    private(set) var sampleRate: Double = 44100
    private(set) var format: AVAudioFormat?

    init(voiceCount: Int = 6) {
        voices = (0..<voiceCount).map { _ in
            let pointer = UnsafeMutablePointer<Float>.allocate(capacity: PluckSynth.capacity)
            pointer.initialize(repeating: 0, count: PluckSynth.capacity)
            return Voice(buffer: pointer)
        }
    }

    deinit {
        for voice in voices {
            voice.buffer.deallocate()
        }
    }

    func makeNode(sampleRate: Double) -> AVAudioSourceNode {
        self.sampleRate = sampleRate
        let nodeFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        format = nodeFormat
        return AVAudioSourceNode(format: nodeFormat) { [unowned self] _, _, frameCount, bufferList in
            self.render(frames: Int(frameCount), bufferList: bufferList)
            return noErr
        }
    }

    func pluck(_ frequencies: [Double], spread: Double = 0) {
        lock.lock()
        pending = frequencies.enumerated().map { (frequency: $0.element, delay: Double($0.offset) * spread) }
        hasPending = true
        lock.unlock()
    }

    private func render(frames: Int, bufferList: UnsafeMutablePointer<AudioBufferList>) {
        if lock.try() {
            if hasPending {
                let count = min(pending.count, voices.count)
                for offset in 0..<voices.count {
                    if offset < count {
                        start(voice: offset, frequency: pending[offset].frequency, delay: pending[offset].delay)
                    } else {
                        voices[offset].remaining = 0
                    }
                }
                hasPending = false
            }
            lock.unlock()
        }
        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        for frame in 0..<frames {
            var sample: Float = 0
            for voice in 0..<voices.count {
                if voices[voice].remaining <= 0 { continue }
                if voices[voice].delay > 0 {
                    voices[voice].delay -= 1
                    continue
                }
                sample += voices[voice].next()
            }
            let output = max(-1, min(1, sample * 0.32))
            for buffer in buffers {
                guard let data = buffer.mData else { continue }
                data.assumingMemoryBound(to: Float.self)[frame] = output
            }
        }
    }

    private func start(voice: Int, frequency: Double, delay: Double) {
        guard frequency > 20 else { return }
        let period = sampleRate / frequency
        let length = max(2, min(PluckSynth.capacity - 1, Int(period - 0.6)))
        let fraction = Float(period - 0.5 - Double(length))
        let buffer = voices[voice].buffer
        var smoothed: Float = 0
        for index in 0..<length {
            let noise = Float.random(in: -1...1)
            smoothed = smoothed * 0.35 + noise * 0.65
            buffer[index] = smoothed
        }
        voices[voice].length = length
        voices[voice].index = 0
        voices[voice].delay = Int(delay * sampleRate)
        voices[voice].remaining = Int(sampleRate * 3.5)
        voices[voice].damping = frequency < 160 ? 0.998 : 0.9965
        voices[voice].coefficient = (1 - fraction) / (1 + fraction)
        voices[voice].lastInput = 0
        voices[voice].lastOutput = 0
        voices[voice].gain = frequency < 160 ? 0.95 : 0.8
    }
}

final class SoundBoard {
    static let shared = SoundBoard()

    private let engine = AVAudioEngine()
    private let synth = PluckSynth(voiceCount: 8)
    private var isConfigured = false

    func strum(midiNotes: [Int], reference: Double, spread: Double = 0.035) {
        let frequencies = midiNotes.map { Pitch.frequency(midi: Double($0), reference: reference) }
        do {
            try AudioSession.activateForPlayback(mixWithOthers: true)
            if !isConfigured {
                let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
                let node = synth.makeNode(sampleRate: rate > 0 ? rate : 44100)
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: synth.format)
                isConfigured = true
            }
            if !engine.isRunning {
                engine.prepare()
                try engine.start()
            }
            synth.pluck(frequencies, spread: spread)
        } catch {
            return
        }
    }

    func stop() {
        if engine.isRunning {
            engine.stop()
        }
    }
}
