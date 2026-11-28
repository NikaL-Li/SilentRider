import SwiftUI
import PhotosUI
import UIKit

struct FieldBox<Content: View>: View {
    let label: String
    let content: Content
    init(label: String, @ViewBuilder content: () -> Content) { self.label = label; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FieldLabel(text: label)
            content.font(.body).foregroundStyle(Color.ylctText)
                .padding(14).background(Color.ylctField, in: RoundedRectangle(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color.ylctStroke, lineWidth: 0.7) }
                .accessibilityLabel(label)
        }
    }
}
struct ScreenshotButton: View {
    let title: String
    let busy: Bool
    @Binding var item: PhotosPickerItem?
    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            HStack(spacing: 12) {
                if busy { ProgressView().tint(.ylctBlue) }
                else { Image(systemName: "text.viewfinder").font(.title2) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(busy ? "正在识别，请稍候…" : title).font(.headline)
                    Text("选择截图后自动填写，再由你核对").font(.caption).foregroundStyle(Color.ylctTextSecondary)
                }
                Spacer()
                Image(systemName: "plus.circle").font(.title3)
            }.foregroundStyle(Color.ylctBlue).padding(16).frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.ylctBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(PressStyle()).disabled(busy)
    }
}
private func screenshotData(_ item: PhotosPickerItem) async throws -> Data {
    guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else { throw BackendError.decode }
    let scale = min(1, 2048 / max(image.size.width, image.size.height))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let resized = UIGraphicsImageRenderer(size: CGSize(width: image.size.width * scale, height: image.size.height * scale), format: format).image { _ in
        image.draw(in: CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale))
    }
    guard let compressed = resized.jpegData(compressionQuality: 0.86) else { throw BackendError.decode }
    return compressed
}

struct AddressSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var pickerItem: PhotosPickerItem?
    @State private var ocrMessage: String?
    @State private var busy = false
    @State private var confirmClear = false
    @FocusState private var editing: Bool
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("这一单，送到哪里？").font(.title2.bold()).foregroundStyle(Color.ylctText)
                        Text("截图识别或手动填写，也可以直接进入沟通。")
                            .font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                    }
                    ScreenshotButton(title: "识别订单截图", busy: busy, item: $pickerItem)
                    if let ocrMessage { Text(ocrMessage).font(.subheadline).foregroundStyle(Color.ylctTextSecondary).accessibilityAddTraits(.updatesFrequently) }
                    VStack(spacing: 17) {
                        FieldBox(label: "小区 / 详细地址") { TextField("填写小区、街道或门牌", text: $app.address.community, axis: .vertical).lineLimit(1...3).focused($editing) }
                        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 17)) : AnyLayout(HStackLayout(spacing: 12))
                        layout {
                            FieldBox(label: "楼栋") { TextField("如 A 栋", text: $app.address.building).focused($editing) }
                            FieldBox(label: "房号") { TextField("如 1502", text: $app.address.room).keyboardType(.numbersAndPunctuation).focused($editing) }
                            FieldBox(label: "楼层") { TextField("如 15", text: $app.address.floor).keyboardType(.numberPad).focused($editing) }
                        }
                        FieldBox(label: "顾客手机号（选填）") { TextField("填写顾客手机号", text: $app.address.phone).keyboardType(.phonePad).focused($editing) }
                        FieldBox(label: "送达备注（选填）") { TextField("如：放门口，请勿敲门", text: $app.address.note, axis: .vertical).lineLimit(1...3).focused($editing) }
                    }.ylctCard(padding: 16)
                    Text("截图只在识别时上传；播报前请核对地址。进入沟通不会自动发声。")
                        .font(.caption).foregroundStyle(Color.ylctTextSecondary)
                }.padding(20)
            }
            .scrollDismissesKeyboard(.interactively).background(YLCTBackground())
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: app.address.summary.isEmpty ? "直接进入沟通" : "带上地址，开始沟通", systemImage: "bubble.left.and.bubble.right.fill") {
                    editing = false
                    app.mode = .deliver
                    app.continueToDialogue()
                }.disabled(busy).padding(16).background(.regularMaterial)
            }
            .navigationTitle("送餐").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { Button("清空") { confirmClear = true }.disabled(busy) }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完成") { editing = false } }
            }
            .confirmationDialog("清空这一单的地址信息？", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("清空", role: .destructive) { app.address = AddressDraft(); ocrMessage = nil }
            }
        }.tint(.ylctBlue)
            .task(id: pickerItem) {
                guard let pickerItem else { return }
                busy = true
                defer { busy = false }
                do {
                    let data = try await screenshotData(pickerItem)
                    try Task.checkCancellation()
                    ocrMessage = await app.recognizeScreenshot(data, pickup: false)
                } catch is CancellationError { return }
                catch { ocrMessage = "图片读取失败，请重新选择。" }
            }
    }
}

