import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var forecastExpanded = false
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                header
                hero
                serviceSection
                communication
                weatherDetails
                callStatus
            }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 20)
        }.refreshable { await app.loadWeather() }
    }
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(app.greeting).font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                Text("译路畅通").font(.system(.title, design: .rounded, weight: .bold)).foregroundStyle(Color.ylctText)
            }
            Spacer(minLength: 12)
            Button { app.tab = .records } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.ylctMint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今日完成").font(.caption).foregroundStyle(Color.ylctTextSecondary)
                        Text("\(app.todayCount) 单").font(.headline).foregroundStyle(Color.ylctText)
                    }
                }.padding(.horizontal, 13).padding(.vertical, 9)
                    .background(Color.ylctSurface, in: RoundedRectangle(cornerRadius: 18))
            }.buttonStyle(PressStyle()).accessibilityLabel("今日完成 \(app.todayCount) 单，查看记录")
        }
    }
    private var hero: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 6) {
                Image(systemName: app.weather.isLoaded ? app.weather.symbol : "location")
                Text(app.weather.isLoaded ? "\(app.weather.city) · \(app.weather.text)" : "一路相伴，安心出发").lineLimit(2)
                Spacer()
                if app.weather.isLoaded { Text("\(app.weather.temp)°").font(.system(.title2, design: .rounded, weight: .semibold)) }
            }.font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.94))
            VStack(alignment: .leading, spacing: 6) {
                Text("让沟通，一路畅通。").font(.system(.title2, design: .rounded, weight: .bold)).foregroundStyle(.white)
                Text("打字替你说 · 面对面转文字").font(.subheadline).foregroundStyle(.white.opacity(0.9))
            }
            HStack {
                Label("为每一次顺利送达", systemImage: "heart.fill")
                Spacer()
                if app.wallpaperIsRemote { Text("图源 Bing") }
            }.font(.caption2).foregroundStyle(.white.opacity(0.78))
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background {
                Color.ylctHeroBottom
                    .overlay { HeroWallpaper(image: app.wallpaperImage, token: app.wallpaperToken) }
                    .overlay { LinearGradient(colors: [.black.opacity(0.16), Color.ylctNavy.opacity(0.78)], startPoint: .top, endPoint: .bottom) }
            }.clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
    private var serviceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("这一单，需要什么？").font(.headline).foregroundStyle(Color.ylctText)
                Spacer()
                Text("选好就出发").font(.caption).foregroundStyle(Color.ylctTextSecondary)
            }
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            layout { serviceCard(.deliver); serviceCard(.pickup) }
        }
    }
    private func serviceCard(_ mode: ServiceMode) -> some View {
        Button { if mode == .deliver { app.openAddress() } else { app.openPickup() } } label: {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    Image(systemName: mode.icon).font(.title2.weight(.semibold))
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.subheadline.weight(.semibold)).opacity(0.8)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(mode == .deliver ? "我要送餐" : "我要取餐").font(.title3.bold())
                    Text(mode == .deliver ? "填地址 · 与顾客沟通" : "填取餐码 · 与商家沟通")
                        .font(.caption).opacity(0.9).fixedSize(horizontal: false, vertical: true)
                }
            }.foregroundStyle(.white).padding(17).frame(maxWidth: .infinity, alignment: .leading)
                .background(mode == .deliver ? Color.ylctAction : Color.ylctTealAction, in: RoundedRectangle(cornerRadius: 23))
        }.buttonStyle(PressStyle()).accessibilityIdentifier(mode == .deliver ? "home.delivery" : "home.pickup")
    }
    private var communication: some View {
        VStack(spacing: 0) {
            actionRow(title: "面对面聊天", subtitle: "对方说话转文字 · 我打字播报", icon: "bubble.left.and.bubble.right.fill", color: .ylctBlue) { app.conversation.isFaceToFace = true; app.openDialogue() }.accessibilityIdentifier("home.chat")
            Divider().padding(.leading, 60)
            actionRow(title: "快捷播报", subtitle: "常用语一键说 · 也可在电话里播报", icon: "speaker.wave.2.fill", color: .ylctBlue) { app.conversation.isFaceToFace = false; app.openDialogue() }
            Divider().padding(.leading, 60)
            actionRow(title: "出示大字牌", subtitle: "我是听障骑手，请用文字沟通", icon: "textformat.size", color: .ylctMint) { app.openSign() }
        }.ylctCard(padding: 4)
    }
    private func actionRow(title: String, subtitle: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).font(.title3).foregroundStyle(color).frame(width: 42, height: 44)
                    .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(Color.ylctText)
                    Text(subtitle).font(.caption).foregroundStyle(Color.ylctTextSecondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 2)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.ylctTextSecondary)
            }.padding(12).contentShape(Rectangle())
        }.buttonStyle(PressStyle())
    }
    private var weatherDetails: some View {
        DisclosureGroup(isExpanded: $forecastExpanded) {
            if app.weather.isLoaded {
                VStack(alignment: .leading, spacing: 14) {
                    Text(app.weather.tip).font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                    ForEach(app.weather.days) { day in
                        HStack {
                            Text(day.name).frame(minWidth: 40, alignment: .leading)
                            Text(day.weather).foregroundStyle(Color.ylctTextSecondary)
                            Spacer()
                            Text(day.range).monospacedDigit()
                        }.font(.subheadline).foregroundStyle(Color.ylctText)
                    }
                    Text("湿度 \(app.weather.humidity)% · \(app.weather.wind)").font(.caption).foregroundStyle(Color.ylctTextSecondary)
                    if let updated = app.weather.updatedAt {
                        Text("更新于 \(updated.formatted(date: .omitted, time: .shortened)) · \(app.location.coordinate == nil ? "网络估算城市" : "定位城市")")
                            .font(.caption).foregroundStyle(Color.ylctTextSecondary)
                    }
                }.padding(.top, 12)
            } else {
                Text("暂时没有实时天气，下拉可重试。沟通和本机记录仍可使用。")
                    .font(.subheadline).foregroundStyle(Color.ylctTextSecondary).padding(.top, 12)
            }
        } label: {
            Label(app.weather.isLoaded ? "出行天气 · 三天预报" : "出行天气 · 暂未获取", systemImage: "cloud.sun")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ylctText)
        }.tint(.ylctBlue).ylctCard(radius: 20, padding: 16)
    }
    private var callStatus: some View {
        Button { app.tab = .account } label: {
            HStack(spacing: 8) {
                StatusDot(active: app.injection.injectionEnabled)
                Text(app.injection.injectionEnabled ? "通话播报已开启" : "需要在电话里播报？")
                Spacer()
                Text("设置").foregroundStyle(Color.ylctBlue)
                Image(systemName: "chevron.right")
            }.font(.caption).foregroundStyle(Color.ylctTextSecondary).frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
