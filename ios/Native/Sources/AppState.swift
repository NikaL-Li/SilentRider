import Foundation
import SwiftUI
import UIKit
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var tab: YLCTTab = .home
    @Published var mode: ServiceMode = .deliver
    @Published var address = AddressDraft()
    @Published var pickup = PickupDraft()
    @Published var weather = WeatherState()
    @Published var wallpaperImages: [UIImage] = []
    @Published var wallpaperImage: UIImage?
    @Published var wallpaperIndex = 0
    @Published var wallpaperToken = UUID()
    @Published var wallpaperIsRemote = false

    var wallpaperCaption: String {
        wallpaperIsRemote ? "\(weather.city) · 图源 Bing" : "保底图"
    }
    @Published var isLoggedIn = false
    @Published var userName = "游客"
    @Published var todayCount = 0
    @Published var weekCount = 0
    @Published var monthCount = 0
    @Published var yearCount = 0
    @Published var records: [DayRecord] = []
    @Published var toast: String?
    @Published var isRecognizing = false

    @Published var showAddress = false
    @Published var showPickup = false
    @Published var showDialogue = false
    @Published var showSign = false
    @Published var showPermissions = false
    @Published var showLogin = false

    let injection = CallInjectionManager()
    var customPhrases: CustomPhraseLibrary { injection.customPhrases }
    let speech = SpeechRecognizer()
    let location = LocationProvider()
    let conversation: FaceToFaceConversation

    @Published private(set) var completedOrders: [CompletedOrder] = []
    @Published private(set) var recordError: String?
    @Published var activeDeliveryID: UUID?
    @Published var pendingDialogue = false
    @Published private(set) var dialogueEntry: DialogueEntry = .quickSpeech
    @Published var externalActionMessage: String?
    @Published private var quickDrafts: [DialogueScope: String] = [:]
    var quickSpeechDraft: String {
        get { quickDrafts[dialogueEntry.scope] ?? "" }
        set { quickDrafts[dialogueEntry.scope] = newValue }
    }
    private var pendingPhone: CustomerPhone?
    private var generatedAddressQuestion: String?
    private var returnToAddressAfterDialogue = false
    private var subscriptions = Set<AnyCancellable>()
    private let recordsKey = "ylct.native.completedOrders.v1"
    private var weatherLoading = false
    private var weatherNeedsRefresh = false
    private var hasBootstrapped = false
    private var changingInjection = false

    var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: return "早上好，慢慢来，一路平安"
        case 11..<14: return "中午好，记得按时吃饭"
        case 14..<18: return "下午好，跑单也别忘休息"
        default: return "晚上好，今天也辛苦了"
        }
    }
    var currentDeliveryCompleted: Bool {
        guard let activeDeliveryID else { return false }
        return completedOrders.contains { $0.id == activeDeliveryID }
    }

    private var wallpaperTask: Task<Void, Never>?
    private var wallpaperFetching = false

    init() {
        conversation = FaceToFaceConversation(speech: speech, playback: injection)
        if let data = UserDefaults.standard.data(forKey: recordsKey) {
            do { completedOrders = try JSONDecoder().decode([CompletedOrder].self, from: data) }
            catch { recordError = "本机记录暂时无法读取，原数据已保留。" }
        }
        refreshRecordSummary()
        customPhrases.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &subscriptions)
        conversation.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &subscriptions)
        // Forward nested ObservableObjects so transcripts, voices and permission status update live.
        injection.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &subscriptions)
        speech.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &subscriptions)
        location.objectWillChange.receive(on: RunLoop.main).sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &subscriptions)
        location.$coordinate.compactMap { $0 }.removeDuplicates { $0.latitude == $1.latitude && $0.longitude == $1.longitude }
            .receive(on: RunLoop.main).sink { [weak self] _ in
                Task { @MainActor [weak self] in await self?.loadWeather() }
            }.store(in: &subscriptions)

        // First paint: disk cache if available, otherwise bundled fallback.
        let cached = WallpaperCache.shared.loadImages()
        if let first = cached.first {
            wallpaperImages = cached
            wallpaperImage = first
            wallpaperIsRemote = true
            startWallpaperRotation()
        } else {
            wallpaperImage = Self.bundledFallback()
            wallpaperIsRemote = false
        }
    }

    func bootstrap() async {
        guard !hasBootstrapped else { return }
        hasBootstrapped = true
        async let session: Void = restoreSession()
        await injection.start()
        speech.refreshStatus()
        await loadWeather()
        if wallpaperImages.isEmpty { await loadWallpaper(city: weather.city.isEmpty ? "中国" : weather.city) }
        await session
    }

    func refreshOnForeground() {
        injection.refreshPermissions()
        speech.refreshStatus()
        refreshRecordSummary()
    }

    private static func bundledFallback() -> UIImage? {
        if let url = Bundle.main.url(forResource: "hero_fallback", withExtension: "jpg"),
           let data = try? Data(contentsOf: url),
           let image = UIImage(data: data) {
            return image
        }
        return UIImage(named: "hero_fallback")
    }

    func finishPermissionsIfNeeded() {
        // The onboarding sheet is controlled by RootView's AppStorage.
    }

    func loadWeather() async {
        guard !weatherLoading else { weatherNeedsRefresh = true; return }
        weatherLoading = true
        defer {
            weatherLoading = false
            if weatherNeedsRefresh {
                weatherNeedsRefresh = false
                Task { await loadWeather() }
            }
        }
        do {
            let dto = try await BackendClient.geo(
                lat: location.coordinate?.latitude,
                lng: location.coordinate?.longitude
            )
            guard dto.ok == true, let w = dto.weather else { return }
            weather.isLoaded = true
            weather.updatedAt = Date()
            weather.tip = "出行注意安全，记得留出休息时间"
            weather.city = dto.city ?? weather.city
            weather.province = dto.province ?? weather.province
            weather.temp = w.temp ?? weather.temp
            weather.text = w.text ?? weather.text
            weather.humidity = w.humidity ?? weather.humidity
            weather.wind = w.wind ?? weather.wind
            if let forecast = w.forecast, !forecast.isEmpty {
                var days: [ForecastDay] = []
                for (index, item) in forecast.prefix(3).enumerated() {
                    let name = ["今天", "明天", "后天"][index]
                    let range = "\(item.nightTemp ?? "--")~\(item.dayTemp ?? "--")°"
                    days.append(ForecastDay(name: name, range: range, weather: item.dayWeather ?? "多云"))
                }
                weather.days = days
            }
            await loadWallpaper(city: weather.city)
            if let temp = Double(weather.temp) {
                if temp <= 4 { weather.tip = "气温低，手容易冻僵，带手套" }
                else if temp >= 33 { weather.tip = "天热，记得补水" }
            }
        } catch {
            // Do not present fabricated weather as live data. Keep the last successful reading.
        }
    }

    func openLogin() { showLogin = true }

    func login(phone: String, password: String) async throws {
        let user = try await BackendClient.login(phone: phone, password: password)
        isLoggedIn = true
        userName = user.nickname?.isEmpty == false ? (user.nickname ?? "骑手") : "骑手"
        showLogin = false
        showToast("登录成功；送餐记录保存在本机")
    }

    private func restoreSession() async {
        do {
            guard let user = try await BackendClient.currentUser() else { return }
            isLoggedIn = true
            userName = user.nickname?.isEmpty == false ? user.nickname! : "骑手"
        } catch {
            // Offline use remains available; never claim an unverified session or cloud sync.
        }
    }

    func logout() async {
        do {
            try await BackendClient.logout()
            isLoggedIn = false
            userName = "游客"
            showToast("已退出，本机记录已保留")
        } catch { showToast("退出失败，请检查网络后重试") }
    }

    func loadWallpaper(city: String) async {
        guard !city.isEmpty, !wallpaperFetching else { return }
        wallpaperFetching = true
        defer { wallpaperFetching = false }

        do {
            let result = try await BackendClient.wallpapers(city: city)
            guard !result.urls.isEmpty else { return }

            var loaded = [UIImage?](repeating: nil, count: result.urls.count)
            var firstShown = false
            await withTaskGroup(of: (Int, UIImage?).self) { group in
                for (index, url) in result.urls.enumerated() {
                    group.addTask {
                        guard let data = try? await URLSession.shared.data(from: url).0,
                              let image = UIImage(data: data) else {
                            return (index, nil)
                        }
                        return (index, image)
                    }
                }
                for await (index, image) in group {
                    loaded[index] = image
                    if !firstShown, let image {
                        firstShown = true
                        // Paint the first usable image immediately; do not wait for all 5.
                        wallpaperImages = [image]
                        wallpaperIndex = 0
                        wallpaperImage = image
                        wallpaperToken = UUID()
                        wallpaperIsRemote = true
                        startWallpaperRotation()
                    }
                }
            }

            let images = loaded.compactMap { $0 }
            guard !images.isEmpty else { return }

            wallpaperImages = images
            wallpaperIndex = 0
            wallpaperImage = images[0]
            wallpaperToken = UUID()
            wallpaperIsRemote = true
            WallpaperCache.shared.save(images: images, city: city, day: result.day)
            startWallpaperRotation()
        } catch {
            // Keep the disk cache or bundled fallback; never blank the hero.
        }
    }

    private func startWallpaperRotation() {
        wallpaperTask?.cancel()
        guard wallpaperImages.count > 1 else { return }
        wallpaperTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                guard !Task.isCancelled, let self else { return }
                guard self.tab == .home, !self.wallpaperImages.isEmpty else { continue }
                self.wallpaperIndex = (self.wallpaperIndex + 1) % self.wallpaperImages.count
                self.wallpaperImage = self.wallpaperImages[self.wallpaperIndex]
                self.wallpaperToken = UUID()
            }
        }
    }

    func openAddress() {
        mode = .deliver
        if activeDeliveryID == nil || currentDeliveryCompleted {
            if currentDeliveryCompleted { address = AddressDraft() }
            activeDeliveryID = UUID()
            conversation.resetScope(.delivery)
            quickDrafts[.delivery] = nil
            generatedAddressQuestion = nil
        }
        showAddress = true
    }
    func openPickup() { mode = .pickup; showPickup = true }
    func openDialogue(entry: DialogueEntry = .quickSpeech) {
        pendingPhone = nil
        configureDialogue(entry)
        showDialogue = true
    }
    private func configureDialogue(_ entry: DialogueEntry) {
        if dialogueEntry.scope != entry.scope { injection.lastSpoken = "" }
        conversation.switchScope(entry.scope)
        dialogueEntry = entry
        if let serviceMode = entry.serviceMode { mode = serviceMode }
        conversation.isFaceToFace = entry.startsFaceToFace
    }
    func openSign() { showSign = true }
    func prepareAddressQuestion() {
        generatedAddressQuestion = address.confirmationQuestion
        quickSpeechDraft = address.confirmationQuestion
    }
    func continueToDialogue(call: CustomerPhone? = nil) {
        if mode == .deliver, let generatedAddressQuestion, quickDrafts[.delivery] == generatedAddressQuestion {
            quickDrafts[.delivery] = address.confirmationQuestion
            self.generatedAddressQuestion = address.confirmationQuestion
        }
        configureDialogue(mode == .deliver ? .delivery : .pickup)
        pendingPhone = call
        pendingDialogue = true
        showAddress = false
        showPickup = false
    }
    func formDidDismiss() {
        guard pendingDialogue else { return }
        pendingDialogue = false
        showDialogue = true
    }

    func returnToDeliveryAddress() {
        conversation.stopAll()
        pendingPhone = nil
        returnToAddressAfterDialogue = true
        showDialogue = false
    }
    func dialogueDidDismiss() {
        pendingPhone = nil
        guard returnToAddressAfterDialogue else { return }
        returnToAddressAfterDialogue = false
        // Editing/navigation must keep the same order, even if it was marked done.
        mode = .deliver
        showAddress = true
    }
    func consumePendingPhone() {
        guard let phone = pendingPhone else { return }
        pendingPhone = nil
        dialCustomer(phone)
    }
    func dialCustomer(_ phone: CustomerPhone) {
        conversation.stopAll()
        conversation.isFaceToFace = false
        openExternal(phone.url, failure: "未能打开电话。请复制号码后，在电话 App 中拨号。")
    }
    func openExternal(_ url: URL, failure: String) {
        #if DEBUG && targetEnvironment(simulator)
        // Explicit UI-test interception: tests must never place actual calls.
        if CommandLine.arguments.contains("--test-external-links") {
            externalActionMessage = "测试链接：\(url.absoluteString)"
            return
        }
        #endif
        UIApplication.shared.open(url, options: [:]) { [weak self] opened in
            Task { @MainActor in if !opened { self?.externalActionMessage = failure } }
        }
    }

    @discardableResult func completeOrder(id: UUID = UUID()) -> Bool {
        guard recordError == nil else { showToast(recordError!); return false }
        guard !completedOrders.contains(where: { $0.id == id }) else { return false }
        var updated = completedOrders
        updated.append(CompletedOrder(id: id, completedAt: Date()))
        guard saveOrders(updated) else { return false }
        showToast("已记下这一单，辛苦了")
        return true
    }

    func undoLastOrder() {
        guard let last = completedOrders.last else { return }
        guard saveOrders(completedOrders.filter { $0.id != last.id }) else { return }
        showToast("已撤销上一条记录")
    }

    private func saveOrders(_ orders: [CompletedOrder]) -> Bool {
        guard recordError == nil else { return false }
        do {
            let data = try JSONEncoder().encode(orders)
            UserDefaults.standard.set(data, forKey: recordsKey)
            completedOrders = orders
            refreshRecordSummary()
            return true
        } catch { showToast("记录保存失败，请重试"); return false }
    }

    func refreshRecordSummary() {
        let summary = OrderHistory.summary(completedOrders)
        todayCount = summary.today
        weekCount = summary.week
        monthCount = summary.month
        yearCount = summary.year
        records = summary.days
    }

    func showToast(_ message: String) {
        toast = message
    }

    func speak(_ text: String, usePreset: Bool = true, sourceID: String? = nil) {
        if speech.isRecording { speech.stop() }
        injection.speak(text, usePreset: usePreset, sourceID: sourceID)
    }

    func toggleInjection() async {
        guard !changingInjection else { return }
        changingInjection = true
        defer { changingInjection = false }
        await injection.toggle()
        showToast(injection.statusText)
    }

    func recognizeScreenshot(_ data: Data, pickup target: Bool) async -> String {
        isRecognizing = true
        defer { isRecognizing = false }
        do {
            let text = try await BackendClient.ocr(imageData: data)
            try Task.checkCancellation()
            let changed = target ? applyPickupText(text) : applyAddressText(text)
            return changed ? "已填入识别结果，请核对后继续。" : "已识别文字，但未找到明确的地址或取餐字段，请手动填写。"
        } catch {
            return "识别失败：\(error.localizedDescription)"
        }
    }

    @discardableResult func applyAddressText(_ text: String) -> Bool {
        let result = ScreenshotParser.address(text)
        var found = false
        if !result.phone.isEmpty { address.phone = result.phone; found = true }
        if !result.floor.isEmpty { address.floor = result.floor; found = true }
        if !result.room.isEmpty { address.room = result.room; found = true }
        if !result.building.isEmpty { address.building = result.building; found = true }
        if !result.community.isEmpty { address.community = result.community; found = true }
        return found
    }

    @discardableResult func applyPickupText(_ text: String) -> Bool {
        let result = ScreenshotParser.pickup(text)
        var found = false
        if !result.phone.isEmpty { pickup.phone = result.phone; found = true }
        if !result.code.isEmpty { pickup.code = result.code; found = true }
        if !result.merchant.isEmpty { pickup.merchant = result.merchant; found = true }
        if !result.address.isEmpty { pickup.address = result.address; found = true }
        return found
    }
}