struct PickupSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var pickerItem: PhotosPickerItem?
    @State private var ocrMessage: String?
    @State private var busy = false
    @State private var confirmClear = false
    @FocusState private var editing: Bool
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("取餐信息，先准备好").font(.title2.bold()).foregroundStyle(Color.ylctText)
                        Text("让商家看清取餐码，也能帮你直接说出来。")
                            .font(.subheadline).foregroundStyle(Color.ylctTextSecondary)
                    }
                    ScreenshotButton(title: "识别取餐截图", busy: busy, item: $pickerItem)
                    if let ocrMessage { Text(ocrMessage).font(.subheadline).foregroundStyle(Color.ylctTextSecondary).accessibilityAddTraits(.updatesFrequently) }
                    VStack(spacing: 17) {
                        FieldBox(label: "商家名称") { TextField("填写店名", text: $app.pickup.merchant).focused($editing) }
                        FieldBox(label: "取餐码") { TextField("如 A123", text: $app.pickup.code).textInputAutocapitalization(.characters).autocorrectionDisabled().focused($editing) }
                        FieldBox(label: "手机号 / 手机尾号（选填）") { TextField("填写手机号或尾号", text: $app.pickup.phone).keyboardType(.phonePad).focused($editing) }
                        FieldBox(label: "取餐地址（选填）") { TextField("填写商家地址", text: $app.pickup.address, axis: .vertical).lineLimit(1...3).focused($editing) }
                    }.ylctCard(padding: 16)
                    Label("取餐码与手机尾号分开保存，不会覆盖顾客的手机号。", systemImage: "checkmark.shield")
                        .font(.caption).foregroundStyle(Color.ylctTextSecondary)
                }.padding(20)
            }.scrollDismissesKeyboard(.interactively).background(YLCTBackground())
                .safeAreaInset(edge: .bottom) {
                    PrimaryButton(title: "带上信息，开始沟通", systemImage: "bubble.left.and.bubble.right.fill") {
                        editing = false
                        app.mode = .pickup
                        app.continueToDialogue()
                    }.disabled(busy).padding(16).background(.regularMaterial)
                }
                .navigationTitle("取餐").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
                    ToolbarItem(placement: .topBarTrailing) { Button("清空") { confirmClear = true }.disabled(busy) }
                    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完成") { editing = false } }
                }
                .confirmationDialog("清空这一单的取餐信息？", isPresented: $confirmClear, titleVisibility: .visible) {
                    Button("清空", role: .destructive) { app.pickup = PickupDraft(); ocrMessage = nil }
                }
        }.tint(.ylctBlue)
            .task(id: pickerItem) {
                guard let pickerItem else { return }
                busy = true
                defer { busy = false }
                do {
                    let data = try await screenshotData(pickerItem)
                    try Task.checkCancellation()
                    ocrMessage = await app.recognizeScreenshot(data, pickup: true)
                } catch is CancellationError { return }
                catch { ocrMessage = "图片读取失败，请重新选择。" }
            }
    }
}
