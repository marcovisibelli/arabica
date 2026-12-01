// Captures everything playing through the Mac's audio output (Zoom, Teams,
// Meet in a browser, ...) via ScreenCaptureKit and writes raw PCM to stdout:
// 32-bit float, little-endian, mono, 16 kHz — exactly what Whisper wants.
//
// Build: swiftc -O -o bin/sysaudio capture/SystemAudioCapture.swift
// Needs Screen & System Audio Recording permission for the terminal app.

import AVFoundation
import CoreMedia
import Foundation
import ScreenCaptureKit

let targetRate: Double = 16_000

func log(_ s: String) {
    FileHandle.standardError.write(("[sysaudio] " + s + "\n").data(using: .utf8)!)
}

final class Capturer: NSObject, SCStreamOutput, SCStreamDelegate {
    private var stream: SCStream?
    private let out = FileHandle.standardOutput
    private let queue = DispatchQueue(label: "sysaudio.audio")
    private var converter: AVAudioConverter?
    private var inFormat: AVAudioFormat?
    private let outFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: targetRate, channels: 1, interleaved: false)!

    func start() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false, onScreenWindowsOnly: true)
        guard let display = content.displays.first else {
            throw NSError(domain: "sysaudio", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "No display found"])
        }
        let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
        let cfg = SCStreamConfiguration()
        cfg.capturesAudio = true
        cfg.excludesCurrentProcessAudio = true
        cfg.sampleRate = 48_000
        cfg.channelCount = 2
        // We only want audio; keep the (mandatory) video stream tiny and slow.
        cfg.width = 2
        cfg.height = 2
        cfg.minimumFrameInterval = CMTime(value: 1, timescale: 1)

        let s = SCStream(filter: filter, configuration: cfg, delegate: self)
        try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
        try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await s.startCapture()
        stream = s
        log("capturing system audio")
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sb: CMSampleBuffer,
                of type: SCStreamOutputType) {
        guard type == .audio, sb.isValid, let desc = sb.formatDescription,
              let asbd = desc.audioStreamBasicDescription else { return }

        if inFormat == nil {
            var a = asbd
            guard let f = AVAudioFormat(streamDescription: &a),
                  let c = AVAudioConverter(from: f, to: outFormat) else {
                log("unsupported input format: \(asbd)")
                return
            }
            inFormat = f
            converter = c
            log("input \(Int(asbd.mSampleRate)) Hz, \(asbd.mChannelsPerFrame) ch -> 16000 Hz mono")
        }
        guard let inFormat, let converter else { return }

        let frames = AVAudioFrameCount(sb.numSamples)
        guard frames > 0,
              let inBuf = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: frames) else { return }
        inBuf.frameLength = frames
        let st = CMSampleBufferCopyPCMDataIntoAudioBufferList(
            sb, at: 0, frameCount: Int32(frames), into: inBuf.mutableAudioBufferList)
        guard st == noErr else { return }

        let cap = AVAudioFrameCount(Double(frames) * targetRate / inFormat.sampleRate) + 64
        guard let outBuf = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: cap) else { return }
        var fed = false
        var err: NSError?
        converter.convert(to: outBuf, error: &err) { _, status in
            if fed {
                status.pointee = .noDataNow
                return nil
            }
            fed = true
            status.pointee = .haveData
            return inBuf
        }
        if let err { log("convert error: \(err)"); return }
        guard outBuf.frameLength > 0, let ch = outBuf.floatChannelData else { return }
        out.write(Data(bytes: ch[0], count: Int(outBuf.frameLength) * MemoryLayout<Float>.size))
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        log("stream stopped: \(error.localizedDescription)")
        exit(1)
    }
}

signal(SIGPIPE, SIG_DFL)  // parent went away -> just die
let capturer = Capturer()
Task {
    do {
        try await capturer.start()
    } catch {
        log("failed to start: \(error.localizedDescription)")
        log("Grant permission: System Settings > Privacy & Security > Screen & System Audio Recording > enable the app that runs Arabica (Arabica.app or your terminal), then restart it.")
        exit(2)
    }
}
dispatchMain()
