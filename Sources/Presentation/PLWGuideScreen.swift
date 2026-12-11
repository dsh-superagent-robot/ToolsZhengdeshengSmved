// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

enum PLWGuideKind {
    case plwPrint
    case plwImport

    var plwTitle: String {
        switch self {
        case .plwPrint: "打印指引"
        case .plwImport: "如何从微信QQ等第三方应用导入"
        }
    }

    var plwSubtitle: String {
        switch self {
        case .plwPrint: "连接打印机并使用系统打印面板，几步完成打印。"
        case .plwImport: "从其他应用把文件交给本应用，自动进入转换流程。"
        }
    }

    var plwIcon: String {
        switch self {
        case .plwPrint: "printer.fill"
        case .plwImport: "square.and.arrow.down.fill"
        }
    }

    var plwSteps: [PLWGuideStep] {
        switch self {
        case .plwPrint:
            [
                PLWGuideStep(plwIcon: "wifi", plwTitle: "连接同一网络", plwDetail: "确认打印机支持 AirPrint，并让手机与打印机连接同一 Wi-Fi。"),
                PLWGuideStep(plwIcon: "photo.on.rectangle.angled", plwTitle: "选择要打印的内容", plwDetail: "在首页选择照片打印、错题打印或打印文件，也可以先完成一次文档转换。"),
                PLWGuideStep(plwIcon: "slider.horizontal.3", plwTitle: "调整打印选项", plwDetail: "在系统打印面板中选择打印机、份数、纸张与方向；输出类型为常规，双面为短边。"),
                PLWGuideStep(plwIcon: "printer", plwTitle: "开始打印", plwDetail: "点击打印，等待打印完成；如取消或失败，应用会给出对应提示。")
            ]
        case .plwImport:
            [
                PLWGuideStep(plwIcon: "square.and.arrow.up", plwTitle: "在来源应用中打开文件", plwDetail: "在微信、QQ 或系统文件中打开文件，点击“用其他应用打开”或分享。"),
                PLWGuideStep(plwIcon: "app.badge", plwTitle: "选择本应用", plwDetail: "在应用列表中选择“无线打印与扫描助手”，文件会交给本应用处理。"),
                PLWGuideStep(plwIcon: "arrow.triangle.2.circlepath", plwTitle: "自动转换", plwDetail: "应用回到前台后自动接收文件，并转换为 PDF 结果。"),
                PLWGuideStep(plwIcon: "tray.and.arrow.down", plwTitle: "预览与保存", plwDetail: "在转换结果页分享、打印或保存文件；保存后可在文件管理中查看。")
            ]
        }
    }
}

struct PLWGuideStep: Identifiable {
    let id = UUID()
    let plwIcon: String
    let plwTitle: String
    let plwDetail: String
}

struct PLWGuideScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    let plwKind: PLWGuideKind

    var body: some View {
        VStack(spacing: 0) {
            PLWTopBar(plwKind.plwTitle, plwOnBack: { plwModel.plwPopRoute() })
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    plwHeader
                    ForEach(Array(plwKind.plwSteps.enumerated()), id: \.element.id) { plwIndex, plwStep in
                        plwStepCard(plwIndex: plwIndex + 1, plwStep: plwStep)
                    }
                    Text("提示：实际打印效果由打印机与系统打印面板决定。")
                        .font(PLWTheme.plwFont(22))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 30)
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var plwHeader: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: plwKind == .plwPrint
                    ? [Color(plwHex: 0x5568E8), Color(plwHex: 0x8A9BFF)]
                    : [Color(plwHex: 0xFF8A3D), Color(plwHex: 0xFFB36B)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: plwKind.plwIcon)
                .font(.system(size: 64, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 18)
            VStack(alignment: .leading, spacing: 6) {
                Text(plwKind.plwTitle)
                    .font(PLWTheme.plwFont(34, weight: .semibold))
                    .foregroundStyle(.white)
                Text(plwKind.plwSubtitle)
                    .font(PLWTheme.plwFont(23))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
        }
        .frame(height: 132)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func plwStepCard(plwIndex: Int, plwStep: PLWGuideStep) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(PLWTheme.plwAccent.opacity(0.1))
                    .frame(width: 38, height: 38)
                Text("\(plwIndex)")
                    .font(PLWTheme.plwFont(28, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwAccent)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Image(systemName: plwStep.plwIcon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(PLWTheme.plwAccent)
                    Text(plwStep.plwTitle)
                        .font(PLWTheme.plwFont(28, weight: .semibold))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                }
                Text(plwStep.plwDetail)
                    .font(PLWTheme.plwFont(24))
                    .foregroundStyle(PLWTheme.plwSecondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
    }
}
