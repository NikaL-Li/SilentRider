import SwiftUI

/// All previews are local, silent examples. They never write orders, phrases or voice preferences.
struct OnboardingView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var isReplay = false
    let onFinish: () -> Void
    @State private var page = 0
    @State private var replied = false
    @State private var routeExample = false
    @State private var showPermissions = false
    @State private var visitedSettings = false

    private let names = ["面对面沟通", "带上订单出发", "通话实时字幕", "准备开始"]

    var body: some View {
        VStack(spacing: 0) {
            header
            TabView(selection: $page) {
                guidePage(0, title: "看见声音，\n也说出你的回应", subtitle: "对方说话转成文字；你打字，手机帮你读出来。") {
                    conversationPreview
                    featureNote("不方便说话，也能继续聊", detail: "可以请对方直接打字，或把想说的话放大给对方看。", icon: "text.bubble")
                }.tag(0)
                guidePage(1, title: "填好的信息，\n每一步都用得上", subtitle: "地址、号码、取餐码，跟着这一单走。") {
                    deliveryPreview
                    HStack(spacing: 9) {
                        Image(systemName: "phone.fill")
                        Text("先电话确认")
                        Image(systemName: "arrow.right").font(.caption)
                        Text("见面再聊")
                    }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctMint)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Color.ylctMint.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                }.tag(1)
                guidePage(2, title: "在电话里，看见对方的话", subtitle: "来电或去电时，用 iPhone 的字幕浮窗阅读对方的话。") {
                    LiveCaptionWalkthrough(visible: page == 2)
                    Text("给对方播报文字需另开「通话中添加音频」。实时字幕是否可用取决于机型、语言和地区。")
                        .font(.footnote).foregroundStyle(Color.ylctTextSecondary)
                }.tag(2)
                guidePage(3, title: "准备好了，\n就按你的节奏出发", subtitle: "无需先登录，也不用一次开放所有权限。") {
                    readyPreview
                    VStack(alignment: .leading, spacing: 14) {
                        permissionSummary("麦克风与语音识别", detail: "开始面对面转写时需要", icon: "waveform", enabled: app.speech.authorized)
                        Divider()
                        permissionSummary("通话播报", detail: "需要系统授权与支持的通话", icon: "phone.badge.waveform", enabled: app.injection.injectionEnabled)
                        Divider()
                        Label("定位只用于天气，可稍后再开", systemImage: "location")
                            .font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                    }.ylctCard(padding: 18)
                    Button { showPermissions = true } label: {
                        HStack { Image(systemName: "slider.horizontal.3"); Text("按需设置权限"); Spacer(); Image(systemName: "chevron.right") }
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue)
                            .frame(minHeight: 48).padding(.horizontal, 16)
                            .background(Color.ylctBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(PressStyle()).accessibilityIdentifier("onboarding.permissions")
                    Text("首页可直接送餐或取餐；上滑可找到电话辅助、大字牌和跑单记录。")
                        .font(.footnote).foregroundStyle(Color.ylctTextSecondary)
                }.tag(3)
            }.tabViewStyle(.page(indexDisplayMode: .never))
        }
        .background(YLCTBackground())
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .interactiveDismissDisabled()
        .sheet(isPresented: $showPermissions) { PermissionsView().environmentObject(app) }
        .onAppear { app.speech.refreshStatus() }
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: "bubble.left.and.bubble.right.fill").font(.title3).foregroundStyle(Color.ylctBlue)
            Text("译路畅通").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
            Spacer()
            Button(isReplay ? "关闭" : "先逛逛", action: onFinish)
                .font(.subheadline.weight(.medium)).foregroundStyle(Color.ylctTextSecondary)
                .frame(minWidth: 64, minHeight: 44).accessibilityIdentifier("onboarding.skip")
        }.padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 6)
    }

    private func guidePage<Content: View>(_ index: Int, title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("0\(index + 1)  /  \(names[index])")
                        .font(.caption.weight(.bold)).tracking(1).foregroundStyle(Color.ylctBlue)
                    Text(title).font(.system(size: 30, weight: .bold, design: .rounded))
                        .lineSpacing(4).foregroundStyle(Color.ylctText).fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader).accessibilityIdentifier("onboarding.title.\(index)")
                    Text(subtitle).font(.body).foregroundStyle(Color.ylctTextSecondary).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                content()
            }.padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 12)
        }.accessibilityIdentifier("onboarding.page.\(index)")
    }

    private var conversationPreview: some View {
        VStack(alignment: .leading, spacing: 13) {
            previewLabel("面对面", icon: "person.2.wave.2.fill")
            VStack(alignment: .leading, spacing: 8) {
                Label("对方 · 语音转文字", systemImage: "waveform").font(.caption.weight(.medium)).foregroundStyle(Color.ylctTextSecondary)
                Text("餐好了，请到右侧取餐口。")
                    .font(.body.weight(.medium)).foregroundStyle(Color.ylctText).padding(15)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.ylctSurfaceSoft, in: RoundedRectangle(cornerRadius: 18))
            }
            HStack {
                Spacer(minLength: 32)
                VStack(alignment: .trailing, spacing: 8) {
                    Text("我 · 文字回复").font(.caption2.weight(.medium)).foregroundStyle(Color.ylctTextSecondary)
                    Text(replied ? "好的，我马上到，谢谢！" : "在这里，输入想说的话…")
                        .font(.body.weight(.medium)).foregroundStyle(replied ? .white : Color.ylctBlue)
                        .padding(15).background(replied ? Color.ylctAction : Color.ylctBlue.opacity(0.09), in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityIdentifier("onboarding.demoReply")
                }
            }
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { replied.toggle() }
            } label: {
                Label(replied ? "再试一次" : "试试文字回复", systemImage: replied ? "arrow.counterclockwise" : "paperplane.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(PressStyle()).accessibilityIdentifier("onboarding.tryReply")
            Text("无声演示 · 不会录音或播放声音")
                .font(.caption).foregroundStyle(Color.ylctTextSecondary).frame(maxWidth: .infinity)
        }.ylctCard(radius: 28, padding: 18)
    }

    private var deliveryPreview: some View {
        VStack(alignment: .leading, spacing: 14) {
            previewLabel("这一单的信息", icon: "bag.fill")
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "mappin.and.ellipse").font(.title2).foregroundStyle(Color.ylctMint)
                    .frame(width: 46, height: 46).background(Color.ylctMint.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 5) {
                    Text("向阳小区 · 3 号楼").font(.headline).foregroundStyle(Color.ylctText)
                    Text("602 室 · 到门口再联系").font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                }
            }
            HStack(spacing: 12) {
                demoAction("导航", icon: "location.fill", selected: routeExample) { routeExample = true }
                demoAction("联系对方", icon: "phone.fill", selected: !routeExample) { routeExample = false }
            }
            Text(routeExample ? "先核对目的地，再选择地图导航。" : "完整号码可快捷拨号，拨出前先确认。")
                .font(.subheadline).foregroundStyle(Color.ylctTextSecondary).frame(minHeight: 26, alignment: .topLeading)
                .accessibilityIdentifier("onboarding.deliveryHint")
            Divider()
            HStack(spacing: 9) {
                Image(systemName: "text.bubble.fill").foregroundStyle(Color.ylctBlue)
                Text("带上订单信息，进入沟通").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
                Spacer(minLength: 0)
                Image(systemName: "arrow.right").foregroundStyle(Color.ylctTextSecondary)
            }.padding(.vertical, 5)
            Text("示例操作 · 不会导航或拨打电话").font(.caption).foregroundStyle(Color.ylctTextSecondary)
        }.ylctCard(radius: 28, padding: 18)
    }

    private var readyPreview: some View {
        HStack(spacing: 17) {
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(Color.ylctMint.opacity(0.10)).frame(width: 72, height: 78)
                Image(systemName: "checkmark.bubble.fill").font(.system(size: 35)).foregroundStyle(Color.ylctMint)
            }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("先体验，再慢慢熟悉").font(.headline).foregroundStyle(Color.ylctText)
                Text("用到某项能力时，再由你决定是否开启。")
                    .font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
            }
        }.padding(.vertical, 5)
    }

    private func previewLabel(_ title: String, icon: String) -> some View {
        HStack {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
            Spacer()
            Text("示例").font(.caption2.weight(.medium)).foregroundStyle(Color.ylctTextSecondary)
                .padding(.horizontal, 9).padding(.vertical, 5).background(Color.ylctSurfaceSoft, in: Capsule())
        }
    }

    private func demoAction(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(selected ? Color.ylctBlue : Color.ylctTextSecondary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(selected ? Color.ylctBlue.opacity(0.10) : Color.ylctSurfaceSoft, in: RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(PressStyle()).accessibilityIdentifier(title == "导航" ? "onboarding.demoNavigate" : "onboarding.demoCall")
            .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func featureNote(_ title: String, detail: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(Color.ylctMint).padding(.top, 2)
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
                Text(detail).font(.subheadline).foregroundStyle(Color.ylctTextSecondary).lineSpacing(3)
            }
        }.padding(.horizontal, 2)
    }

    private func permissionSummary(_ title: String, detail: String, icon: String, enabled: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(Color.ylctBlue).frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
                Text(detail).font(.caption).foregroundStyle(Color.ylctTextSecondary)
            }
            Spacer(minLength: 2)
            Text(enabled ? "已准备" : "按需开启").font(.caption.weight(.medium)).foregroundStyle(enabled ? Color.ylctMint : Color.ylctTextSecondary)
        }
    }

    private var footer: some View {
        VStack(spacing: 9) {
            HStack(spacing: 4) {
                ForEach(0..<4) { index in
                    Button { changePage(index) } label: {
                        Capsule().fill(page == index ? Color.ylctAction : Color.ylctStroke)
                            .frame(width: page == index ? 26 : 8, height: 6).frame(width: 44, height: 36)
                    }.accessibilityLabel("第 \(index + 1) 页，\(names[index])")
                        .accessibilityIdentifier("onboarding.step.\(index)")
                        .accessibilityAddTraits(page == index ? [.isSelected] : [])
                }
            }
            if page == 2 {
                CaptionSettingsAction(visited: $visitedSettings)
                Button(visitedSettings ? "继续引导" : "下次再说") { changePage(3) }
                    .frame(minHeight: 44).accessibilityIdentifier("onboarding.next")
            } else {
            HStack(spacing: 12) {
                if page > 0 {
                    Button { changePage(page - 1) } label: {
                        Image(systemName: "arrow.left").font(.headline).foregroundStyle(Color.ylctText)
                            .frame(width: 52, height: 52).background(Color.ylctSurfaceSoft, in: RoundedRectangle(cornerRadius: 17))
                    }.buttonStyle(PressStyle()).accessibilityLabel("上一步").accessibilityIdentifier("onboarding.back")
                }
                PrimaryButton(title: page == 3 ? (isReplay ? "完成" : "开始使用") : "继续", systemImage: page == 3 ? "checkmark" : "arrow.right") {
                    if page == 3 { onFinish() } else { changePage(page + 1) }
                }.accessibilityIdentifier("onboarding.next")
            }
            }
            Text("随时在「我的 → 使用指南」重新查看")
                .font(.caption2).foregroundStyle(Color.ylctTextSecondary).padding(.top, 3)
        }.padding(.horizontal, 24).padding(.bottom, 12)
            .ylctDock()
    }

    private func changePage(_ index: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) { page = index }
    }

}
