// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI
import UIKit

struct PLWPreviewScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @State private var plwImagePath: String
    @State private var plwShowsCrop = false
    @State private var plwBusy = false

    init(plwModel: PLWWorkspaceModel, plwImagePath: String) {
        self.plwModel = plwModel
        _plwImagePath = State(initialValue: plwImagePath)
    }

    private var plwImage: UIImage? {
        UIImage(contentsOfFile: plwImagePath)
    }

    private var plwIsLongImage: Bool {
        guard let plwImage, plwImage.size.width > 0 else { return false }
        let plwDisplayedHeight = plwImage.size.height
            * (PLWMetrics.plwScreenWidth / plwImage.size.width)
        return plwDisplayedHeight > PLWMetrics.plwScreenHeight * 0.7
    }

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar("图像预览", plwOnBack: { plwModel.plwReturnHome() })
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        PLWPathImage(plwPath: plwImagePath, plwContentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 220, maxHeight: PLWMetrics.plwScreenHeight * 0.58)
                            .padding(.vertical, 6)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        if plwIsLongImage {
                            Button {
                                plwShowsCrop = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "crop")
                                    Text("裁剪")
                                }
                                .font(PLWTheme.plwFont(25, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Color.black.opacity(0.55)))
                            }
                            .buttonStyle(.plain)
                            .padding(12)
                            .accessibilityIdentifier("preview.crop")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                    if plwIsLongImage {
                        Text("检测到长图，可使用裁剪功能调整画面后再转换。")
                            .font(PLWTheme.plwFont(23))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PLWBottomActionBar(plwActions: [
                PLWBottomAction(
                    id: "reshoot",
                    plwTitle: "重新拍摄",
                    plwSystemImage: "camera",
                    plwEnabled: true,
                    plwAction: { plwReshoot() }
                ),
                PLWBottomAction(
                    id: "confirm",
                    plwTitle: "确认",
                    plwSystemImage: "checkmark.circle",
                    plwEnabled: true,
                    plwAction: { plwConfirm() }
                )
            ])
        }
        .sheet(isPresented: $plwShowsCrop) {
            PLWCropScreen(plwModel: plwModel, plwImagePath: plwImagePath) { plwNewPath in
                plwImagePath = plwNewPath
                plwShowsCrop = false
            }
        }
    }

    private func plwReshoot() {
        guard !plwBusy else { return }
        plwBusy = true
        Task {
            defer { plwBusy = false }
            if let plwPath = await plwModel.plwPickSingleImageForPreview() {
                plwImagePath = plwPath
            }
        }
    }

    private func plwConfirm() {
        guard !plwBusy else { return }
        plwBusy = true
        Task {
            defer { plwBusy = false }
            await plwModel.plwConvertImageForPreview(plwImagePath: plwImagePath)
        }
    }
}
