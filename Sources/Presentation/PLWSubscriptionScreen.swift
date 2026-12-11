// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWSubscriptionScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @ObservedObject private var plwStore: PLWSubscriptionStore
    @State private var plwSelectedIndex = 0

    init(plwModel: PLWWorkspaceModel) {
        self.plwModel = plwModel
        _plwStore = ObservedObject(wrappedValue: plwModel.plwSubscription)
    }

    private var plwSelectedPlan: PLWSubscriptionPlan {
        plwStore.plwPlans[min(plwSelectedIndex, plwStore.plwPlans.count - 1)]
    }

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar("订阅中心", plwOnBack: { plwModel.plwPopRoute() })
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    plwHeaderIllustration
                    plwPlanCards
                    plwRenewalDeclaration
                    PLWPrimaryButton(plwTitle: "继续") {
                        Task { await plwModel.plwPurchasePlan(plwSelectedPlan) }
                    }
                    .accessibilityIdentifier("subscription.continue")
                    plwAgreementRow
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 26)
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await plwStore.plwPrepare() }
    }

    private var plwHeaderIllustration: some View {
        ZStack {
            LinearGradient(
                colors: [Color(plwHex: 0x5568E8), Color(plwHex: 0x8A6BE8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            HStack(spacing: 14) {
                Image(systemName: "printer.fill")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.95))
                VStack(alignment: .leading, spacing: 5) {
                    Text("无线打印会员")
                        .font(PLWTheme.plwFont(34, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("打印、转换与文件管理，一次解锁")
                        .font(PLWTheme.plwFont(23))
                        .foregroundStyle(Color.white.opacity(0.9))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
        }
        .frame(height: 96)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("subscription.illustration")
    }

    private var plwPlanCards: some View {
        HStack(spacing: 10) {
            ForEach(Array(plwStore.plwPlans.enumerated()), id: \.element.id) { plwIndex, plwPlan in
                Button {
                    plwSelectedIndex = plwIndex
                } label: {
                    plwPlanCard(plwPlan, plwSelected: plwSelectedIndex == plwIndex)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("subscription.plan.\(plwPlan.id)")
            }
        }
    }

    private func plwPlanCard(_ plwPlan: PLWSubscriptionPlan, plwSelected: Bool) -> some View {
        VStack(spacing: 6) {
            Text(plwPlan.plwTitle)
                .font(PLWTheme.plwFont(27, weight: .medium))
                .foregroundStyle(.black)
            Text(plwStore.plwDisplayPrice(for: plwPlan) + plwPlan.plwPeriodSuffix)
                .font(PLWTheme.plwFont(38, weight: .bold))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let plwTrial = plwPlan.plwTrialText {
                Text(plwTrial)
                    .font(PLWTheme.plwFont(22))
                    .foregroundStyle(PLWTheme.plwSecondaryText)
            } else {
                Text("无免费试用")
                    .font(PLWTheme.plwFont(22))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: PLWMetrics.plwRpx(260))
        .background(
            RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(26), style: .continuous)
                .fill(PLWTheme.plwSheetBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: PLWMetrics.plwRpx(26), style: .continuous)
                .stroke(plwSelected ? PLWTheme.plwPromo : PLWTheme.plwStroke, lineWidth: 2)
        )
        .overlay(alignment: .topTrailing) {
            if plwPlan.plwIsPopular {
                Text("热销")
                    .font(PLWTheme.plwFont(26, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: PLWMetrics.plwRpx(120), height: PLWMetrics.plwRpx(40))
                    .background(PLWTheme.plwPromo)
                    .clipShape(PLWTopRightRoundedCorner(radius: PLWMetrics.plwRpx(20)))
            }
        }
        .contentShape(Rectangle())
    }

    private var plwRenewalDeclaration: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("自动续费服务声明")
                .font(PLWTheme.plwFont(31, weight: .medium))
                .foregroundStyle(.black)
            Text("付款：用户确认购买并付款后，费用将计入您的 Apple ID 账户。")
            Text("取消续订：如需取消续订，请在当前订阅周期到期前 24 小时以前，手动在 App Store 的 Apple ID 设置中关闭自动续费。到期前 24 小时内取消，将会收取订阅费用。")
            Text("续费：Apple ID 账户会在到期前 24 小时内扣费，扣费成功后订阅周期顺延一个订阅周期。")
        }
        .font(PLWTheme.plwFont(23))
        .foregroundStyle(PLWTheme.plwSecondaryText)
        .lineSpacing(4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
        )
        .accessibilityIdentifier("subscription.renewal")
    }

    private var plwAgreementRow: some View {
        HStack {
            Button("隐私政策") { plwModel.plwOpenAgreement(.plwPrivacy) }
                .accessibilityIdentifier("subscription.privacy")
            Spacer()
            Button("恢复购买") {
                Task { await plwModel.plwRestorePurchaseFromCenter() }
            }
            .accessibilityIdentifier("subscription.restore")
            Spacer()
            Button("使用条款") { plwModel.plwOpenAgreement(.plwTerms) }
                .accessibilityIdentifier("subscription.terms")
        }
        .font(PLWTheme.plwFont(23))
        .foregroundStyle(PLWTheme.plwTertiaryText)
        .padding(.horizontal, 8)
    }
}

struct PLWTopRightRoundedCorner: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var plwPath = Path()
        plwPath.move(to: CGPoint(x: rect.minX, y: rect.minY))
        plwPath.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        plwPath.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + radius),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        plwPath.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        plwPath.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        plwPath.closeSubpath()
        return plwPath
    }
}
