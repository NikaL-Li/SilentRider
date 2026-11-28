import AVFAudio
import Foundation
import Speech

@MainActor
final class SpeechRecognizer: ObservableObject {
    @Published var isRecording = false
    @Published var transcript = ""
    @Published var authorized = false
    @Published var microphoneAuthorized = false
    @Published var speechAuthorized = false
    @Published var permissionText = "未检查"
    @Published var errorText: String?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private var ownsSession = false
    private var generation = 0

    func refreshStatus() {
        microphoneAuthorized = AVAudioApplication.shared.recordPermission == .granted
        speechAuthorized = SFSpeechRecognizer.authorizationStatus() == .authorized
        authorized = microphoneAuthorized && speechAuthorized
        permissionText = authorized ? "已授权" : "未授权"
    }
    func requestAuthorization() async {
        if SFSpeechRecognizer.authorizationStatus() == .notDetermined {
            _ = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
            }
        }
        guard !Task.isCancelled else { return }
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else { refreshStatus(); return }
        if AVAudioApplication.shared.recordPermission == .undetermined { _ = await AVAudioApplication.requestRecordPermission() }
        refreshStatus()
    }
    func toggleListening() { if isRecording { stop() } else { start() } }
    func start() {
        refreshStatus()
        guard authorized else { errorText = "请在「我的 → 权限管理」中开启麦克风和语音识别。"; return }
        guard let recognizer, recognizer.isAvailable else { errorText = "当前语音识别不可用，请检查网络，或改用大字牌。"; return }
        stop()
        let currentGeneration = generation
        transcript = ""
        errorText = nil
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            ownsSession = true
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            self.request = request
            let input = engine.inputNode
            let format = input.inputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                errorText = "麦克风暂时被占用，请结束其他录音后重试。"
                stop()
                return
            }
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }
            tapInstalled = true
            engine.prepare()
            try engine.start()
            isRecording = true
            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, self.generation == currentGeneration else { return }
                    if let result { self.transcript = result.bestTranscription.formattedString }
                    if error != nil || (result?.isFinal ?? false) {
                        if error != nil, self.transcript.isEmpty { self.errorText = "没有听清，请靠近对方后重试。" }
                        self.stop()
                    }
                }
            }
        } catch {
            errorText = "麦克风启动失败，请稍后重试。"
            stop()
        }
    }
    func stop() {
        generation += 1
        if engine.isRunning { engine.stop() }
        if tapInstalled { engine.inputNode.removeTap(onBus: 0); tapInstalled = false }
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        isRecording = false
        // A view disappearing must not deactivate audio that belongs to call playback.
        if ownsSession {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
            ownsSession = false
        }
    }
}
