// Architecture: ModelViewUpdate
// Layer: Presentation
import QuickLook
import SwiftUI
import UIKit

// MARK: - 顶部导航

struct PLWTopBar<Trailing: View>: View {
    let plwTitle: String
    let plwShowsBack: Bool
    let plwOnBack: (() -> Void)?
    private let plwTrailing: () -> Trailing

    init(
        _ plwTitle: String,
        plwShowsBack: Bool = true,
        plwOnBack: (() -> Void)? = nil,
        @ViewBuilder plwTrailing: @escaping () -> Trailing
    ) {
        self.plwTitle = plwTitle
        self.plwShowsBack = plwShowsBack
        self.plwOnBack = plwOnBack
        self.plwTrailing = plwTrailing
    }

    var body: some View {
        ZStack {
            Text(plwTitle)
                .font(PLWTheme.plwFont(38, weight: .medium))
                .foregroundStyle(PLWTheme.plwPrimaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .padding(.horizontal, 56)
            HStack(spacing: 4) {
                if plwShowsBack {
                    Button {
                        plwOnBack?()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(PLWTheme.plwPrimaryText)
                            .frame(width: 40, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("plw.back")
                }
                Spacer(minLength: 0)
                plwTrailing()
            }
            .padding(.horizontal, 6)
        }
        .frame(height: 44)
        .background(Color.white.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(PLWTheme.plwStroke.opacity(0.7))
                .frame(height: 0.5)
        }
    }
}

extension PLWTopBar where Trailing == EmptyView {
    init(_ plwTitle: String, plwShowsBack: Bool = true, plwOnBack: (() -> Void)? = nil) {
        self.init(plwTitle, plwShowsBack: plwShowsBack, plwOnBack: plwOnBack, plwTrailing: { EmptyView() })
    }
}

struct PLWIconButton: View {
    let plwSystemName: String
    let plwAccessibilityLabel: String
    var plwSize: CGFloat = 21
    let plwAction: () -> Void

    var body: some View {
        Button(action: plwAction) {
            Image(systemName: plwSystemName)
                .font(.system(size: plwSize, weight: .medium))
                .foregroundStyle(PLWTheme.plwPrimaryText)
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(plwAccessibilityLabel)
    }
}

// MARK: - 按钮与底栏

struct PLWPrimaryButton: View {
    let plwTitle: String
    var plwEnabled: Bool = true
    var plwGradient: Bool = false
    let plwAction: () -> Void

    var body: some View {
        Button {
            if plwEnabled { plwAction() }
        } label: {
            Text(plwTitle)
                .font(PLWTheme.plwFont(35, weight: .bold))
                .foregroundStyle(plwEnabled ? Color.white : Color.white.opacity(0.95))
                .frame(maxWidth: .infinity)
                .frame(height: PLWMetrics.plwRpx(92))
                .background(
                    RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous)
                        .fill(plwBackground)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("plw.primaryButton")
    }

    private var plwBackground: AnyShapeStyle {
        if !plwEnabled {
            return AnyShapeStyle(Color(plwHex: 0xCFCFDC))
        }
        if plwGradient {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Color(plwHex: 0x7484F3), PLWTheme.plwAccent],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        return AnyShapeStyle(PLWTheme.plwAccent)
    }
}

struct PLWBottomAction: Identifiable {
    let id: String
    let plwTitle: String
    let plwSystemImage: String
    let plwEnabled: Bool
    let plwAction: () -> Void
}

struct PLWBottomActionBar: View {
    let plwActions: [PLWBottomAction]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(plwActions) { plwAction in
                Button {
                    plwAction.plwAction()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: plwAction.plwSystemImage)
                            .font(.system(size: 23, weight: .regular))
                        Text(plwAction.plwTitle)
                            .font(PLWTheme.plwFont(23))
                    }
                    .foregroundStyle(plwAction.plwEnabled ? PLWTheme.plwPrimaryText : PLWTheme.plwDisabledText)
                    .frame(maxWidth: .infinity)
                    .frame(height: PLWMetrics.plwRpx(135))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("plw.bottom.\(plwAction.id)")
            }
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle().fill(PLWTheme.plwStroke).frame(height: 0.5)
        }
    }
}

// MARK: - 遮罩、提示与通知

@MainActor
final class PLWToastCenter: ObservableObject {
    static let shared = PLWToastCenter()
    @Published private(set) var plwMessage: String?
    private var plwTask: Task<Void, Never>?

    func plwShow(_ plwText: String, plwSeconds: Double = 2.0) {
        plwTask?.cancel()
        plwMessage = plwText
        plwTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(plwSeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.plwMessage = nil
        }
    }
}

struct PLWToastOverlay: View {
    @ObservedObject var plwCenter: PLWToastCenter

    var body: some View {
        VStack {
            Spacer()
            if let plwMessage = plwCenter.plwMessage {
                Text(plwMessage)
                    .font(PLWTheme.plwFont(30))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.black.opacity(0.78))
                    )
                    .padding(.horizontal, 40)
                    .padding(.bottom, 110)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: plwCenter.plwMessage)
        .allowsHitTesting(false)
    }
}

struct PLWLoadingOverlay: View {
    let plwText: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.22).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .tint(PLWTheme.plwAccent)
                    .scaleEffect(1.1)
                Text(plwText)
                    .font(PLWTheme.plwFont(28))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
            }
            .frame(width: 118, height: 100)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
            )
        }
        .accessibilityIdentifier("plw.loading")
    }
}

