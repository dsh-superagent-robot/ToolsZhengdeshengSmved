// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI
import UIKit

/// 长图裁剪组件：固定 3:4 取景框，支持拖动与缩放，输出 JPEG。
struct PLWCropScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    let plwImagePath: String
    let plwOnCropped: (String) -> Void

    @Environment(\.dismiss) private var plwDismiss
    @State private var plwZoom: CGFloat = 1
    @State private var plwLastZoom: CGFloat = 1
    @State private var plwOffset: CGSize = .zero
    @State private var plwLastOffset: CGSize = .zero
    @State private var plwError: String?

    private var plwImage: UIImage? {
        UIImage(contentsOfFile: plwImagePath)
    }

    var body: some View {
        GeometryReader { plwGeometry in
            let plwFrameWidth = plwGeometry.size.width - 32
            let plwFrameHeight = min(plwFrameWidth * 4.0 / 3.0, plwGeometry.size.height - 190)
            VStack(spacing: 0) {
                plwHeader
                Spacer(minLength: 0)
                ZStack {
                    Color.black
                    plwImageLayer(plwFrame: CGSize(width: plwFrameWidth, height: plwFrameHeight))
                        .frame(width: plwFrameWidth, height: plwFrameHeight)
                        .clipped()
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .stroke(Color.white, lineWidth: 1.5)
                        .frame(width: plwFrameWidth, height: plwFrameHeight)
                        .allowsHitTesting(false)
                }
                .frame(width: plwFrameWidth, height: plwFrameHeight)
                .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
                .gesture(plwDragGesture(plwFrame: CGSize(width: plwFrameWidth, height: plwFrameHeight)))
                .simultaneousGesture(plwMagnificationGesture(plwFrame: CGSize(width: plwFrameWidth, height: plwFrameHeight)))
                .accessibilityIdentifier("crop.frame")

                Text("拖动图片调整裁剪位置，双指缩放；取景框内画面将被保留。")
                    .font(PLWTheme.plwFont(23))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 14)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(plwHex: 0xF4F6F8).ignoresSafeArea())
        }
        .toolbar(.hidden, for: .navigationBar)
        .alert("裁剪失败", isPresented: Binding(
            get: { plwError != nil },
            set: { if !$0 { plwError = nil } }
        )) {
            Button("确定", role: .cancel) { plwError = nil }
        } message: {
            Text(plwError ?? "")
        }
    }

    private var plwHeader: some View {
        HStack {
            Button("取消") { plwDismiss() }
                .font(PLWTheme.plwFont(30))
                .foregroundStyle(PLWTheme.plwAccent)
                .frame(height: 44)
            Spacer()
            Text("裁剪")
                .font(PLWTheme.plwFont(36, weight: .medium))
                .foregroundStyle(PLWTheme.plwPrimaryText)
            Spacer()
            Button("完成") { plwCrop() }
                .font(PLWTheme.plwFont(30, weight: .medium))
                .foregroundStyle(PLWTheme.plwAccent)
                .frame(height: 44)
                .accessibilityIdentifier("crop.confirm")
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(Color.white)
    }

    @ViewBuilder
    private func plwImageLayer(plwFrame: CGSize) -> some View {
        if let plwImage {
            Image(uiImage: plwImage)
                .resizable()
                .scaledToFill()
                .frame(width: plwFrame.width, height: plwFrame.height)
                .scaleEffect(plwZoom)
                .offset(plwOffset)
        } else {
            Color.black
        }
    }

    private func plwMaximumOffset(plwFrame: CGSize, plwZoomValue: CGFloat) -> CGSize {
        guard let plwImage else { return .zero }
        let plwBaseScale = max(plwFrame.width / max(plwImage.size.width, 1), plwFrame.height / max(plwImage.size.height, 1))
        let plwScale = plwBaseScale * plwZoomValue
        let plwDisplayed = CGSize(width: plwImage.size.width * plwScale, height: plwImage.size.height * plwScale)
        return CGSize(
            width: max(0, (plwDisplayed.width - plwFrame.width) / 2),
            height: max(0, (plwDisplayed.height - plwFrame.height) / 2)
        )
    }

    private func plwClampOffset(_ plwCandidate: CGSize, plwFrame: CGSize, plwZoomValue: CGFloat) -> CGSize {
        let plwLimit = plwMaximumOffset(plwFrame: plwFrame, plwZoomValue: plwZoomValue)
        return CGSize(
            width: min(max(plwCandidate.width, -plwLimit.width), plwLimit.width),
            height: min(max(plwCandidate.height, -plwLimit.height), plwLimit.height)
        )
    }

    private func plwDragGesture(plwFrame: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { plwValue in
                let plwCandidate = CGSize(
                    width: plwLastOffset.width + plwValue.translation.width,
                    height: plwLastOffset.height + plwValue.translation.height
                )
                plwOffset = plwClampOffset(plwCandidate, plwFrame: plwFrame, plwZoomValue: plwZoom)
            }
            .onEnded { _ in
                plwLastOffset = plwOffset
            }
    }

    private func plwMagnificationGesture(plwFrame: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { plwValue in
                plwZoom = min(max(plwLastZoom * plwValue, 1), 4)
                plwOffset = plwClampOffset(plwOffset, plwFrame: plwFrame, plwZoomValue: plwZoom)
            }
            .onEnded { _ in
                plwLastZoom = plwZoom
                plwLastOffset = plwOffset
            }
    }

    private func plwCrop() {
        guard let plwImage else {
            plwError = "无法读取图片"
            return
        }
        let plwFrameWidth = PLWMetrics.plwScreenWidth - 32
        let plwFrameHeight = min(plwFrameWidth * 4.0 / 3.0, PLWMetrics.plwScreenHeight - 190)
        let plwFrame = CGSize(width: plwFrameWidth, height: plwFrameHeight)
        let plwBaseScale = max(plwFrame.width / max(plwImage.size.width, 1), plwFrame.height / max(plwImage.size.height, 1))
        let plwScale = plwBaseScale * plwZoom
        let plwDisplayed = CGSize(width: plwImage.size.width * plwScale, height: plwImage.size.height * plwScale)
        let plwOriginX = (plwFrame.width - plwDisplayed.width) / 2 + plwOffset.width
        let plwOriginY = (plwFrame.height - plwDisplayed.height) / 2 + plwOffset.height
        let plwSourceX = -plwOriginX / plwScale
        let plwSourceY = -plwOriginY / plwScale
        let plwOutputScale: CGFloat = 2
        let plwOutputSize = CGSize(
            width: plwFrame.width * plwOutputScale,
            height: plwFrame.height * plwOutputScale
        )
        let plwRenderer = UIGraphicsImageRenderer(size: plwOutputSize)
        let plwCropped = plwRenderer.image { plwContext in
            UIColor.white.setFill()
            plwContext.fill(CGRect(origin: .zero, size: plwOutputSize))
            let plwRect = CGRect(
                x: -plwSourceX * plwScale * plwOutputScale,
                y: -plwSourceY * plwScale * plwOutputScale,
                width: plwDisplayed.width * plwOutputScale,
                height: plwDisplayed.height * plwOutputScale
            )
            plwImage.draw(in: plwRect)
        }
        guard let plwData = plwCropped.jpegData(compressionQuality: 0.95) else {
            plwError = "裁剪失败"
            return
        }
        do {
            let plwURL = try plwModel.plwWorkspace.plwPersistConvertedImage(
                data: plwData,
                plwBaseName: "裁剪",
                plwExtension: "jpg"
            )
            plwOnCropped(plwURL.path)
        } catch {
            plwError = error.localizedDescription
        }
    }
}
