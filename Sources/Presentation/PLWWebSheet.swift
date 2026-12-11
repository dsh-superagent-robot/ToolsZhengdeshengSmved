// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWWebSheet: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @State private var plwURLText = ""
    @FocusState private var plwFocused: Bool

    private let plwExamples = ["https://", "www.", ".com"]

    var body: some View {
        PLWBottomSheet(
            plwTitle: "网页打印",
            plwOnCancel: {
                plwURLText = ""
                plwModel.plwHomeSheet = nil
            },
            plwContent: {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PLWTheme.plwInputBackground)
                    if plwURLText.isEmpty {
                        Text("请输入链接")
                            .font(PLWTheme.plwFont(28))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                            .padding(.horizontal, 12)
                            .padding(.top, 12)
                    }
                    TextEditor(text: $plwURLText)
                        .font(PLWTheme.plwFont(28))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .focused($plwFocused)
                        .accessibilityIdentifier("web.urlField")
                }
                .frame(height: PLWMetrics.plwRpx(308))

                HStack(spacing: 8) {
                    Text("示例：")
                        .font(PLWTheme.plwFont(24))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                    ForEach(plwExamples, id: \.self) { plwExample in
                        Button {
                            plwURLText += plwExample
                            plwFocused = true
                        } label: {
                            Text(plwExample)
                                .font(PLWTheme.plwFont(24))
                                .foregroundStyle(PLWTheme.plwAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(PLWTheme.plwAccent.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("web.example.\(plwExample)")
                    }
                    Spacer(minLength: 0)
                }

                Text("网页将通过本机渲染生成 PDF，并直接进入系统打印面板。")
                    .font(PLWTheme.plwFont(23))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
            }
            },
            plwFooter: {
            PLWPrimaryButton(plwTitle: "确定") {
                let plwTrimmed = plwURLText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !plwTrimmed.isEmpty else { return }
                guard PLWURLValidator.plwIsValid(plwTrimmed) else {
                    PLWToastCenter.shared.plwShow("请输入正确的网址")
                    return
                }
                plwFocused = false
                Task { await plwModel.plwSubmitWebPrint(plwRawURL: plwTrimmed) }
            }
            .accessibilityIdentifier("web.confirm")
            }
        )
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") {
                    plwFocused = false
                }
                .accessibilityIdentifier("web.keyboardDone")
            }
        }
    }
}
