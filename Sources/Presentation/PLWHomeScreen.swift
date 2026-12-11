// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWHomeScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel

    private let plwColumns = [
        GridItem(.flexible(), spacing: 11),
        GridItem(.flexible(), spacing: 11)
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            PLWTheme.plwPageBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                plwTopBar
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        plwTitleRow
                            .padding(.top, 10)
                        plwFunctionGrid
                            .padding(.top, 14)
                        plwSectionRow
                            .padding(.top, 18)
                        plwConversionGrid
                            .padding(.top, 10)
                        plwGuideRow
                            .padding(.top, 18)
                        plwFooterNote
                            .padding(.top, 20)
                            .padding(.bottom, 28)
                    }
                    .padding(.horizontal, 16)
                }
            }
            if let plwSheet = plwModel.plwHomeSheet {
                plwSheetView(plwSheet)
                    .transition(.move(edge: .bottom))
                    .zIndex(2)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .animation(.easeInOut(duration: 0.24), value: plwModel.plwHomeSheet)
        .onAppear { plwModel.plwRequestReviewIfNeeded() }
    }

    // MARK: - 顶栏

    private var plwTopBar: some View {
        HStack(spacing: 8) {
            Button {
                plwModel.plwOpenSettings()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 23, weight: .medium))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                        .frame(width: 44, height: 44, alignment: .leading)
                    if plwModel.plwSnapshot.plwRedDotVisible {
                        Circle()
                            .fill(PLWTheme.plwPromo)
                            .frame(width: 9, height: 9)
                            .offset(x: 2, y: 8)
                            .accessibilityIdentifier("home.redDot.menu")
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.menu")
            .accessibilityLabel("设置")

            Spacer()
            Text("欢迎使用")
                .font(PLWTheme.plwFont(30, weight: .medium))
                .foregroundStyle(PLWTheme.plwPrimaryText)
                .accessibilityIdentifier("home.welcome")
        }
        .padding(.horizontal, 16)
        .frame(height: 46)
        .background(PLWTheme.plwPageBackground)
    }

    // MARK: - 标题

    private var plwTitleRow: some View {
        HStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "printer.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwAccent)
                if plwModel.plwSnapshot.plwRedDotVisible {
                    Circle()
                        .fill(PLWTheme.plwPromo)
                        .frame(width: 8, height: 8)
                        .offset(x: 3, y: -2)
                        .accessibilityIdentifier("home.redDot.title")
                }
            }
            Text("手机打印机")
                .font(PLWTheme.plwFont(46, weight: .bold))
                .foregroundStyle(PLWTheme.plwPrimaryText)
                .accessibilityIdentifier("home.title")
        }
    }

    // MARK: - 四宫格

    private var plwFunctionGrid: some View {
        LazyVGrid(columns: plwColumns, spacing: 11) {
            plwFunctionTile(
                plwTitle: "照片打印",
                plwIcon: "photo.on.rectangle.angled",
                plwTint: Color(plwHex: 0x5568E8),
                plwIdentifier: "home.photo"
            ) {
                plwModel.plwHomeSheet = .plwPhoto
            }
            plwFunctionTile(
                plwTitle: "打印文件",
                plwIcon: "doc.text.magnifyingglass",
                plwTint: Color(plwHex: 0x2E9E61),
                plwIdentifier: "home.printFile"
            ) {
                Task { await plwModel.plwStartPrintFileFlow() }
            }
            plwFunctionTile(
                plwTitle: "错题打印",
                plwIcon: "square.and.pencil",
                plwTint: Color(plwHex: 0xFF8A3D),
                plwIdentifier: "home.wrongTopic"
            ) {
                plwModel.plwHomeSheet = .plwWrongTopic
            }
            plwFunctionTile(
                plwTitle: "网页打印",
                plwIcon: "globe",
                plwTint: Color(plwHex: 0x9B51E0),
                plwIdentifier: "home.web"
            ) {
                plwModel.plwHomeSheet = .plwWeb
            }
        }
    }

    private func plwFunctionTile(
        plwTitle: String,
        plwIcon: String,
        plwTint: Color,
        plwIdentifier: String,
        plwAction: @escaping () -> Void
    ) -> some View {
        Button(action: plwAction) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(plwTint.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: plwIcon)
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(plwTint)
                }
                Text(plwTitle)
                    .font(PLWTheme.plwFont(31, weight: .medium))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
            }
            .frame(maxWidth: .infinity)
            .frame(height: PLWMetrics.plwRpx(250))
            .background(
                RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous)
                    .fill(Color.white)
                    .shadow(color: PLWTheme.plwCardShadow.opacity(0.45), radius: 6, x: 0, y: 3)
            )
            .contentShape(RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(plwIdentifier)
    }

    // MARK: - 查看文件与转换功能

    private var plwSectionRow: some View {
        HStack(alignment: .center) {
            Button {
                plwModel.plwOpenFiles()
            } label: {
                HStack(spacing: 5) {
                    Text("查看转换文件")
                        .font(PLWTheme.plwFont(30, weight: .medium))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(PLWTheme.plwAccent)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.files")

            Spacer()

            HStack(spacing: 5) {
                Text("转换功能")
                    .font(PLWTheme.plwFont(35, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
            }
        }
    }

    private var plwConversionGrid: some View {
        LazyVGrid(columns: plwColumns, spacing: 11) {
            plwConversionCard(
                plwKind: .imageToPDF,
                plwIcon: "photo.stack",
                plwTint: Color(plwHex: 0x5568E8),
                plwIdentifier: "home.convert.imageToPDF"
            ) {
                guard plwModel.plwConversionsRequireNetwork() else { return }
                Task { await plwModel.plwStartImageConversionFlow() }
            }
            plwConversionCard(
                plwKind: .txtToPDF,
                plwIcon: "text.document",
                plwTint: Color(plwHex: 0x2E9E61),
                plwIdentifier: "home.convert.txtToPDF"
            ) {
                guard plwModel.plwConversionsRequireNetwork() else { return }
                Task { await plwModel.plwStartTXTConversionFlow() }
            }
        }
    }

    private func plwConversionCard(
        plwKind: PLWConversionKind,
        plwIcon: String,
        plwTint: Color,
        plwIdentifier: String,
        plwAction: @escaping () -> Void
    ) -> some View {
        Button(action: plwAction) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(plwTint.opacity(0.12))
                        .frame(width: 48, height: 48)
                    Image(systemName: plwIcon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(plwTint)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(plwKind.plwTitle)
                        .font(PLWTheme.plwFont(30, weight: .medium))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(plwKind.plwSubtitle)
                        .font(PLWTheme.plwFont(23))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: PLWMetrics.plwRpx(150))
            .background(
                RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous)
                    .fill(Color.white)
                    .shadow(color: PLWTheme.plwCardShadow.opacity(0.45), radius: 6, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(plwIdentifier)
    }

    // MARK: - 指引图文

    private var plwGuideRow: some View {
        HStack(spacing: 11) {
            plwGuideCard(
                plwTitle: "打印指南",
                plwSubtitle: "如何连接打印机",
                plwIcon: "printer",
                plwColors: [Color(plwHex: 0x5568E8), Color(plwHex: 0x8A9BFF)],
                plwIdentifier: "home.guide.print"
            ) {
                plwModel.plwOpenGuide(.plwPrintGuide)
            }
            plwGuideCard(
                plwTitle: "导入指南",
                plwSubtitle: "从其他应用导入文件",
                plwIcon: "square.and.arrow.down",
                plwColors: [Color(plwHex: 0xFF8A3D), Color(plwHex: 0xFFB36B)],
                plwIdentifier: "home.guide.import"
            ) {
                plwModel.plwOpenGuide(.plwImportGuide)
            }
        }
    }

    private func plwGuideCard(
        plwTitle: String,
        plwSubtitle: String,
        plwIcon: String,
        plwColors: [Color],
        plwIdentifier: String,
        plwAction: @escaping () -> Void
    ) -> some View {
        Button(action: plwAction) {
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: plwColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: plwIcon)
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.25))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .padding(.trailing, 10)
                    .padding(.bottom, 6)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(plwTitle)
                            .font(PLWTheme.plwFont(30, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(plwSubtitle)
                            .font(PLWTheme.plwFont(21))
                            .foregroundStyle(Color.white.opacity(0.9))
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(12)
            }
            .frame(maxWidth: .infinity)
            .frame(height: PLWMetrics.plwRpx(200))
            .clipShape(RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(plwIdentifier)
    }

    private var plwFooterNote: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.seal")
                .font(.system(size: 13))
            Text("支持 AirPrint 无线打印与本地文件转换")
                .font(PLWTheme.plwFont(23))
        }
        .foregroundStyle(PLWTheme.plwTertiaryText)
        .frame(maxWidth: .infinity)
    }

    // MARK: - 弹层

    @ViewBuilder
    private func plwSheetView(_ plwSheet: PLWHomeSheet) -> some View {
        switch plwSheet {
        case .plwPhoto:
            PLWPhotoSheet(plwModel: plwModel, plwTitle: "照片打印")
        case .plwWrongTopic:
            PLWPhotoSheet(plwModel: plwModel, plwTitle: "错题打印")
        case .plwWeb:
            PLWWebSheet(plwModel: plwModel)
        }
    }
}
