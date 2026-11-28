import SwiftUI

struct ContentView: View {
    @StateObject private var injection = CallInjectionManager()
    private let appURL = URL(string: "https://ylct.lzc2006.cn/")!

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Circle()
                    .fill(injection.callActive ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)

                Text(injection.statusText)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Spacer(minLength: 6)

                Button {
                    Task { await injection.toggleInjection() }
                } label: {
                    Text(injection.injectionEnabled ? "关闭注入" : "开启注入")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(injection.injectionEnabled ? Color.red.opacity(0.12) : Color.blue)
                        .foregroundStyle(injection.injectionEnabled ? Color.red : Color.white)
                        .clipShape(Capsule())
                }

                Button {
                    injection.openAccessibilitySettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 16, weight: .semibold))
                        .padding(7)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            WebView(url: appURL, manager: injection)
                .ignoresSafeArea(edges: .bottom)

            HStack {
                Button {
                    injection.speak("我是听障骑手，请用文字和我沟通，谢谢。")
                } label: {
                    Label("测试注入语音", systemImage: "waveform")
                        .font(.footnote.weight(.semibold))
                }

                Spacer()

                if injection.permission == .serviceDisabled || injection.permission == .denied {
                    Button("打开系统设置") {
                        injection.openAccessibilitySettings()
                    }
                    .font(.footnote)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
        }
        .task {
            await injection.start()
        }
    }
}
