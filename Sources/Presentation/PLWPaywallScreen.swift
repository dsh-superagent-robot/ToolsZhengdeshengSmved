// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWPaywallScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    let plwRequest: PLWPaywallRequest
    @ObservedObject private var plwStore: PLWSubscriptionStore
    @State private var plwAgreementPath: [PLWAgreementKind] = []
    @State private var plwPurchasing = false
    @State private var plwRestoring = false

    init(plwModel: PLWWorkspaceModel, plwRequest: PLWPaywallRequest) {
        self.plwModel = plwModel
        self.plwRequest = plwRequest
        _plwStore = ObservedObject(wrappedValue: plwModel.plwSubscription)
    }

    private var plwAvailableHeight: CGFloat {
        PLWMetrics.plwScreenHeight * 0.6
    }

    private var plwWeeklyPlan: PLWSubscriptionPlan {
        plwStore.plwWeeklyPlan
    }

    private var plwPriceText: String {
        plwStore.plwDisplayPrice(for: plwWeeklyPlan)
    }

    private var plwBusy: Bool {
        plwPurchasing || plwRestoring
    }

    var body: some View {
        NavigationStack(path: $plwAgreementPath) {
            ZStack {
                plwBackground
                VStack(spacing: 0) {
                    plwTopRow
                    plwBenefits
                    Spacer(minLength: 0)
                    plwBottomCard
                }
                if plwBusy {
                    PLWLoadingOverlay(plwText: "加载")
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PLWAgreementKind.self) { plwKind in
                PLWAgreementScreen(plwKind: plwKind)
            }
            .task { await plwStore.plwPrepare() }
        }
    }

    private var plwBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(plwHex: 0x18205A),
                    Color(plwHex: 0x3948A8),
                    Color(plwHex: 0x7A5BD6)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 300, height: 300)
                .offset(x: 140, y: -220)
            Circle()
                .fill(Color.white.opacity(0.05))
                .frame(width: 220, height: 220)
                .offset(x: -150, y: -60)
        }
        .ignoresSafeArea()
    }

    private var plwTopRow: some View {
        HStack {
            Button("恢复购买") {
                plwRestore()
            }
            .font(PLWTheme.plwFont(24, weight: .medium))
            .foregroundStyle(.white)
            .disabled(plwBusy)
            .accessibilityIdentifier("paywall.restore")

            Spacer()

            Button {
                guard !plwBusy else { return }
                Task { await plwModel.plwClosePaywall(plwRequest) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white.opacity(0.16)))
            }
            .buttonStyle(.plain)
            .disabled(plwBusy)
            .accessibilityIdentifier("paywall.close")
            .accessibilityLabel("关闭")
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var plwBenefits: some View {
        VStack(spacing: plwAvailableHeight * 0.02) {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
                spacing: plwAvailableHeight * 0.02
            ) {
                ForEach(Self.plwFirstBenefits, id: \.1) { plwBenefit in
                    plwBenefitItem(plwIcon: plwBenefit.0, plwTitle: plwBenefit.1)
                }
            }
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
                spacing: plwAvailableHeight * 0.02
            ) {
                ForEach(Self.plwSecondBenefits, id: \.1) { plwBenefit in
                    plwBenefitItem(plwIcon: plwBenefit.0, plwTitle: plwBenefit.1)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, plwAvailableHeight * 0.02)
        .accessibilityIdentifier("paywall.benefits")
    }

    private func plwBenefitItem(plwIcon: String, plwTitle: String) -> some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.13))
                Image(systemName: plwIcon)
                    .font(.system(size: plwAvailableHeight * 0.1 * 0.42, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: plwAvailableHeight * 0.1, height: plwAvailableHeight * 0.1)
            Text(plwTitle)
                .font(PLWTheme.plwFont(22, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.95))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var plwBottomCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            (Text("前三天免费试用后按 ")
                + Text("\(plwPriceText)/周").fontWeight(.bold).foregroundColor(.black)
                + Text(" 自动续期，可随时取消。"))
                .font(PLWTheme.plwFont(27))
                .foregroundColor(Color(plwHex: 0x616161))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, plwAvailableHeight * 0.03)
                .accessibilityIdentifier("paywall.title")

            PLWPrimaryButton(plwTitle: "同意并继续") {
                plwPurchase()
            }
            .disabled(plwBusy)
            .padding(.horizontal, PLWMetrics.plwRpx(38))
            .padding(.top, plwAvailableHeight * 0.01)
            .accessibilityIdentifier("paywall.purchase")

            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Button("隐私政策") { plwAgreementPath.append(.plwPrivacy) }
                        .accessibilityIdentifier("paywall.privacy")
                    Text("与")
                    Button("使用条款") { plwAgreementPath.append(.plwTerms) }
                        .accessibilityIdentifier("paywall.terms")
                }
                Text("继续即代表接受")
            }
            .font(PLWTheme.plwFont(23))
            .foregroundStyle(Color(plwHex: 0x616161))
            .frame(maxWidth: .infinity)
            .padding(.top, plwAvailableHeight * 0.01)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, max(PLWMetrics.plwBottomSafeArea, 14))
        .background(Color.white)
        .clipShape(PLWTopRoundedRectangle(radius: 18))
    }

    private func plwPurchase() {
        guard !plwBusy else { return }
        plwPurchasing = true
        Task {
            do {
                let plwOrderId = try await plwStore.plwPurchase(plwProductID: plwWeeklyPlan.plwProductID)
                await plwModel.plwFinishPaywallPurchase(plwRequest, plwOrderId: plwOrderId)
            } catch {
                plwPurchasing = false
                if let plwSubscriptionError = error as? PLWSubscriptionError,
                   case .plwCanceled = plwSubscriptionError {
                    PLWToastCenter.shared.plwShow("已取消购买")
                } else {
                    PLWToastCenter.shared.plwShow("订阅失败")
                }
            }
        }
    }

    private func plwRestore() {
        guard !plwBusy else { return }
        plwRestoring = true
        Task {
            do {
                let plwOrderId = try await plwStore.plwRestore()
                await plwModel.plwFinishPaywallRestore(plwRequest, plwOrderId: plwOrderId)
            } catch {
                plwRestoring = false
                PLWToastCenter.shared.plwShow("恢复订阅失败")
            }
        }
    }

    private static let plwFirstBenefits: [(String, String)] = [
        ("printer", "手机打印"),
        ("infinity", "不限次数"),
        ("photo", "图片转换"),
        ("doc.richtext", "PDF转换"),
        ("globe", "网页打印"),
        ("square.and.arrow.up", "文件共享"),
        ("arrow.triangle.2.circlepath", "文件转换"),
        ("folder", "文件管理")
    ]

    private static let plwSecondBenefits: [(String, String)] = [
        ("wifi", "无线打印"),
        ("hand.thumbsup", "使用简便"),
        ("bolt", "提高效率"),
        ("gauge", "处理高效")
    ]
}

struct PLWTopRoundedRectangle: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var plwPath = Path()
        plwPath.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        plwPath.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        plwPath.addQuadCurve(
            to: CGPoint(x: rect.minX + radius, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        plwPath.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        plwPath.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + radius),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        plwPath.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        plwPath.closeSubpath()
        return plwPath
    }
}
