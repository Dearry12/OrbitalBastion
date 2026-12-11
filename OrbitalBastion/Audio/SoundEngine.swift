import AVFoundation

enum SoundEffect {
    case keeperShot
    case laserBeam
    case shieldParry
    case shatterCrit
    case overdrivePulse
    case levelUp
    case stageClear
    case coreHit
}

final class SoundEngine {
    static let shared = SoundEffectPlayer()
}

final class SoundEffectPlayer {
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44100.0
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var isReady = false

    init() {
        setupAudioSession()
        prebuildBuffers()
        setupEngine()
    }

    private func setupAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func setupEngine() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: format)
        playerNode.volume = 0.45
        do {
            try engine.start()
            isReady = true
        } catch {
            isReady = false
        }
    }

    private func prebuildBuffers() {
        buffers[.keeperShot]     = synthesizeTone(freqStart: 780, freqEnd: 320, duration: 0.07, wave: .triangle, gain: 0.25)
        buffers[.laserBeam]      = synthesizeTone(freqStart: 1250, freqEnd: 240, duration: 0.16, wave: .sawtooth, gain: 0.35)
        buffers[.shieldParry]    = synthesizeTone(freqStart: 920, freqEnd: 1680, duration: 0.14, wave: .sine, gain: 0.45)
        buffers[.shatterCrit]    = synthesizeTone(freqStart: 1480, freqEnd: 620, duration: 0.12, wave: .square, gain: 0.30)
        buffers[.overdrivePulse] = synthesizeTone(freqStart: 260, freqEnd: 65, duration: 0.34, wave: .sawtooth, gain: 0.50)
        buffers[.coreHit]        = synthesizeTone(freqStart: 160, freqEnd: 48, duration: 0.24, wave: .square, gain: 0.45)
        buffers[.levelUp]        = synthesizeArpeggio(freqs: [523.25, 659.25, 783.99, 1046.50], stepDuration: 0.07, gain: 0.38)
        buffers[.stageClear]     = synthesizeArpeggio(freqs: [440.0, 554.37, 659.25, 880.0, 1108.73], stepDuration: 0.09, gain: 0.42)
    }

    func play(_ effect: SoundEffect) {
        guard !SaveManager.shared.isSFXMuted else { return }
        guard isReady, let buffer = buffers[effect] else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !playerNode.isPlaying {
            playerNode.play()
        }
    }

    private enum WaveShape { case sine, triangle, square, sawtooth }

    private func synthesizeTone(freqStart: Double, freqEnd: Double, duration: Double, wave: WaveShape, gain: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount

        guard let channelData = buffer.floatChannelData?[0] else { return nil }
        var phase: Double = 0.0

        for i in 0..<Int(frameCount) {
            let progress = Double(i) / Double(frameCount)
            let freq = freqStart + (freqEnd - freqStart) * progress
            let envelope = Float(pow(1.0 - progress, 1.6))

            phase += (2.0 * .pi * freq) / sampleRate
            let normalized = phase.truncatingRemainder(dividingBy: 2.0 * .pi) / (2.0 * .pi)

            let rawSample: Double
            switch wave {
            case .sine:     rawSample = sin(phase)
            case .triangle: rawSample = 4.0 * abs(normalized - 0.5) - 1.0
            case .square:   rawSample = normalized < 0.5 ? 1.0 : -1.0
            case .sawtooth: rawSample = 2.0 * normalized - 1.0
            }

            channelData[i] = Float(rawSample) * envelope * gain
        }
        return buffer
    }

    private func synthesizeArpeggio(freqs: [Double], stepDuration: Double, gain: Float) -> AVAudioPCMBuffer? {
        let totalDuration = Double(freqs.count) * stepDuration
        let frameCount = AVAudioFrameCount(sampleRate * totalDuration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount

        guard let channelData = buffer.floatChannelData?[0] else { return nil }
        let framesPerStep = Int(sampleRate * stepDuration)
        var phase: Double = 0.0

        for i in 0..<Int(frameCount) {
            let stepIdx = min(freqs.count - 1, i / max(1, framesPerStep))
            let localProgress = Double(i % max(1, framesPerStep)) / Double(max(1, framesPerStep))
            let freq = freqs[stepIdx]
            let env = Float(1.0 - localProgress * 0.65)

            phase += (2.0 * .pi * freq) / sampleRate
            channelData[i] = Float(sin(phase)) * env * gain
        }
        return buffer
    }
}
