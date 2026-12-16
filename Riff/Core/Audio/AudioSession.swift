import AVFoundation
import Accelerate

enum AudioSession {
    static func activateForListening() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothA2DP])
        try session.setActive(true)
    }

    static func activateForPlayback(mixWithOthers: Bool = false) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: mixWithOthers ? [.mixWithOthers] : [])
        try session.setActive(true)
    }
}

final class SpectrumAnalyzer {
    let size: Int
    private let log2n: vDSP_Length
    private let setup: FFTSetup
    private let window: [Float]
    private var frame: [Float]
    private var real: [Float]
    private var imaginary: [Float]

    init(size: Int) {
        self.size = size
        let exponent = vDSP_Length(log2(Double(size)).rounded())
        log2n = exponent
        setup = vDSP_create_fftsetup(exponent, FFTRadix(kFFTRadix2))!
        var hann = [Float](repeating: 0, count: size)
        vDSP_hann_window(&hann, vDSP_Length(size), Int32(vDSP_HANN_NORM))
        window = hann
        frame = [Float](repeating: 0, count: size)
        real = [Float](repeating: 0, count: size / 2)
        imaginary = [Float](repeating: 0, count: size / 2)
    }

    deinit {
        vDSP_destroy_fftsetup(setup)
    }

    func magnitudes(_ signal: [Float], from start: Int) -> [Float] {
        let half = size / 2
        let available = max(0, min(size, signal.count - start))
        for index in 0..<size {
            frame[index] = index < available ? signal[start + index] * window[index] : 0
        }
        var output = [Float](repeating: 0, count: half)
        real.withUnsafeMutableBufferPointer { realPointer in
            imaginary.withUnsafeMutableBufferPointer { imaginaryPointer in
                var split = DSPSplitComplex(realp: realPointer.baseAddress!, imagp: imaginaryPointer.baseAddress!)
                frame.withUnsafeBufferPointer { framePointer in
                    framePointer.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) { complex in
                        vDSP_ctoz(complex, 2, &split, 1, vDSP_Length(half))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                output.withUnsafeMutableBufferPointer { outputPointer in
                    vDSP_zvabs(&split, 1, outputPointer.baseAddress!, 1, vDSP_Length(half))
                }
            }
        }
        output[0] = 0
        return output
    }
}
