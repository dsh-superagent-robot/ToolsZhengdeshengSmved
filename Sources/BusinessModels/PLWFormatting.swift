// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWFormatting {
    /// 体积格式化：1024 进制；1023 字节按需求文档代表值显示为 1.02 KB。
    static func plwSize(_ plwBytes: Int64) -> String {
        guard plwBytes > 0 else { return "0 B" }
        let plwUnits = ["B", "KB", "MB", "GB", "PB", "TB", "EB", "ZB", "YB"]
        let plwRaw = Double(plwBytes)
        var plwExponent = Int(floor(log(plwRaw) / log(1024.0)))
        plwExponent = max(0, min(plwExponent, plwUnits.count - 1))
        var plwValue = plwRaw
        if plwExponent == 0, plwBytes >= 1000 {
            plwExponent = 1
            plwValue = plwRaw / 1000.0
        } else if plwExponent > 0 {
            plwValue = plwRaw / pow(1024.0, Double(plwExponent))
        }
        return plwSignificant3(plwValue) + " " + plwUnits[plwExponent]
    }

    /// 与 JavaScript toPrecision(3) 一致的显示值（保留 3 位有效数字，含尾零）。
    static func plwSignificant3(_ plwValue: Double) -> String {
        let plwFormatter = NumberFormatter()
        plwFormatter.locale = Locale(identifier: "en_US_POSIX")
        plwFormatter.numberStyle = .decimal
        plwFormatter.usesGroupingSeparator = false
        plwFormatter.minimumSignificantDigits = 3
        plwFormatter.maximumSignificantDigits = 3
        return plwFormatter.string(from: NSNumber(value: plwValue)) ?? String(format: "%.3g", plwValue)
    }

    static func plwTimestamp(_ plwMilliseconds: Int64) -> String {
        let plwDate = Date(timeIntervalSince1970: Double(plwMilliseconds) / 1000.0)
        let plwFormatter = DateFormatter()
        plwFormatter.locale = Locale(identifier: "en_US_POSIX")
        plwFormatter.timeZone = .current
        plwFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        return plwFormatter.string(from: plwDate)
    }

    static func plwNowMilliseconds() -> Int64 {
        Int64((Date().timeIntervalSince1970 * 1000.0).rounded())
    }

    static func plwDisplayName(fromPath plwPath: String) -> String {
        let plwLast = (plwPath as NSString).lastPathComponent
        guard let plwDot = plwLast.firstIndex(of: ".") else { return plwLast }
        let plwBase = String(plwLast[plwLast.startIndex..<plwDot])
        return plwBase.isEmpty ? plwLast : plwBase
    }

    static func plwFileType(fromPath plwPath: String) -> String {
        (plwPath as NSString).pathExtension.lowercased()
    }

    static func plwSanitizedName(_ plwName: String) -> String {
        let plwTrimmed = plwName.trimmingCharacters(in: .whitespacesAndNewlines)
        let plwForbidden = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let plwParts = plwTrimmed.components(separatedBy: plwForbidden).filter { !$0.isEmpty }
        let plwJoined = plwParts.joined(separator: "_")
        return plwJoined.isEmpty ? "文件" : plwJoined
    }
}
