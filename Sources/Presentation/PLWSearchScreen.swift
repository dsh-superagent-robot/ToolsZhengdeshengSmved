// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWSearchScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @State private var plwQuery = ""

    private var plwRecords: [PLWRecord] {
        let plwAll = plwModel.plwSnapshot.plwRecords
        let plwTrimmed = plwQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !plwTrimmed.isEmpty else { return plwAll }
        return plwAll.filter { $0.displayName.localizedCaseInsensitiveContains(plwTrimmed) }
    }

    var body: some View {
        VStack(spacing: 0) {
            plwSearchBar
            ScrollView(showsIndicators: false) {
                if plwRecords.isEmpty {
                    PLWEmptyState(
                        plwSystemImage: "magnifyingglass",
                        plwText: plwQuery.isEmpty ? "暂无保存记录" : "没有匹配的文件"
                    )
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(plwRecords.enumerated()), id: \.element.id) { plwIndex, plwRecord in
                            PLWFileRow(
                                plwRecord: plwRecord,
                                plwSelecting: false,
                                plwChecked: false,
                                plwIdentifier: "search.row.\(plwIndex)"
                            ) {
                                plwModel.plwOpenRecord(plwRecord)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
            }
        }
        .background(PLWTheme.plwPageBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var plwSearchBar: some View {
        HStack(spacing: 8) {
            Button {
                plwModel.plwPopRoute()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("search.back")

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(PLWTheme.plwTertiaryText)
                TextField("搜索", text: $plwQuery)
                    .font(PLWTheme.plwFont(28))
                    .foregroundStyle(PLWTheme.plwPrimaryText)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .accessibilityIdentifier("search.field")
                if !plwQuery.isEmpty {
                    Button {
                        plwQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("search.clear")
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(PLWTheme.plwStroke, lineWidth: 0.5)
            )
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .background(Color.white.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Rectangle().fill(PLWTheme.plwStroke).frame(height: 0.5)
        }
    }
}
