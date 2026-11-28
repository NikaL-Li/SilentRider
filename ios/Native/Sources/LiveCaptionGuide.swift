import SwiftUI

private struct CaptionSlide {
    let title, instruction, source: String
    // Coordinates are in the 402 × 874 point portrait, never in the presentation view.
    let row: CGRect
    let target: CGRect
    static let all = [
        Self(title: "进入无障碍设置", instruction: "点「无障碍」。部分系统称为「辅助功能」。", source: "模拟器截图", row: CGRect(x: 16, y: 345.7, width: 370, height: 52.3), target: CGRect(x: 16, y: 345.7, width: 370, height: 52.3)),
        Self(title: "找到「实时字幕」", instruction: "向下找到「听觉」，点「实时字幕」。它与「字幕与隐藏式字幕」是两项设置。", source: "截图合成示意", row: CGRect(x: 16, y: 530, width: 370, height: 53), target: CGRect(x: 16, y: 530, width: 370, height: 53)),
        Self(title: "打开实时字幕开关", instruction: "打开右侧开关；如果已经打开，直接看下一步。", source: "设置页示意", row: CGRect(x: 16, y: 206, width: 370, height: 58), target: CGRect(x: 306, y: 213, width: 69, height: 44)),
        Self(title: "选择「iPhone 音频」", instruction: "通话时展开字幕浮窗，选「iPhone 音频」。选「麦克风」识别的是身边的声音。", source: "通话浮窗示意", row: CGRect(x: 30, y: 548, width: 342, height: 74), target: CGRect(x: 174, y: 556, width: 192, height: 57))
    ]
}

private struct CaptionCamera: View {
    let bitmap: UIImage
    let row: CGRect
    let target: CGRect
    let seconds: Double

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let fit = min((w - 10) / 402, (h - 10) / 874)
            let close = max(fit, min(w / (row.width + 24), h / (row.height + 64)))
            func clamp(_ value: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
                min(max(value, lo), hi)
            }
            func endOrigin(_ viewport: CGFloat, _ photo: CGFloat, _ center: CGFloat) -> CGFloat {
                let extent = photo * close
                return extent <= viewport ? (viewport - extent) / 2 : clamp(viewport / 2 - center * close, viewport - extent, 0)
            }
            func ease(_ raw: Double) -> CGFloat {
                let t = min(1, max(0, raw)); return t*t*t*(t*(t*6-15)+10)
            }
            // One continuous transform for the image and its target. The ring waits for the camera.
            let mix = ease((seconds - 1.15) / 1.40)
            let scale = fit + (close - fit) * mix
            let ox = (w - 402 * fit) / 2, oy = (h - 874 * fit) / 2
            let x = ox + (endOrigin(w, 402, row.midX) - ox) * mix
            let y = oy + (endOrigin(h, 874, row.midY) - oy) * mix
            ctx.draw(Image(uiImage: bitmap).renderingMode(.original), in: CGRect(x: x, y: y, width: 402 * scale, height: 874 * scale))
            let opacity = ease((seconds - 2.55) / 0.35)
            guard opacity > 0 else { return }
            let rect = CGRect(x: x + target.minX*scale, y: y + target.minY*scale, width: target.width*scale, height: target.height*scale)
            // Frame the whole setting; soften its neighbours without hiding which page this is.
            let rowRect = CGRect(x: x + row.minX*scale, y: y + row.minY*scale,
                                 width: row.width*scale, height: row.height*scale)
            let focusBand = rowRect.insetBy(dx: -4, dy: -5)
            var shade = Path(CGRect(origin: .zero, size: size))
            shade.addRoundedRect(in: focusBand, cornerSize: CGSize(width: 10, height: 10))
            ctx.fill(shade, with: .color(.black.opacity(0.37 * opacity)), style: FillStyle(eoFill: true))
            let outline = Path(roundedRect: rect, cornerRadius: 9)
            ctx.opacity = opacity
            ctx.stroke(outline, with: .color(.black.opacity(0.85)), lineWidth: 6)
            let mint = Color(red: 0.50, green: 0.94, blue: 0.85)
            ctx.stroke(outline, with: .color(mint), lineWidth: 3)
            let badge = CGRect(x: rect.minX + 4, y: rect.minY - 20, width: 54, height: 22)
            ctx.fill(Path(roundedRect: badge, cornerRadius: 8), with: .color(mint))
            ctx.draw(Text("点这里").font(.caption2.bold()).foregroundStyle(.black), at: CGPoint(x: badge.midX, y: badge.midY))
        }
        .background(Color(red: 0.08, green: 0.10, blue: 0.13))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}

