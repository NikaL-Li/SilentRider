import SwiftUI

struct RootView: View {
    @StateObject private var app = AppState()
    @AppStorage("ylct.native.onboarded") private var onboarded = false
    @AppStorage("ylct.appearance") private var appearance = "system"
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPermissions = false
    @State private var showOnboarding = false

    var body: some View {
        ZStack {
            YLCTBackground()
            Group {
                switch app.tab {
                case .home: HomeView()
                case .records: RecordsView()
                case .account: AccountView()
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if let toast = app.toast {
                    Text(toast).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                        .multilineTextAlignment(.center).padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Color.ylctNavy.opacity(0.95), in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityAddTraits(.updatesFrequently)
                        .task(id: toast) {
                            do { try await Task.sleep(for: .seconds(3)) } catch { return }
                            if app.toast == toast { app.toast = nil }
                        }
                }
                GlassTabBar(selection: $app.tab)
            }.padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 6)
        }
        .environmentObject(app)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .task {
            if UserDefaults.standard.object(forKey: "ylct.appearance") == nil,
               UserDefaults.standard.object(forKey: "ylct.followSystemAppearance") as? Bool == false { appearance = "dark" }
            #if DEBUG && targetEnvironment(simulator)
            // Only reset the guide flag on the simulator; never reset user data.
            if CommandLine.arguments.contains("--test-first-launch") {
                UserDefaults.standard.removeObject(forKey: "ylct.native.onboarded")
                onboarded = false
            }
            // Deterministic entry points for screenshot review; no seeded or saved data.
            if let index = CommandLine.arguments.firstIndex(of: "--review-screen"), CommandLine.arguments.indices.contains(index + 1) {
                switch CommandLine.arguments[index + 1] {
                case "account": app.tab = .account
                case "records": app.tab = .records
                case "login": app.tab = .account; app.showLogin = true
                case "delivery": app.openAddress()
                case "pickup": app.openPickup()
                case "dialogue": app.openDialogue(entry: CommandLine.arguments.contains("--review-listen") ? .faceToFace : .quickSpeech)
                case "permissions": showPermissions = true
                case "onboarding": showOnboarding = true
                case "sign": app.openSign()
                default: break
                }
            } else if !onboarded { showOnboarding = true }
            #else
            if !onboarded { showOnboarding = true }
            #endif
            await app.bootstrap()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { app.refreshOnForeground() }
            if phase == .background {
                app.conversation.setForeground(false)
                app.speech.stop()
                if app.conversation.isFaceToFace { app.injection.stopSpeaking() }
            }
            if phase == .active { app.conversation.setForeground(true) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in app.refreshRecordSummary() }
        .sheet(isPresented: $app.showAddress, onDismiss: app.formDidDismiss) { AddressSheet().environmentObject(app) }
        .sheet(isPresented: $app.showPickup, onDismiss: app.formDidDismiss) { PickupSheet().environmentObject(app) }
        .sheet(isPresented: $app.showDialogue, onDismiss: app.dialogueDidDismiss) { DialogueView().environmentObject(app) }
        .sheet(isPresented: $showPermissions) { PermissionsView().environmentObject(app) }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView {
                onboarded = true
                showOnboarding = false
            }.environmentObject(app)
        }
        .fullScreenCover(isPresented: $app.showSign) { SignView().environmentObject(app) }
        .environment(\.playbackClock, app.injection.playbackClock)
    }
}

struct GlassTabBar: View {
    @Binding var selection: YLCTTab
    var body: some View {
        HStack(spacing: 5) {
            ForEach(YLCTTab.allCases) { tab in
                Button { selection = tab } label: {
                    HStack(spacing: 7) {
                        Image(systemName: tab.icon).font(.body.weight(.semibold))
                        Text(tab.rawValue).font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(selection == tab ? Color.ylctBlue : Color.ylctTextSecondary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(selection == tab ? Color.ylctBlue.opacity(0.12) : .clear, in: Capsule())
                }
                .buttonStyle(PressStyle())
                .accessibilityAddTraits(selection == tab ? [.isSelected] : [])
                .accessibilityIdentifier("tab.\(tab.id)")
            }
        }.padding(6).background(.regularMaterial, in: Capsule())
            .overlay { Capsule().stroke(Color.ylctStroke.opacity(0.65), lineWidth: 0.7) }
    }
}
