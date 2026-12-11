// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI
import UIKit

struct PLWSettingsScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @State private var plwShowsClearConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar("设置", plwOnBack: { plwModel.plwPopRoute() })
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    plwPromoBanner
                    plwMenuGroup(rows: [
                        plwMenuRow(plwIcon: "square.and.arrow.up", plwTitle: "分享应用", plwIdentifier: "settings.shareApp") {
                            Task { await plwModel.plwShareApp() }
                        },
                        plwMenuRow(plwIcon: "trash", plwTitle: "清理缓存", plwIdentifier: "settings.clearCache") {
                            plwShowsClearConfirm = true
                        }
                    ])
                    plwMenuGroup(rows: [
                        plwMenuRow(plwIcon: "printer", plwTitle: "打印指引", plwIdentifier: "settings.printGuide") {
                            plwModel.plwOpenPrintGuideFromSettings()
                        },
                        plwMenuRow(plwIcon: "hand.raised", plwTitle: "隐私政策", plwIdentifier: "settings.privacy") {
                            plwModel.plwOpenAgreement(.plwPrivacy)
                        },
                        plwMenuRow(plwIcon: "info.circle", plwTitle: "关于我们", plwIdentifier: "settings.about") {
                            plwModel.plwOpenAbout()
                        }
                    ])
                    Text("无线打印与扫描助手")
                        .font(PLWTheme.plwFont(22))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 30)
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .alert("提示", isPresented: $plwShowsClearConfirm) {
            Button("取消", role: .cancel) {}
            Button("确定") { plwModel.plwClearCache() }
        } message: {
            Text("确定清理缓存吗?")
        }
    }

    private var plwPromoBanner: some View {
        Button {
            plwModel.plwOpenSubscriptionCenter()
        } label: {
            HStack(spacing: 14) {
                Image("BrandIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("会员中心")
                        .font(PLWTheme.plwFont(32, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("解锁全部打印与转换功能")
                        .font(PLWTheme.plwFont(23))
                        .foregroundStyle(Color.white.opacity(0.9))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .frame(height: 92)
            .background(
                LinearGradient(
                    colors: [Color(plwHex: 0x5568E8), Color(plwHex: 0x8A6BE8)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("settings.subscription")
    }

    private func plwMenuGroup(rows: [AnyView]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { plwIndex, plwRow in
                plwRow
                if plwIndex < rows.count - 1 {
                    Rectangle()
                        .fill(PLWTheme.plwStroke)
                        .frame(height: 0.5)
                        .padding(.leading, 52)
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
    }

    private func plwMenuRow(
        plwIcon: String,
        plwTitle: String,
        plwIdentifier: String,
        plwAction: @escaping () -> Void
    ) -> AnyView {
        AnyView(
            Button(action: plwAction) {
                HStack(spacing: 12) {
                    Image(systemName: plwIcon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(PLWTheme.plwAccent)
                        .frame(width: 30)
                    Text(plwTitle)
                        .font(PLWTheme.plwFont(28))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                }
                .padding(.horizontal, 14)
                .frame(height: 54)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(plwIdentifier)
        )
    }
}
