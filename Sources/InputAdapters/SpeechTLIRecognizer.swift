// Architecture: PortsAndAdapters
// Layer: Input adapter
import Foundation
import AVFoundation
import Speech
import SwiftUI

@MainActor
final class SpeechTLIRecognizer: ObservableObject {
    @Published private(set) var transcriptTLI = ""
    @Published private(set) var recordingTLI = false
    @Published private(set) var levelsTLI: [CGFloat] = Array(repeating: 0.08, count: 32)
    @Published var errorTLIMessage: String?

    private let recognizerTLI = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var audioEngineTLI: AVAudioEngine?
    private var recognitionRequestTLI: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTaskTLI: SFSpeechRecognitionTask?

    func startTLI() async {
        guard !recordingTLI else { return }
        errorTLIMessage = nil
        guard await requestPermissionsTLI() else {
            errorTLIMessage = "未获得麦克风或语音识别权限，请在系统设置中允许。"
            return
        }
        guard let recognizerTLI, recognizerTLI.isAvailable else {
            errorTLIMessage = "当前设备暂不支持语音识别。"
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if #available(iOS 16.0, *) {
                request.addsPunctuation = true
            }
            recognitionRequestTLI = request

            let engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                request.append(buffer)
                let level = Self.levelTLI(from: buffer)
                Task { @MainActor in
                    guard let self else { return }
                    var next = self.levelsTLI
                    next.append(level)
                    if next.count > 32 { next.removeFirst(next.count - 32) }
                    self.levelsTLI = next
                }
            }
            engine.prepare()
            try engine.start()
            audioEngineTLI = engine
            recordingTLI = true
            transcriptTLI = ""

            recognitionTaskTLI = recognizerTLI.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        self.transcriptTLI = result.bestTranscription.formattedString
                    }
                    if error != nil {
                        self.stopTLI()
                    }
                }
            }
        } catch {
            errorTLIMessage = "无法开始录音：\(error.localizedDescription)"
            stopTLI()
        }
    }

    func stopTLI() {
        audioEngineTLI?.inputNode.removeTap(onBus: 0)
        audioEngineTLI?.stop()
        audioEngineTLI = nil
        recognitionRequestTLI?.endAudio()
        recognitionTaskTLI?.cancel()
        recognitionRequestTLI = nil
        recognitionTaskTLI = nil
        recordingTLI = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func requestPermissionsTLI() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else { return false }
        let recordStatus = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        return recordStatus
    }

    private static func levelTLI(from buffer: AVAudioPCMBuffer) -> CGFloat {
        guard let channel = buffer.floatChannelData?[0] else { return 0.08 }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return 0.08 }
        var sum: Float = 0
        for index in 0..<count {
            sum += channel[index] * channel[index]
        }
        let rms = sqrt(sum / Float(count))
        return CGFloat(min(1, max(0.06, rms * 8)))
    }
}

struct VoiceInputTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    @StateObject private var speechTLI = SpeechTLIRecognizer()
    let onUseTLI: (String) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(speechTLI.recordingTLI ? "正在聆听…" : "点击麦克风开始说话")
                    .font(.system(size: 14))
                    .foregroundStyle(TLITheme.secondaryText)

                HStack(alignment: .center, spacing: 3) {
                    ForEach(Array(speechTLI.levelsTLI.enumerated()), id: \.offset) { _, level in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(TLITheme.brand.opacity(0.7))
                            .frame(width: 5, height: max(6, level * 70))
                    }
                }
                .frame(height: 76)
                .animation(.easeOut(duration: 0.12), value: speechTLI.levelsTLI)

                ZStack(alignment: .topLeading) {
                    if speechTLI.transcriptTLI.isEmpty {
                        Text("识别到的文字会显示在这里")
                            .font(.system(size: 14))
                            .foregroundStyle(TLITheme.placeholderText)
                            .padding(12)
                    }
                    ScrollView {
                        Text(speechTLI.transcriptTLI)
                            .font(.system(size: 15))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                    }
                }
                .frame(minHeight: 120, maxHeight: 160)
                .background(TLITheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                if let error = speechTLI.errorTLIMessage {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.danger)
                        .multilineTextAlignment(.center)
                }

                Button {
                    if speechTLI.recordingTLI {
                        speechTLI.stopTLI()
                    } else {
                        Task { await speechTLI.startTLI() }
                    }
                } label: {
                    Image(systemName: speechTLI.recordingTLI ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(speechTLI.recordingTLI ? TLITheme.danger : TLITheme.brand)
                }
                .accessibilityLabel(speechTLI.recordingTLI ? "停止录音" : "开始录音")

                Spacer()
            }
            .padding(16)
            .background(TLITheme.background)
            .navigationTitle("语音输入")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        speechTLI.stopTLI()
                        dismissTLI()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("使用文本") {
                        speechTLI.stopTLI()
                        onUseTLI(speechTLI.transcriptTLI)
                        dismissTLI()
                    }
                    .fontWeight(.semibold)
                    .disabled(speechTLI.transcriptTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onDisappear {
                speechTLI.stopTLI()
            }
        }
        .presentationDetents([.large])
    }
}
