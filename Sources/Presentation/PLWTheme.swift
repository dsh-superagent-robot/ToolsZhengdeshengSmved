// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI
import UIKit

enum PLWMetrics {
    nonisolated static var plwScreenWidth: CGFloat {
        UIScreen.main.bounds.width
    }

    nonisolated static var plwScreenHeight: CGFloat {
        UIScreen.main.bounds.height
    }

    @MainActor
    static var plwStatusBarHeight: CGFloat {
        let plwScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return plwScene?.statusBarManager?.statusBarFrame.height ?? 44
    }

    @MainActor
    static var plwBottomSafeArea: CGFloat {
        let plwScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return plwScene?.windows.first(where: \.isKeyWindow)?.safeAreaInsets.bottom ?? 34
    }

    nonisolated static func plwRpx(_ plwValue: CGFloat) -> CGFloat {
        plwValue * plwScreenWidth / 750
    }

    /// 弹层高度：可用屏高（不含状态栏）按 rpx 口径换算后的实际点值。
    @MainActor
    static var plwSheetHeight: CGFloat {
        plwScreenHeight - plwStatusBarHeight
    }
}

enum PLWTheme {
    static let plwPrimaryText = Color(plwHex: 0x1E2975)
    static let plwAccent = Color(plwHex: 0x5568E8)
    static let plwSecondaryAccent = Color(plwHex: 0x5467E7)
    static let plwPromo = Color(plwHex: 0xFF6148)
    static let plwPageBackground = Color(plwHex: 0xF4F6F8)
    static let plwSheetBackground = Color(plwHex: 0xF4F6F9)
    static let plwCard = Color.white
    static let plwDisabledText = Color(plwHex: 0xAEB2CE)
    static let plwStroke = Color(plwHex: 0xE7EAED)
    static let plwSecondaryText = Color(plwHex: 0x5E5E5E)
    static let plwTertiaryText = Color(plwHex: 0xA9A9A9)
    static let plwInputBackground = Color(plwHex: 0xEEEEF0)

    static func plwFont(_ plwRpx: CGFloat, weight plwWeight: Font.Weight = .regular) -> Font {
        let plwSize = PLWMetrics.plwRpx(plwRpx)
        switch plwWeight {
        case .semibold, .bold, .heavy:
            return .custom("PingFangSC-Semibold", size: plwSize)
        case .medium:
            return .custom("PingFangSC-Medium", size: plwSize)
        default:
            return .custom("PingFangSC-Regular", size: plwSize)
        }
    }

    static var plwCardShadow: Color { Color(plwHex: 0xB9C4CB).opacity(0.3) }
}

extension Color {
    init(plwHex plwHexValue: UInt32, plwAlpha: Double = 1.0) {
        let plwRed = Double((plwHexValue >> 16) & 0xFF) / 255.0
        let plwGreen = Double((plwHexValue >> 8) & 0xFF) / 255.0
        let plwBlue = Double(plwHexValue & 0xFF) / 255.0
        self.init(.sRGB, red: plwRed, green: plwGreen, blue: plwBlue, opacity: plwAlpha)
    }
}

extension UIColor {
    convenience init(plwHex plwHexValue: UInt32, plwAlpha: CGFloat = 1.0) {
        let plwRed = CGFloat((plwHexValue >> 16) & 0xFF) / 255.0
        let plwGreen = CGFloat((plwHexValue >> 8) & 0xFF) / 255.0
        let plwBlue = CGFloat(plwHexValue & 0xFF) / 255.0
        self.init(red: plwRed, green: plwGreen, blue: plwBlue, alpha: plwAlpha)
    }
}
