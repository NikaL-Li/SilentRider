import SwiftUI

struct DialogueView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showSign = false
    @State private var manualText = ""
    @State private var listeningMode = false
    @State private var requesting = false
    @State private var listeningTask: Task<Void, Never>?
    @State private var confirmComplete = false
    @FocusState private var editing: Bool

    private var suggestions: [String] {
        app.mode == .pickup ? ["我是听障骑手，请用文字沟通"] : [
            "餐放门口了，麻烦您取一下", "我在小区门口，马上到", "我拍张照给您确认",
            "电梯需要刷卡，能帮我按一下吗", "放门口鞋柜上了，谢谢", "我是听障骑手，请用文字沟通"
        ]
    }
    private var pickupSentence: String {
        var text = "您好，我来取餐。"
        if !app.pickup.code.isEmpty { text += "取餐码是\(app.pickup.code)。" }
        if !app.pickup.phone.isEmpty { text += "手机尾号\(app.pickup.phone.suffix(4))。" }
        return text + "我是听障骑手，请用文字和我沟通，谢谢。"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    Picker("沟通方式", selection: $listeningMode) {
                        Text("帮我说").tag(false)
                        Text("面对面听").tag(true)
                    }.pickerStyle(.segmented).accessibilityIdentifier("dialogue.mode")
                    if listeningMode { listeningCard }
                    else {
                        contextCard
                        voicePicker
                        suggestionsCard
                        if !app.injection.lastSpoken.isEmpty { lastSpoken }
                        if app.mode == .deliver, let id = app.activeDeliveryID {
                            Button { confirmComplete = true } label: {
                                Label(app.currentDeliveryCompleted ? "这一单已记入记录" : "这单已送达，记一单", systemImage: "checkmark.circle")
                                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 48)
                            }.disabled(app.currentDeliveryCompleted).foregroundStyle(Color.ylctMint)
                                .confirmationDialog("确认已经送达？", isPresented: $confirmComplete, titleVisibility: .visible) {
                                    Button("确认完成") { app.completeOrder(id: id) }
                                }
                        }
                    }
                    callStatus
                }.padding(20)
            }.scrollDismissesKeyboard(.interactively).background(YLCTBackground())
                .safeAreaInset(edge: .bottom) { if listeningMode { listeningControl } else { composer } }
                .navigationTitle(app.mode == .pickup ? "取餐沟通" : "送餐沟通").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSign = true } label: { Label("大字牌", systemImage: "textformat.size") }.font(.subheadline.weight(.semibold))
                    }
                    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完成") { editing = false } }
                }
                .fullScreenCover(isPresented: $showSign) { SignView().environmentObject(app) }
        }.tint(.ylctBlue)
            .onAppear {
                #if DEBUG && targetEnvironment(simulator)
                if CommandLine.arguments.contains("--review-listen") { listeningMode = true }
                #endif
            }
            .onChange(of: listeningMode) { _, listening in
                editing = false
                if !listening { listeningTask?.cancel(); app.speech.stop() }
                else { app.injection.stopSpeaking() }
            }
            .onDisappear { listeningTask?.cancel(); app.speech.stop(); app.injection.stopSpeaking() }
    }

    private var voicePicker: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Label("播报声音", systemImage: "speaker.wave.2").font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Picker("播报声音", selection: Binding(get: { app.injection.voiceGender }, set: { app.injection.setVoice($0) })) {
                Text("女声 · 冰糖").tag("female")
                Text("男声 · 苏打").tag("male")
            }.pickerStyle(.menu).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
        }
    }
    private var suggestionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("点一句，帮你说").font(.headline).foregroundStyle(Color.ylctText)
                Spacer()
                Label("离线可用", systemImage: "checkmark.circle.fill").font(.caption).foregroundStyle(Color.ylctMint)
            }
            ForEach(suggestions, id: \.self) { text in
                Button { app.speak(text) } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(Color.ylctBlue).frame(width: 22)
                        Text(text).font(.body.weight(.medium)).foregroundStyle(Color.ylctText).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }.padding(16).frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                        .background(Color.ylctSurface, in: RoundedRectangle(cornerRadius: 18))
                        .overlay { RoundedRectangle(cornerRadius: 18).stroke(Color.ylctStroke, lineWidth: 0.7) }
                }.buttonStyle(PressStyle()).accessibilityLabel("播报：\(text)").accessibilityHint("使用本机常用语音频")
            }
        }
    }
    @ViewBuilder private var contextCard: some View {
        if app.mode == .pickup, !app.pickup.code.isEmpty || !app.pickup.merchant.isEmpty || !app.pickup.phone.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label(app.pickup.merchant.isEmpty ? "这一单的取餐信息" : app.pickup.merchant, systemImage: "bag.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctMint)
                if !app.pickup.code.isEmpty {
                    Text(app.pickup.code).font(.system(.largeTitle, design: .rounded, weight: .bold)).foregroundStyle(Color.ylctText).textSelection(.enabled)
                }
                if !app.pickup.phone.isEmpty { Text("手机尾号 \(app.pickup.phone.suffix(4))").font(.subheadline).foregroundStyle(Color.ylctTextSecondary) }
                Button { app.speak(pickupSentence, usePreset: false) } label: {
                    Label("播报取餐信息 · 需联网", systemImage: "speaker.wave.2").font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                }.foregroundStyle(Color.ylctBlue)
            }.frame(maxWidth: .infinity, alignment: .leading).ylctCard()
        } else if app.mode == .deliver, !app.address.summary.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label("这一单送到", systemImage: "mappin.and.ellipse").font(.caption.weight(.semibold)).foregroundStyle(Color.ylctBlue)
                Text(app.address.summary).font(.headline).foregroundStyle(Color.ylctText).textSelection(.enabled)
                if !app.address.note.isEmpty { Text(app.address.note).font(.subheadline).foregroundStyle(Color.ylctTextSecondary) }
            }.frame(maxWidth: .infinity, alignment: .leading).ylctCard(padding: 16)
        }
    }
    private var lastSpoken: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("最近播报", systemImage: "waveform").font(.caption.weight(.semibold)).foregroundStyle(Color.ylctTextSecondary)
                Spacer()
                Button("停止播报") { app.injection.stopSpeaking() }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctDanger).frame(minHeight: 44)
            }
            Text(app.injection.lastSpoken).font(.body).foregroundStyle(Color.ylctText).textSelection(.enabled)
        }.ylctCard(padding: 16)
    }
    private var composer: some View {
        VStack(alignment: .leading, spacing: 8) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
            layout {
                Text("自己打字，替你说").font(.caption.weight(.semibold))
                if !typeSize.isAccessibilitySize { Spacer() }
                Text("需联网，失败时尝试系统语音").font(.caption2)
            }.foregroundStyle(Color.ylctTextSecondary)
            HStack(alignment: .bottom, spacing: 10) {
                TextField("输入想说的话…", text: $manualText, axis: .vertical)
                    .lineLimit(1...4).font(.body).padding(14).foregroundStyle(Color.ylctText)
                    .background(Color.ylctField, in: RoundedRectangle(cornerRadius: 16)).focused($editing)
                    .accessibilityLabel("要播报的文字")
                Button(action: sendManual) {
                    Image(systemName: "speaker.wave.2.fill").font(.headline).foregroundStyle(.white)
                        .frame(width: 50, height: 50).background(Color.ylctAction, in: RoundedRectangle(cornerRadius: 16))
                }.buttonStyle(PressStyle()).disabled(manualText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(manualText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1)
                    .accessibilityLabel("播报输入的文字")
            }
        }.padding(16).background(.regularMaterial)
    }
    private func sendManual() {
        let text = manualText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        editing = false
        app.speak(text, usePreset: false)
    }
    private var listeningCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: app.speech.isRecording ? "waveform" : "ear.badge.waveform").font(.title).foregroundStyle(Color.ylctBlue)
                Spacer()
                Text(app.speech.isRecording ? "正在转写" : "等待开始").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctMint)
            }
            Text("把手机递近对方").font(.title2.bold()).foregroundStyle(Color.ylctText)
            Text("只转写现场麦克风收到的声音，无法读取电话另一端的声音。")
                .font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
            Divider()
            Text(app.speech.transcript.isEmpty ? "开始后，对方说的话会显示在这里。" : app.speech.transcript)
                .font(app.speech.transcript.isEmpty ? .body : .title2.weight(.medium))
                .foregroundStyle(app.speech.transcript.isEmpty ? Color.ylctTextSecondary : Color.ylctText)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading).textSelection(.enabled)
            if let error = app.speech.errorText { Text(error).font(.subheadline).foregroundStyle(Color.ylctDanger) }
        }.ylctCard(padding: 20)
    }
    private var listeningControl: some View {
        PrimaryButton(title: requesting ? "正在检查权限…" : app.speech.isRecording ? "停止转写" : "开始面对面转写", systemImage: app.speech.isRecording ? "stop.fill" : "mic.fill") {
            if app.speech.isRecording { app.speech.stop(); return }
            listeningTask?.cancel()
            listeningTask = Task {
                requesting = true
                defer { requesting = false }
                app.injection.stopSpeaking()
                if !app.speech.authorized { await app.speech.requestAuthorization() }
                guard !Task.isCancelled, listeningMode else { return }
                app.speech.start()
            }
        }.disabled(requesting || app.injection.callActive).padding(16).background(.regularMaterial)
    }
    private var callStatus: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("电话里也能替你说", systemImage: "phone.badge.waveform")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
                Spacer()
                Button(app.injection.injectionEnabled ? "关闭" : "开启") { Task { await app.toggleInjection() } }
                    .font(.subheadline.weight(.semibold)).frame(minWidth: 44, minHeight: 44)
            }
            Text(app.injection.statusText).font(.caption).foregroundStyle(Color.ylctTextSecondary)
            if app.injection.callActive { Text("通话期间请用「帮我说」；现场转写暂不可用。").font(.caption).foregroundStyle(Color.ylctTextSecondary) }
        }.ylctCard(radius: 20, padding: 16)
    }
}
