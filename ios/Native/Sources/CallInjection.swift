import AVFAudio
import Accessibility
import Combine
import SwiftUI

@MainActor
final class CallInjectionManager: NSObject, ObservableObject {
    @Published var permission: AVAudioApplication.MicrophoneInjectionPermission = .undetermined
    @Published var callActive = false
    @Published var injectionEnabled = false
    @Published var statusText = "未检查通话注入"
    @Published var lastSpoken = ""
    @Published var voiceGender = "female"
    @Published var voiceStatus = "云端 TTS"
    @Published var autoInjection: Bool = true

    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private var presetPlayer: AVAudioPlayer?

    private static let presetFiles: [String: String] = [
        "餐放门口了，麻烦您取一下": "preset_door",
        "我在小区门口，马上到": "preset_gate",
        "我拍张照给您确认": "preset_photo",
        "电梯需要刷卡，能帮我按一下吗": "preset_elevator",
        "放门口鞋柜上了，谢谢": "preset_shoe",
        "我是听障骑手，请用文字沟通": "preset_deaf",
        "我是听障骑手，请用文字和我沟通，谢谢。": "preset_sign"
    ]
    private var ttsTask: Task<Void, Never>?
    private var speechGeneration = 0
    private var capabilityObserver: NSObjectProtocol?
    private var mediaResetObserver: NSObjectProtocol?

    private let autoInjectionKey = "ylct.autoInjection"

    override init() {
        autoInjection = UserDefaults.standard.object(forKey: autoInjectionKey) as? Bool ?? true
        super.init()
        voiceGender = UserDefaults.standard.string(forKey: "ylct.voiceGender") == "male" ? "male" : "female"
        synthesizer.delegate = self
    }

    func setAutoInjection(_ enabled: Bool) {
        autoInjection = enabled
        UserDefaults.standard.set(enabled, forKey: autoInjectionKey)
    }

    deinit {
        if let capabilityObserver { NotificationCenter.default.removeObserver(capabilityObserver) }
        if let mediaResetObserver { NotificationCenter.default.removeObserver(mediaResetObserver) }
    }

    func start() async {
        callActive = AVAudioSession.sharedInstance().isMicrophoneInjectionAvailable
        permission = AVAudioApplication.shared.microphoneInjectionPermission
        if autoInjection, permission == .granted {
            applyInjectionMode()
        }

        capabilityObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.microphoneInjectionCapabilitiesChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let available = note.userInfo?[AVAudioSessionMicrophoneInjectionIsAvailableKey] as? Bool ?? false
            Task { @MainActor in
                self?.callActive = available
                if available, self?.injectionEnabled == true {
                    self?.applyInjectionMode()
                }
                self?.refreshStatus()
            }
        }

        mediaResetObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                if self?.injectionEnabled == true { self?.applyInjectionMode() }
            }
        }

        refreshStatus()
    }

    func refreshPermissions() {
        permission = AVAudioApplication.shared.microphoneInjectionPermission
        callActive = AVAudioSession.sharedInstance().isMicrophoneInjectionAvailable
        if permission != .granted { injectionEnabled = false }
        refreshStatus()
    }

    func requestAndEnable() async {
        refreshPermissions()
        if permission == .undetermined {
            permission = await AVAudioApplication.requestMicrophoneInjectionPermission()
        }
        guard permission == .granted else {
            injectionEnabled = false
            refreshStatus()
            return
        }
        applyInjectionMode()
        refreshStatus()
    }

    func disableInjection() {
        try? AVAudioSession.sharedInstance().setPreferredMicrophoneInjectionMode(.none)
        injectionEnabled = false
        refreshStatus()
    }

    func toggle() async {
        if injectionEnabled { disableInjection() } else { await requestAndEnable() }
    }

    var voiceName: String { voiceGender == "male" ? "苏打" : "冰糖" }

    func setVoice(_ gender: String) {
        voiceGender = gender == "male" ? "male" : "female"
        UserDefaults.standard.set(voiceGender, forKey: "ylct.voiceGender")
    }

    func speak(_ text: String, usePreset: Bool = true) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        stopSpeaking()
        speechGeneration += 1
        let generation = speechGeneration
        if injectionEnabled { applyInjectionMode() }
        lastSpoken = clean
        if usePreset, playPreset(clean) { return }
        print("[YLCT] speak injection=\(injectionEnabled) call=\(callActive) voice=\(voiceName) gen=\(generation)")
        lastSpoken = clean

        let voice = voiceName
        ttsTask = Task { [weak self] in
            do {
                let data = try await Self.fetchCloudTTS(text: clean, voice: voice)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard let self, self.speechGeneration == generation else { return }
                    self.playCloudAudio(data, text: clean, generation: generation)
                }
            } catch {
                guard !Task.isCancelled else { return }
                print("[YLCT] cloud TTS failed: \(error.localizedDescription)")
                await MainActor.run {
                    guard let self, self.speechGeneration == generation else { return }
                    self.speakLocal(clean, generation: generation)
                }
            }
        }
    }

    private static func fetchCloudTTS(text: String, voice: String) async throws -> Data {
        var components = URLComponents(string: "https://ylct.lzc2006.cn/api/tts")!
        components.queryItems = [
            URLQueryItem(name: "text", value: text),
            URLQueryItem(name: "voice", value: voice)
        ]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw BackendError.badStatus((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        guard data.count > 1000 else { throw BackendError.empty }
        return data
    }

    private func playPreset(_ text: String) -> Bool {
        guard let base = Self.presetFiles[text] else { return false }
        let suffix = voiceGender == "male" ? "m" : "f"
        guard let url = Bundle.main.url(forResource: "\(base)_\(suffix)", withExtension: "wav") else {
            print("[YLCT] preset missing", base, suffix)
            return false
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = 1.0
            player.prepareToPlay()
            player.play()
            presetPlayer = player
            voiceStatus = "静态 · \(voiceName)"
            print("[YLCT] playing static preset", base, suffix)
            return true
        } catch {
            print("[YLCT] preset play failed: \(error.localizedDescription)")
            return false
        }
    }

    private func playCloudAudio(_ data: Data, text: String, generation: Int) {
        guard generation == speechGeneration else { return }
        do {
            audioPlayer?.stop()
            let player = try AVAudioPlayer(data: data)
            player.volume = 1.0
            player.prepareToPlay()
            player.play()
            audioPlayer = player
            voiceStatus = "云端 · \(voiceName)"
            print("[YLCT] playing MiMo cloud audio")
        } catch {
            print("[YLCT] AVAudioPlayer failed: \(error.localizedDescription)")
            speakLocal(text, generation: generation)
        }
    }

    private func speakLocal(_ text: String, generation: Int? = nil) {
        if let generation, generation != speechGeneration { return }
        voiceStatus = "系统语音回退"
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredVoice()
        utterance.rate = 0.48
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        speechGeneration += 1
        ttsTask?.cancel()
        ttsTask = nil
        audioPlayer?.stop()
        audioPlayer = nil
        presetPlayer?.stop()
        presetPlayer = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    func openAccessibilitySettings() {
        Task {
            do {
                try await AccessibilitySettings.openSettings(for: .allowAppsToAddAudioToCalls)
            } catch {
                statusText = "请手动打开：设置 → 辅助功能 → 音频与视觉 → 通话中添加音频"
            }
        }
    }

    private func preferredVoice() -> AVSpeechSynthesisVoice? {
        let all = AVSpeechSynthesisVoice.speechVoices()
        let current = AVSpeechSynthesisVoice.currentLanguageCode()
        let currentVoices = all.filter { $0.language == current }
        let zhVoices = all.filter { $0.language.hasPrefix("zh") }
        return currentVoices.first(where: { $0.quality == .premium })
            ?? currentVoices.first(where: { $0.quality == .enhanced })
            ?? currentVoices.first
            ?? zhVoices.first(where: { $0.quality == .premium })
            ?? zhVoices.first(where: { $0.quality == .enhanced })
            ?? zhVoices.first
    }

    private func applyInjectionMode() {
        do {
            try AVAudioSession.sharedInstance().setPreferredMicrophoneInjectionMode(.spokenAudio)
            injectionEnabled = true
            print("[YLCT] injection mode enabled")
        } catch {
            injectionEnabled = false
            print("[YLCT] injection mode failed: \(error.localizedDescription)")
        }
    }

    private func refreshStatus() {
        if permission == .serviceDisabled {
            statusText = "系统未开启「通话中添加音频」"
        } else if permission == .denied {
            statusText = "未授权麦克风注入"
        } else if permission == .undetermined {
            statusText = "等待授权麦克风注入"
        } else if callActive {
            statusText = injectionEnabled ? "通话中 · 语音注入已开启" : "通话中 · 可开启语音注入"
        } else {
            statusText = injectionEnabled ? "注入已开启（等待通话）" : "未在通话中"
        }
    }
}

extension CallInjectionManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print("[YLCT] TTS started")
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("[YLCT] TTS finished")
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        print("[YLCT] TTS cancelled")
    }
}
