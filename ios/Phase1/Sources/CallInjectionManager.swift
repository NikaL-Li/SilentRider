import AVFAudio
import Accessibility
import Combine
import SwiftUI

@MainActor
final class CallInjectionManager: NSObject, ObservableObject {
    @Published var permission: AVAudioApplication.MicrophoneInjectionPermission = .undetermined
    @Published var callActive = false
    @Published var injectionEnabled = false
    @Published var statusText = "正在检查通话注入环境…"
    @Published var lastSpoken = ""

    private let synthesizer = AVSpeechSynthesizer()
    private var capabilityObserver: NSObjectProtocol?
    private var mediaResetObserver: NSObjectProtocol?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    deinit {
        if let capabilityObserver {
            NotificationCenter.default.removeObserver(capabilityObserver)
        }
        if let mediaResetObserver {
            NotificationCenter.default.removeObserver(mediaResetObserver)
        }
    }

    func start() async {
        // Apple sample: initialize the shared session so injection notifications arrive.
        _ = AVAudioSession.sharedInstance()
        permission = AVAudioApplication.shared.microphoneInjectionPermission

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

        // Apple sample: re-apply injection mode after media services reset.
        mediaResetObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                if self?.injectionEnabled == true {
                    self?.applyInjectionMode()
                }
            }
        }

        refreshStatus()
    }

    func requestAndEnable() async {
        if permission == .undetermined {
            permission = await AVAudioApplication.requestMicrophoneInjectionPermission()
        }

        guard permission == .granted else {
            injectionEnabled = false
            refreshStatus()
            return
        }

        do {
            try AVAudioSession.sharedInstance().setPreferredMicrophoneInjectionMode(.spokenAudio)
            injectionEnabled = true
            statusText = callActive ? "通话中 · 已开启语音注入" : "已开启注入（通话开始后生效）"
        } catch {
            injectionEnabled = false
            statusText = "开启失败：\(error.localizedDescription)"
        }
    }

    func disableInjection() {
        try? AVAudioSession.sharedInstance().setPreferredMicrophoneInjectionMode(.none)
        injectionEnabled = false
        refreshStatus()
    }

    func toggleInjection() async {
        if injectionEnabled {
            disableInjection()
        } else {
            await requestAndEnable()
        }
    }

    func speak(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        if injectionEnabled {
            applyInjectionMode()
        }
        print("[YLCT] speak injection=\(injectionEnabled) call=\(callActive) session=\(AVAudioSession.sharedInstance().category.rawValue)")

        let utterance = AVSpeechUtterance(string: clean)
        utterance.voice = preferredChineseVoice()
        utterance.rate = 0.48
        utterance.volume = 1.0
        utterance.pitchMultiplier = 1.0
        lastSpoken = clean
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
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

    private func preferredChineseVoice() -> AVSpeechSynthesisVoice? {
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
            print("[YLCT] injection mode re-applied")
        } catch {
            print("[YLCT] re-apply injection failed: \(error.localizedDescription)")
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
            statusText = injectionEnabled ? "通话中 · 已开启语音注入" : "通话中 · 可开启语音注入"
        } else {
            statusText = injectionEnabled ? "已开启注入（等待通话）" : "未在通话中"
        }
    }
}

extension CallInjectionManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print("[YLCT] TTS started: \(utterance.speechString)")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("[YLCT] TTS finished")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        print("[YLCT] TTS cancelled")
    }
}
