// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWSplashScreen: View {
    var body: some View {
        ZStack {
            PLWTheme.plwPageBackground.ignoresSafeArea()
            VStack(spacing: 18) {
                Image("BrandIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 116, height: 116)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 8)
                Text("无线打印与扫描助手")
                    .font(PLWTheme.plwFont(38, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                Text("打印 · 转换 · 文件管理")
                    .font(PLWTheme.plwFont(26))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
            }
        }
        .accessibilityIdentifier("plw.splash")
    }
}