struct PLWNoticeBanner: View {
    let plwText: String

    var body: some View {
        Text(plwText)
            .font(PLWTheme.plwFont(36))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white)
            .overlay(alignment: .bottom) {
                Rectangle().fill(PLWTheme.plwStroke).frame(height: 0.5)
            }
    }
}

// MARK: - 卡片与空态

struct PLWCardBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(19), style: .continuous)
            .fill(
                LinearGradient(
                    colors: [Color(plwHex: 0xFDFDFF), Color(plwHex: 0xF2F3FB)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: PLWTheme.plwCardShadow, radius: PLWMetrics.plwRpx(29) / 2, x: 0, y: PLWMetrics.plwRpx(8))
    }
}

struct PLWEmptyState: View {
    let plwSystemImage: String
    let plwText: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: plwSystemImage)
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(PLWTheme.plwTertiaryText)
            Text(plwText)
                .font(PLWTheme.plwFont(28))
                .foregroundStyle(PLWTheme.plwTertiaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }
}

struct PLWCheckbox: View {
    let plwChecked: Bool

    var body: some View {
        Image(systemName: plwChecked ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 22, weight: .regular))
            .foregroundStyle(plwChecked ? PLWTheme.plwAccent : Color(plwHex: 0xC7CBD6))
    }
}

struct PLWFileTypeIcon: View {
    let plwType: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(plwColor.opacity(0.12))
            Image(systemName: plwSystemImage)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(plwColor)
        }
        .frame(width: 42, height: 48)
    }

    private var plwColor: Color {
        switch plwType {
        case "pdf": Color(plwHex: 0xE5524B)
        case "doc", "docx": Color(plwHex: 0x3B6FD4)
        case "xls", "xlsx": Color(plwHex: 0x2E9E61)
        default: PLWTheme.plwAccent
        }
    }

    private var plwSystemImage: String {
        switch plwType {
        case "pdf": "doc.richtext.fill"
        case "doc", "docx": "doc.text.fill"
        case "xls", "xlsx": "tablecells.fill"
        default: "doc.fill"
        }
    }
}

// MARK: - 图片

struct PLWPathImage: View {
    let plwPath: String
    var plwContentMode: ContentMode = .fit

    var body: some View {
        if let plwImage = UIImage(contentsOfFile: plwPath) {
            Image(uiImage: plwImage)
                .resizable()
                .aspectRatio(contentMode: plwContentMode)
        } else {
            ZStack {
                Color(plwHex: 0xEFEFF4)
                Image(systemName: "photo")
                    .font(.system(size: 26))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
            }
        }
    }
}

// MARK: - 系统预览

struct PLWQuickLookController: UIViewControllerRepresentable {
    let plwURLs: [URL]
    let plwInitialIndex: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(plwURLs: plwURLs)
    }

    func makeUIViewController(context: Context) -> QLPreviewController {
        let plwController = QLPreviewController()
        plwController.dataSource = context.coordinator
        plwController.currentPreviewItemIndex = min(max(plwInitialIndex, 0), max(plwURLs.count - 1, 0))
        return plwController
    }

    func updateUIViewController(_ plwController: QLPreviewController, context: Context) {}

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let plwURLs: [URL]

        init(plwURLs: [URL]) {
            self.plwURLs = plwURLs
        }

        func numberOfPreviewItems(in plwController: QLPreviewController) -> Int {
            plwURLs.count
        }

        func previewController(_ plwController: QLPreviewController, previewItemAt plwIndex: Int) -> QLPreviewItem {
            plwURLs[plwIndex] as NSURL
        }
    }
}

// MARK: - 底部弹层

struct PLWBottomSheet<Content: View, Footer: View>: View {
    let plwTitle: String
    let plwOnCancel: () -> Void
    private let plwContent: () -> Content
    private let plwFooter: () -> Footer

    init(
        plwTitle: String,
        plwOnCancel: @escaping () -> Void,
        @ViewBuilder plwContent: @escaping () -> Content,
        @ViewBuilder plwFooter: @escaping () -> Footer
    ) {
        self.plwTitle = plwTitle
        self.plwOnCancel = plwOnCancel
        self.plwContent = plwContent
        self.plwFooter = plwFooter
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .accessibilityIdentifier("plw.sheet.backdrop")
            VStack(spacing: 0) {
                ZStack {
                    Text(plwTitle)
                        .font(PLWTheme.plwFont(36, weight: .medium))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                    HStack {
                        Button(action: plwOnCancel) {
                            Text("取消")
                                .font(PLWTheme.plwFont(30))
                                .foregroundStyle(PLWTheme.plwAccent)
                                .frame(height: 52)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("plw.sheet.cancel")
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                }
                .frame(height: 52)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(PLWTheme.plwStroke).frame(height: 0.5)
                }

                ScrollView {
                    plwContent()
                        .padding(.horizontal, PLWMetrics.plwRpx(45))
                        .padding(.top, 16)
                        .padding(.bottom, 16)
                }
                .frame(maxHeight: .infinity)

                VStack(spacing: 0) {
                    plwFooter()
                }
                .padding(.horizontal, 24)
                .padding(.top, 4)
                .padding(.bottom, max(PLWMetrics.plwBottomSafeArea, 12))
                .background(Color.white)
            }
            .frame(height: PLWMetrics.plwSheetHeight)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .ignoresSafeArea(edges: .bottom)
        }
        .ignoresSafeArea(edges: .bottom)
        .transition(.move(edge: .bottom))
    }
}
