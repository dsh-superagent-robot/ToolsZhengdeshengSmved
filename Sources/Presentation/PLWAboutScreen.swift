// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWAboutScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel

    private var plwVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar("关于我们", plwOnBack: { plwModel.plwPopRoute() })
            VStack(spacing: 14) {
                Image("BrandIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: Color.black.opacity(0.1), radius: 12, x: 0, y: 6)
                    .padding(.top, 40)
                Text("无线打印与扫描助手")
                    .font(PLWTheme.plwFont(36, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                Text("版本: \(plwVersion)")
                    .font(PLWTheme.plwFont(26))
                    .foregroundStyle(PLWTheme.plwSecondaryText)
                    .accessibilityIdentifier("about.version")
                Text("把手机中的图片、文档与网页便捷地打印或转换为 PDF。")
                    .font(PLWTheme.plwFont(23))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 4)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
