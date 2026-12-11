// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWEditorScreen: View {
    let plwRecord: PLWRecord
    let plwOnSave: (String) async -> Bool

    @Environment(\.dismiss) private var plwDismiss
    @State private var plwName: String
    @State private var plwSaving = false

    init(plwRecord: PLWRecord, plwOnSave: @escaping (String) async -> Bool) {
        self.plwRecord = plwRecord
        self.plwOnSave = plwOnSave
        _plwName = State(initialValue: plwRecord.displayName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("重命名")
                .font(PLWTheme.plwFont(36, weight: .medium))
                .foregroundStyle(PLWTheme.plwPrimaryText)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 8)

            ZStack(alignment: .trailing) {
                TextField("请输入", text: $plwName)
                    .font(PLWTheme.plwFont(28))
                    .padding(.leading, 12)
                    .padding(.trailing, 34)
                    .frame(height: 44)
                    .disabled(plwSaving)
                    .accessibilityIdentifier("rename.field")
                if !plwName.isEmpty && !plwSaving {
                    Button {
                        plwName = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                            .frame(width: 34, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rename.clear")
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(PLWTheme.plwInputBackground)
            )

            HStack(spacing: 12) {
                Button("取消") { plwDismiss() }
                    .font(PLWTheme.plwFont(28))
                    .foregroundStyle(PLWTheme.plwSecondaryAccent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(PLWTheme.plwPageBackground)
                    )
                    .accessibilityIdentifier("rename.cancel")

                Button {
                    plwSubmit()
                } label: {
                    Text("确认")
                        .font(PLWTheme.plwFont(28, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(plwCanSubmit ? PLWTheme.plwAccent : Color(plwHex: 0xCFCFDC))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!plwCanSubmit || plwSaving)
                .accessibilityIdentifier("rename.confirm")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .background(Color.white.ignoresSafeArea())
    }

    private var plwCanSubmit: Bool {
        !plwName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func plwSubmit() {
        guard plwCanSubmit, !plwSaving else { return }
        plwSaving = true
        Task {
            let plwSuccess = await plwOnSave(plwName)
            plwSaving = false
            if plwSuccess {
                plwDismiss()
            }
        }
    }
}