// The inline and full-screen views read the same playhead and decoded frames.
struct LiveCaptionWalkthrough: View {
    static let completionKey = "ylct.captions.walkthrough.v1.completed"
    var visible = true
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var frames: [UIImage] = []
    @State private var failed = false
    @State private var index = 0
    @State private var previous: Frame?
    @State private var elapsed = 0.0
    @State private var anchor: Date?
    @State private var expanded = false
    @State private var continuous = true
    @State private var paused = false
    @State private var marked = false
    @State private var finished = false

    private struct Frame { let index: Int; let time: Double }
    private let focusEnd = 3.05
    private let pageEnd = 5.25
    private var still: Bool { reduced || voiceOver }
    private var slide: CaptionSlide { CaptionSlide.all[index] }
    private var canRun: Bool {
        visible && phase == .active && !frames.isEmpty && !still && !paused && !finished && (continuous || !marked)
    }
    private func time(at date: Date) -> Double {
        min(pageEnd, elapsed + (anchor.map { max(0, date.timeIntervalSince($0)) } ?? 0))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            player(false).frame(height: 255); description; controls(false)
        }.frame(maxWidth: .infinity, alignment: .leading).ylctCard(padding: 12)
            .accessibilityHidden(expanded)
            .fullScreenCover(isPresented: $expanded) {
                NavigationStack {
                    GeometryReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 12) {
                                player(true).frame(height: max(280, proxy.size.height - 165))
                                description; controls(true)
                            }.padding(.horizontal, 16).padding(.bottom, 8)
                        }
                    }.background(YLCTBackground()).navigationTitle("查看标注图").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { expanded = false }.accessibilityIdentifier("captions.closeImage") } }
                }
            }
            .task {
                guard frames.isEmpty else { return }
                if UserDefaults.standard.bool(forKey: Self.completionKey) {
                    index = CaptionSlide.all.count - 1
                    elapsed = pageEnd; marked = true; finished = true
                }
                let images = await Task.detached(priority: .userInitiated) {
                    (1...4).compactMap { n in
                        Bundle.main.url(forResource: "ys-caption-step-\(n)", withExtension: "png")
                            .flatMap { UIImage(contentsOfFile: $0.path)?.preparingForDisplay() }
                    }
                }.value
                guard !Task.isCancelled else { return }
                if images.count == CaptionSlide.all.count { frames = images } else { failed = true }
            }
            .onChange(of: canRun, initial: true) { _, run in
                if run { if anchor == nil { anchor = .now } } else { freeze() }
            }
            .onChange(of: still, initial: true) { _, enabled in
                if enabled { freeze(); elapsed = focusEnd; marked = true; previous = nil }
            }
            .task(id: anchor) {
                guard let start = anchor else { return }
                do {
                    try await Task.sleep(for: .seconds(max(0, focusEnd - elapsed)))
                    guard anchor == start && canRun else { return }
                    marked = true
                    guard continuous else { freeze(); return }
                    try await Task.sleep(for: .seconds(max(0, pageEnd - time(at: .now))))
                    guard anchor == start && canRun else { return }
                    if index + 1 < frames.count { select(index + 1, autoplay: true) }
                    else {
                        freeze()
                        UserDefaults.standard.set(true, forKey: Self.completionKey)
                        withAnimation(.easeOut(duration: 0.28)) { finished = true }
                    }
                } catch { }
            }
    }

    private func camera(_ i: Int, _ seconds: Double) -> some View {
        let slide = CaptionSlide.all[i]
        return CaptionCamera(bitmap: frames[i], row: slide.row, target: slide.target, seconds: seconds)
    }
    private func player(_ large: Bool) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Group {
                    if !frames.isEmpty {
                        TimelineView(.animation(paused: anchor == nil || marked || expanded != large)) { tick in
                            let t = time(at: tick.date)
                            let x = min(1, max(0, t / 0.48))
                            ZStack {
                                if let previous, x < 1 { camera(previous.index, previous.time) }
                                camera(index, t).opacity(previous == nil ? 1 : x*x*(3-2*x))
                            }
                        }
                    } else if failed {
                        ContentUnavailableView("图片未能载入", systemImage: "photo", description: Text(slide.instruction))
                    } else { ProgressView() }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .ignore).accessibilityLabel(slide.title)
                    .accessibilityValue(marked ? "已标出按钮" : "查看页面")
                    .accessibilityIdentifier("captions.viewport")
                if finished {
                    Color(white: 0.18).opacity(0.70).allowsHitTesting(false)
                    Button { select(0, autoplay: true) } label: {
                        VStack(spacing: 7) {
                            Image(systemName: "arrow.counterclockwise.circle").font(.system(size: 50, weight: .medium))
                            Text("从头播放").font(.subheadline.bold())
                        }.foregroundStyle(.white).padding(6).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("从头播放").accessibilityIdentifier("captions.replay")
                        .transition(.opacity)
                }
            }.clipShape(RoundedRectangle(cornerRadius: 14))
            HStack {
                Text(slide.source).font(.caption).foregroundStyle(Color.ylctTextSecondary)
                Spacer()
                if !finished {
                    Button(action: transport) {
                        Label(still ? (marked ? "看全页" : "查看按钮") : paused ? "继续" : !continuous && marked ? "重播本步" : "暂停",
                              systemImage: still ? "viewfinder" : paused ? "play.fill" : !continuous && marked ? "arrow.counterclockwise" : "pause.fill")
                    }.accessibilityIdentifier("captions.transport")
                }
                if !large {
                    Button { expanded = true } label: { Label("全屏", systemImage: "arrow.up.left.and.arrow.down.right") }
                        .accessibilityIdentifier("captions.enlarge")
                }
            }.font(.subheadline.weight(.semibold)).buttonStyle(.borderless).frame(minHeight: 44)
        }
    }
    private var description: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(index+1)/4  ·  \(slide.title)").font(.headline).accessibilityIdentifier("captions.title")
            Text(slide.instruction).font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    private func controls(_ detail: Bool) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<4) { i in
                Button { select(i, autoplay: false) } label: {
                    Text("\(i+1)").font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(i == index ? .white : Color.ylctText)
                        .frame(width: 30, height: 30).background(i == index ? Color.ylctAction : Color.ylctSurfaceSoft, in: Circle())
                        .frame(minWidth: 42, minHeight: 44)
                }.buttonStyle(.plain).accessibilityLabel("第 \(i+1) 步，\(CaptionSlide.all[i].title)")
                    .accessibilityAddTraits(i == index ? [.isSelected] : [])
                    .accessibilityIdentifier((detail ? "captions.detail.step." : "captions.step.") + String(i))
            }
            Spacer(minLength: 0)
            if !still && !continuous {
                Button("连播") { select(index, autoplay: true) }.font(.footnote).frame(minHeight: 44)
            }
            if !finished {
                Button(index == 3 ? "从头看" : "下一步") {
                    select((index + 1) % 4, autoplay: index == 3 && !still)
                }.font(.subheadline.bold()).frame(minHeight: 44)
                    .accessibilityIdentifier(detail ? "captions.detail.advance" : "captions.advance")
            }
        }
    }
    private func freeze() {
        if anchor != nil { elapsed = time(at: .now); anchor = nil }
    }
    private func transport() {
        if still { marked.toggle(); elapsed = marked ? focusEnd : 0; return }
        if !continuous && marked { select(index, autoplay: false) }
        else { if !paused { freeze() }; paused.toggle() }
    }
    private func select(_ next: Int, autoplay: Bool) {
        previous = still || frames.isEmpty ? nil : Frame(index: index, time: time(at: .now))
        index = next; continuous = autoplay; paused = false; finished = false
        marked = still; elapsed = still ? focusEnd : 0
        anchor = canRun ? .now : nil
    }
}

