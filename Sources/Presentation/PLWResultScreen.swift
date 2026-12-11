// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWResultScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    let plwPayload: PLWResultPayload

    @State private var plwPageIndex = 0
    @State private var plwShowsNotice = true
    @State private var plwPrintedCachePath: String?

    private var plwPages: [String] {
        plwPayload.plwPageImagePaths.filter { !$0.isEmpty }
    }

    private var plwCarouselHeight: CGFloat {
        PLWMetrics.plwRpx(2 * 0.678 * PLWMetrics.plwScreenHeight)
    }

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar("转换结果", plwOnBack: { plwModel.plwReturnHome() })
            if plwShowsNotice {
                PLWNoticeBanner(plwText: "已转换为PDF格式")
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    plwCarousel
                    plwFileSummary
                }
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PLWBottomActionBar(plwActions: [
                PLWBottomAction(
                    id: "share",
                    plwTitle: "分享文件",
                    plwSystemImage: "square.and.arrow.up",
                    plwEnabled: true,
                    plwAction: { plwShare() }
                ),
                PLWBottomAction(
                    id: "print",
                    plwTitle: "打印文件",
                    plwSystemImage: "printer",
                    plwEnabled: true,
                    plwAction: { plwPrint() }
                ),
                PLWBottomAction(
                    id: "save",
                    plwTitle: "保存文件",
                    plwSystemImage: "tray.and.arrow.down",
                    plwEnabled: true,
                    plwAction: { plwSave() }
                )
            ])
        }
        .task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation(.easeInOut(duration: 0.2)) { plwShowsNotice = false }
        }
    }

    private var plwCarousel: some View {
        ZStack(alignment: .bottomTrailing) {
            if plwPages.isEmpty {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white)
                    VStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 38, weight: .light))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                        Text("暂无预览")
                            .font(PLWTheme.plwFont(26))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                    }
                }
                .frame(height: plwCarouselHeight)
                .padding(.horizontal, 16)
            } else {
                TabView(selection: $plwPageIndex) {
                    ForEach(Array(plwPages.enumerated()), id: \.offset) { plwIndex, plwPath in
                        ZStack {
                            Color.white
                            PLWPathImage(plwPath: plwPath, plwContentMode: .fit)
                                .padding(.vertical, 8)
                        }
                        .tag(plwIndex)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: plwCarouselHeight)
                .padding(.horizontal, 16)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityIdentifier("result.carousel")

                Text("\(plwPageIndex + 1) / \(plwPages.count)")
                    .font(PLWTheme.plwFont(24, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, PLWMetrics.plwRpx(25))
                    .padding(.vertical, PLWMetrics.plwRpx(10))
                    .background(
                        RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(10), style: .continuous)
                            .fill(Color.black.opacity(0.35))
                    )
                    .padding(.trailing, 30)
                    .padding(.bottom, 16)
                    .accessibilityIdentifier("result.pageBadge")
            }
        }
    }

    private var plwFileSummary: some View {
        HStack(spacing: 10) {
            PLWFileTypeIcon(plwType: "pdf")
            VStack(alignment: .leading, spacing: 3) {
                Text((plwPayload.plwPDFPath as NSString).lastPathComponent)
                    .font(PLWTheme.plwFont(27, weight: .medium))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                    .lineLimit(1)
                Text("PDF 文件 · 已保存在应用内，可分享、打印或保存到文件列表")
                    .font(PLWTheme.plwFont(22))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
        )
        .padding(.horizontal, 16)
    }

    private func plwShare() {
        Task { await plwModel.plwShareResult(plwPayload) }
    }

    private func plwPrint() {
        if plwPrintedCachePath == nil {
            plwPrintedCachePath = plwPayload.plwPDFPath
        }
        guard let plwPath = plwPrintedCachePath else { return }
        Task {
            await plwModel.plwPrintPaths(
                [plwPath],
                plwJobName: (plwPayload.plwPDFPath as NSString).lastPathComponent
            )
        }
    }

    private func plwSave() {
        Task { await plwModel.plwSaveResult(plwPayload) }
    }
}
