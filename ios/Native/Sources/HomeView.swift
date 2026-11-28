import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppState
    @State private var forecastExpanded = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var position = ScrollPosition(edge: .top)
    @State private var offset: CGFloat = 0
    @State private var isMoving = false

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let top = proxy.safeAreaInsets.top
                let bottom = proxy.safeAreaInsets.bottom
                let height = proxy.size.height + top + bottom
                let width = proxy.size.width
                let cardHeight: CGFloat = typeSize.isAccessibilitySize ? 310 : 211
                let topGap = top + 10
                let quickHeight: CGFloat = typeSize.isAccessibilitySize ? 70 : 48
                let travel = max(1, height - topGap - cardHeight - quickHeight - 12)
                let distance = min(travel, max(0, offset))
                let fraction = distance / travel
                let p = reduced ? (fraction < 0.5 ? 0.0 : 1.0) : fraction
                let cue = 48 + bottom
                let overlap = quickHeight + cue
                let inset = max(18, (width - 590) / 2)
                let photoHeight = height - distance - (topGap + quickHeight + 12) * p
                ZStack(alignment: .bottom) {
                    ScrollView {
                        VStack(spacing: 0) {
                            // The hero keeps its identity and bottom anchor. Scrolling
                            // shrinks the photograph while keeping its top in view.
                            VStack(spacing: 0) {
                                scenery(height: max(cardHeight, photoHeight), corner: 24 * p,
                                        top: (top + 4) * (1 - p) + 8 * p, bottom: 16 + overlap * (1 - p))
                                    .padding(.horizontal, inset * p)
                                Color.clear.frame(height: (quickHeight + 12) * p).accessibilityHidden(true)
                            }.overlay(alignment: .bottom) {
                                VStack(spacing: 0) {
                                    HStack(spacing: 10) {
                                        quickAction("我要送餐", icon: "bicycle", immersive: p < 0.5) { app.openAddress() }
                                            .accessibilityIdentifier("home.delivery")
                                        quickAction("我要取餐", icon: "bag.fill", immersive: p < 0.5) { app.openPickup() }
                                            .accessibilityIdentifier("home.pickup")
                                    }.ylctGroup().frame(height: quickHeight).padding(.horizontal, inset)

                                    Button { move(to: travel) } label: {
                                        Label("上滑查看更多功能", systemImage: "chevron.up").font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                                    }.buttonStyle(.plain).accessibilityLabel("更多功能").accessibilityIdentifier("home.more")
                                        .frame(height: cue * (1 - p), alignment: .top).clipped().opacity(1 - p)
                                        .allowsHitTesting(fraction < 0.25).accessibilityHidden(fraction >= 0.25)
                                }
                            }.frame(height: height, alignment: .bottom)
                            tools {
                                move(to: 0)
                            }.padding(.horizontal, inset).padding(.top, 18)
                                .frame(minHeight: travel, alignment: .top)
                                .allowsHitTesting(!isMoving && fraction > 0.93)
                                .accessibilityHidden(fraction < 0.93)
                        }
                    }
                    .refreshable { await app.loadWeather() }
                    .scrollIndicators(.hidden)
                    .onScrollPhaseChange { _, phase in
                        isMoving = phase == .interacting || phase == .decelerating || phase == .animating
                    }
                    .scrollPosition($position)
                    .scrollTargetBehavior(HomeSnap(distance: travel))
                    .onScrollGeometryChange(for: CGFloat.self) { g in
                        min(travel, max(0, (g.contentOffset.y + g.contentInsets.top).rounded()))
                    } action: { _, new in offset = new }
                    if fraction > 0.93 && app.tab == .home {
                        GlassTabBar(selection: $app.tab)
                            .padding(.horizontal, inset).padding(.bottom, bottom + 6)
                            .transition(.opacity)
                    }
                }.accessibilityHidden(app.tab != .home)
                    .ignoresSafeArea(.container, edges: .vertical)
            }.background(YLCTBackground()).navigationTitle("译路畅通").toolbar(.hidden, for: .navigationBar)
        }.tint(.ylctBlue)
    }

    private func move(to y: CGFloat) {
        withAnimation(reduced ? nil : .easeInOut(duration: 0.42)) { position.scrollTo(y: y) }
    }

    private func quickAction(_ title: String, icon: String, immersive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
                .foregroundStyle(immersive ? Color.white : Color.ylctText)
                .frame(maxWidth: .infinity, minHeight: 48)
                .ylctLens(15, tint: immersive ? .ylctInk.opacity(0.68) : nil,
                          solid: immersive ? .ylctInk : .ylctSurface, touch: true)
        }.buttonStyle(PressStyle())
    }

    private func tools(restore: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("更多功能")
                Spacer()
                Button(action: restore) { Label("全屏风景", systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(.caption.weight(.semibold)).frame(minHeight: 44) }
                    .accessibilityIdentifier("home.restore")
            }
            VStack(spacing: 0) {
                actionRow(title: "电话辅助", subtitle: "常用语一键说，也能输入临时回复", icon: "phone.fill", color: .ylctBlue) { app.openDialogue(entry: .quickSpeech) }
                Divider().padding(.leading, 64)
                actionRow(title: "出示大字牌", subtitle: "让顾客或商家看到你的沟通方式", icon: "person.text.rectangle", color: .ylctMint) { app.openSign() }
            }.ylctCard(radius: 20, padding: 4)
            sectionTitle("跑单手记").padding(.top, 6)
            Button { app.tab = .records } label: {
                HStack { Label("今日完成", systemImage: "checkmark.circle"); Spacer(); Text("\(app.todayCount) 单"); Image(systemName: "chevron.right") }
                    .font(.headline).foregroundStyle(Color.ylctText).padding(.horizontal, 16).frame(minHeight: 54).ylctLens(16, touch: true)
            }.buttonStyle(PressStyle())
            weatherDetails
            callStatus
        }.padding(.bottom, 100)
    }
    private func scenery(height: CGFloat, corner: CGFloat, top: CGFloat, bottom: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("译路畅通", systemImage: "bicycle").font(.subheadline.bold())
                    Text(app.wallpaperIsRemote ? "图源 Bing" : "青岛 · 王富贵").font(.caption2)
                }
                Spacer()
                Label(app.weather.isLoaded ? "\(app.weather.city) · \(app.weather.temp)°" : "骑手工作台",
                      systemImage: app.weather.isLoaded ? app.weather.symbol : "location")
                    .font(.caption.weight(.semibold))
            }.shadow(color: .black.opacity(0.8), radius: 3, y: 1)
            Spacer(minLength: 8)
            Text("面对面沟通").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text("对方说话转成文字，你打字，手机帮你说。").font(.subheadline.weight(.medium)).padding(.top, 4)
            Button { app.openDialogue(entry: .faceToFace) } label: {
                HStack { Text("开始沟通"); Spacer(); Image(systemName: "arrow.right") }
                    .font(.headline).foregroundStyle(Color.ylctInk).padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 50).ylctLens(14, tint: .white.opacity(0.94), solid: .white, touch: true)
            }.buttonStyle(PressStyle()).accessibilityIdentifier("home.chat").padding(.top, 14)
        }.foregroundStyle(.white).padding(.horizontal, 18).padding(.top, top).padding(.bottom, bottom).frame(height: height)
        .background {
            GeometryReader { proxy in
                let pull = corner == 0 ? max(0, proxy.frame(in: .global).minY) : 0
                ZStack {
                    Color.ylctHeroBottom
                    HeroWallpaper(image: app.wallpaperImage, token: app.wallpaperToken)
                    LinearGradient(stops: [.init(color: .black.opacity(0.48), location: 0),
                                           .init(color: .clear, location: 0.35),
                                           .init(color: .black.opacity(0.77), location: 0.85)], startPoint: .top, endPoint: .bottom)
                }.frame(width: proxy.size.width, height: proxy.size.height + pull)
                    .clipShape(RoundedRectangle(cornerRadius: corner)).offset(y: -pull)
            }.allowsHitTesting(false).accessibilityHidden(true)
        }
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
    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.title3.bold()).foregroundStyle(Color.ylctText).accessibilityAddTraits(.isHeader)
    }
}

// Preserve normal scrolling below the compact card, but never leave the
// photograph halfway folded when a deliberate swipe ends.
private struct HomeSnap: ScrollTargetBehavior {
    let distance: CGFloat
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let from = context.originalTarget.rect.minY
        let to = target.rect.minY
        guard from < distance + 2 || to < distance else { return }
        if from < 2 && to > 32 { target.rect.origin.y = distance }
        else if from >= distance - 3 && to < distance - 32 { target.rect.origin.y = 0 }
        else if to < distance { target.rect.origin.y = to < distance / 2 ? 0 : distance }
    }
}