struct CaptionSettingsAction: View {
    @Environment(\.openURL) private var openURL
    @State private var failed = false
    @Binding var visited: Bool
    var body: some View {
        VStack(spacing: 7) {
            PrimaryButton(title: visited ? "再次打开设置" : "立即设置", systemImage: "arrow.up.forward.app") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { failed = true; return }
                openURL(url) { accepted in
                    failed = !accepted
                    if accepted { visited = true }
                }
            }.accessibilityIdentifier("captions.settings")
            Text(failed ? "未能打开设置。请手动打开 iPhone「设置」，搜索「实时字幕」。" : "打开后先返回「设置」首页，搜索「实时字幕」。")
                .font(.footnote).foregroundStyle(Color.ylctTextSecondary).multilineTextAlignment(.center)
        }
    }
}

struct LiveCaptionGuide: View {
    @State private var visited = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("在电话里看见对方的话").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("iPhone 会把通话声音转成系统浮窗里的文字。字幕不会存入译路畅通的聊天记录。")
                LiveCaptionWalkthrough()
                Text("找不到「实时字幕」？这项功能受机型、语言和地区限制。")
                    .font(.footnote).foregroundStyle(Color.ylctTextSecondary)
                CaptionSettingsAction(visited: $visited)
            }.frame(maxWidth: 560).padding(20).frame(maxWidth: .infinity)
        }.background(YLCTBackground()).navigationTitle("系统实时字幕").navigationBarTitleDisplayMode(.inline)
    }
}
