// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWPhotoItem: Identifiable {
    let id = UUID()
    let plwDisplayPath: String
    let plwPrintPath: String
}

struct PLWPhotoSheet: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    let plwTitle: String

    @State private var plwItems: [PLWPhotoItem] = []
    @State private var plwAdding = false

    private let plwMaximumTotal = 30
    private let plwMaximumPerPick = 9

    var body: some View {
        PLWBottomSheet(
            plwTitle: plwTitle,
            plwOnCancel: {
                plwModel.plwHomeSheet = nil
            },
            plwContent: {
            VStack(spacing: 12) {
                Button {
                    plwAddImages()
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 24, weight: .medium))
                        Text("添加图片")
                            .font(PLWTheme.plwFont(28, weight: .medium))
                    }
                    .foregroundStyle(PLWTheme.plwAccent)
                    .frame(maxWidth: .infinity)
                    .frame(height: PLWMetrics.plwRpx(160))
                    .background(
                        RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(20), style: .continuous)
                            .fill(PLWTheme.plwAccent.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(20), style: .continuous)
                            .stroke(
                                PLWTheme.plwAccent.opacity(0.5),
                                style: StrokeStyle(lineWidth: 1, dash: [6, 4])
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(plwAdding)
                .accessibilityIdentifier("photo.add")

                ForEach(plwItems) { plwItem in
                    plwThumbnail(plwItem)
                }

                if plwItems.isEmpty {
                    Text("请添加需要打印的图片，单次最多选择 9 张")
                        .font(PLWTheme.plwFont(24))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                        .padding(.top, 8)
                }
            }
            },
            plwFooter: {
            PLWPrimaryButton(
                plwTitle: "确定\(plwItems.count)",
                plwEnabled: !plwItems.isEmpty,
                plwGradient: true
            ) {
                let plwPaths = plwItems.map(\.plwPrintPath)
                plwItems = []
                Task { await plwModel.plwPrintPhotoPaths(plwPaths) }
            }
            .accessibilityIdentifier("photo.confirm")
            }
        )
    }

    private func plwThumbnail(_ plwItem: PLWPhotoItem) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                plwModel.plwPresentQuickLook(
                    plwPaths: plwItems.map(\.plwDisplayPath),
                    plwInitialIndex: plwItems.firstIndex(where: { $0.id == plwItem.id }) ?? 0
                )
            } label: {
                PLWPathImage(plwPath: plwItem.plwDisplayPath, plwContentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(658.0 / 444.0, contentMode: .fit)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(20), style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                plwItems.removeAll { $0.id == plwItem.id }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.black.opacity(0.55)))
                    .padding(8)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("photo.delete")
        }
    }

    private func plwAddImages() {
        guard !plwAdding else { return }
        let plwRemaining = plwMaximumTotal - plwItems.count
        guard plwRemaining > 0 else {
            PLWToastCenter.shared.plwShow("最多可添加\(plwMaximumTotal)张")
            return
        }
        plwAdding = true
        Task {
            defer { plwAdding = false }
            do {
                let plwURLs = try await plwModel.plwPickImagePaths(limit: min(plwMaximumPerPick, plwRemaining))
                var plwNext = plwItems
                for plwURL in plwURLs {
                    guard plwNext.count < plwMaximumTotal else {
                        PLWToastCenter.shared.plwShow("最多可添加\(plwMaximumTotal)张")
                        break
                    }
                    do {
                        let plwStored = try plwModel.plwWorkspace.plwCopyIntoPrintImages(
                            source: plwURL,
                            plwIndex: plwNext.count
                        )
                        plwNext.append(PLWPhotoItem(
                            plwDisplayPath: plwURL.path,
                            plwPrintPath: plwStored.path
                        ))
                    } catch {
                        PLWToastCenter.shared.plwShow("导入失败")
                    }
                }
                plwItems = plwNext
            } catch {
                plwModel.plwPresentError(error)
            }
        }
    }
}
