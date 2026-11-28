import SwiftUI

struct AccountView: View {
    @EnvironmentObject private var app: AppState
    @State private var showPermissions = false
    @State private var showCustomPhrases = false
    @State private var showOnboarding = false
    @State private var confirmLogout = false
    @AppStorage("ylct.appearance") private var appearance = "system"
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                Text("我的").font(.system(.largeTitle, design: .rounded, weight: .bold)).foregroundStyle(Color.ylctText)
                profile
                onboardingCard
                Button { app.conversation.stopAll(); showCustomPhrases = true } label: {
                    HStack {
                        Label("我的常用语", systemImage: "waveform.badge.plus").font(.headline)
                        Spacer()
                        Text("\(app.customPhrases.phrases.count) 条").font(.subheadline)
                        Image(systemName: "chevron.right")
                    }.foregroundStyle(Color.ylctBlue).frame(minHeight: 48).ylctCard(padding: 18)
                }.buttonStyle(PressStyle()).accessibilityIdentifier("phrases.manage")
                appearanceCard
                callCard
                permissionsCard
                about
                if app.isLoggedIn {
                    Button("退出登录") { confirmLogout = true }.font(.subheadline).foregroundStyle(Color.ylctDanger)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
            }.padding(20)
        }.sheet(isPresented: $showCustomPhrases) { CustomPhrasesView().environmentObject(app) }
            .sheet(isPresented: $showPermissions) { PermissionsView().environmentObject(app) }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView(isReplay: true) { showOnboarding = false }.environmentObject(app)
            }
            .sheet(isPresented: $app.showLogin) { LoginSheet().environmentObject(app) }
            .confirmationDialog("退出当前账号？", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("退出登录", role: .destructive) { Task { await app.logout() } }
            } message: { Text("这台手机上的送餐记录会保留。") }
    }
    private var onboardingCard: some View {
        Button { showOnboarding = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "book.closed.fill")
                    .font(.title2).foregroundStyle(Color.ylctBlue).frame(width: 46, height: 46)
                    .background(Color.ylctBlue.opacity(0.09), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 5) {
                    Text("使用指南").font(.headline).foregroundStyle(Color.ylctText)
                    Text("从面对面到电话，随时再看一遍")
                        .font(.caption).foregroundStyle(Color.ylctTextSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue)
            }.frame(minHeight: 54).ylctCard(padding: 18)
        }.buttonStyle(PressStyle()).accessibilityIdentifier("account.onboarding")
    }
    private var profile: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: "person.crop.circle.fill").font(.system(size: 52, weight: .light)).foregroundStyle(Color.ylctBlue)
                VStack(alignment: .leading, spacing: 5) {
                    Text(app.isLoggedIn ? app.userName : "安心使用，无需先登录").font(.headline).foregroundStyle(Color.ylctText)
                    Text(app.isLoggedIn ? "已登录 · 送餐记录仍保存在本机" : "常用语、大字牌和本机记录随时可用")
                        .font(.caption).foregroundStyle(Color.ylctTextSecondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            if !app.isLoggedIn {
                Button { app.openLogin() } label: {
                    HStack { Text("登录已有账号"); Spacer(); Image(systemName: "arrow.right") }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue).frame(minHeight: 44)
                }.buttonStyle(.plain)
            }
        }.ylctCard(padding: 18)
    }
    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("外观", systemImage: "circle.lefthalf.filled").font(.headline).foregroundStyle(Color.ylctText)
            Picker("外观", selection: $appearance) {
                Text("跟随系统").tag("system")
                Text("浅色").tag("light")
                Text("深色").tag("dark")
            }.pickerStyle(.segmented)
            Text("明亮环境用浅色，夜间用深色；选择会自动保存。")
                .font(.caption).foregroundStyle(Color.ylctTextSecondary)
        }.ylctCard(padding: 18)
    }
    private var callCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("电话里替你说", systemImage: "phone.badge.waveform").font(.headline)
                Spacer()
                Text(app.injection.injectionEnabled ? "已开启" : "未开启").font(.caption.weight(.semibold))
                    .foregroundStyle(app.injection.injectionEnabled ? Color.ylctMint : Color.ylctTextSecondary)
            }.foregroundStyle(Color.ylctText)
            Text(app.injection.statusText).font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
            Toggle("启动时自动开启", isOn: Binding(get: { app.injection.autoInjection }, set: { app.injection.setAutoInjection($0) }))
                .font(.subheadline).foregroundStyle(Color.ylctText).tint(.ylctTealAction)
            Text("需要先授权并打开系统「通话中添加音频」。只能播报文字，不能读取对方通话。")
                .font(.caption).foregroundStyle(Color.ylctTextSecondary)
            HStack(spacing: 12) {
                Button(app.injection.injectionEnabled ? "关闭播报注入" : "开启播报注入") { Task { await app.toggleInjection() } }
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue).frame(maxWidth: .infinity, minHeight: 46)
                    .background(Color.ylctBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                Button("系统设置") { app.injection.openAccessibilitySettings() }
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText).frame(maxWidth: .infinity, minHeight: 46)
                    .background(Color.ylctSurfaceSoft, in: RoundedRectangle(cornerRadius: 14))
            }.buttonStyle(PressStyle())
        }.ylctCard(padding: 18)
    }
    private var permissionsCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("权限管理", systemImage: "hand.raised").font(.headline).foregroundStyle(Color.ylctText)
                Spacer()
                Button("管理") { showPermissions = true }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctBlue).frame(minWidth: 44, minHeight: 44)
            }
            PermissionLine(icon: "mic.fill", title: "麦克风", value: app.speech.microphoneAuthorized ? "已授权" : "未授权")
            PermissionLine(icon: "waveform", title: "语音识别", value: app.speech.speechAuthorized ? "已授权" : "未授权")
            PermissionLine(icon: "photo", title: "订单截图", value: "仅选择的照片")
            PermissionLine(icon: "location", title: "定位天气", value: app.location.status)
        }.ylctCard(padding: 18)
    }
    private var about: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("让每一次沟通更容易").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
            Text("常用语和面对面文字回复使用本机声音；快捷播报的自然声音、截图识别和天气需要联网。转写优先使用本机识别，不支持时由系统语音服务处理。对话仅暂存，结束后请清空；送餐记录保存在本机，暂未接入账号同步。")
                .font(.caption).foregroundStyle(Color.ylctTextSecondary).fixedSize(horizontal: false, vertical: true)
        }.ylctCard(padding: 18)
    }
}
struct PermissionLine: View {
    let icon: String
    let title: String
    let value: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.subheadline).foregroundStyle(Color.ylctBlue).frame(width: 25)
            Text(title).font(.subheadline).foregroundStyle(Color.ylctText)
            Spacer()
            Text(value).font(.caption).foregroundStyle(Color.ylctTextSecondary)
        }.frame(minHeight: 30)
    }
}
