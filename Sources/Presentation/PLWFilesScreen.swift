// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI

struct PLWFilesScreen: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @State private var plwSelecting = false
    @State private var plwSelectedIDs: Set<UUID> = []
    @State private var plwRenameTarget: PLWRecord?
    @State private var plwDeleteConfirmation = false

    private var plwRecords: [PLWRecord] {
        plwModel.plwSnapshot.plwRecords
    }

    private var plwSelectedRecords: [PLWRecord] {
        plwRecords.filter { plwSelectedIDs.contains($0.id) }
    }

    private var plwAllSelected: Bool {
        !plwRecords.isEmpty && plwSelectedIDs.count == plwRecords.count
    }

    var body: some View {
        VStack(spacing: 0) {
            plwTopBar
            ScrollView(showsIndicators: false) {
                if plwRecords.isEmpty {
                    PLWEmptyState(plwSystemImage: "folder", plwText: "暂无保存记录")
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(plwRecords.enumerated()), id: \.element.id) { plwIndex, plwRecord in
                            PLWFileRow(
                                plwRecord: plwRecord,
                                plwSelecting: plwSelecting,
                                plwChecked: plwSelectedIDs.contains(plwRecord.id),
                                plwIdentifier: "files.row.\(plwIndex)"
                            ) {
                                plwTapRecord(plwRecord)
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
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if plwSelecting {
                plwBottomBar
            }
        }
        .sheet(item: $plwRenameTarget) { plwRecord in
            PLWEditorScreen(plwRecord: plwRecord) { plwNewName in
                await plwModel.plwRenameRecord(plwRecord, plwNewName: plwNewName)
            }
            .presentationDetents([.height(238)])
            .presentationDragIndicator(.visible)
        }
        .alert("提示", isPresented: $plwDeleteConfirmation) {
            Button("取消", role: .cancel) {}
            Button("确定", role: .destructive) {
                Task { await plwPerformDelete() }
            }
        } message: {
            Text("您确定要删除文件吗？")
        }
    }

    private var plwTopBar: some View {
        Group {
            if plwSelecting {
                ZStack {
                    Text("请选择文件")
                        .font(PLWTheme.plwFont(38, weight: .medium))
                        .foregroundStyle(PLWTheme.plwPrimaryText)
                    HStack {
                        Button("取消") {
                            plwSelecting = false
                            plwSelectedIDs.removeAll()
                        }
                        .font(PLWTheme.plwFont(30))
                        .foregroundStyle(PLWTheme.plwAccent)
                        .accessibilityIdentifier("files.cancelSelection")
                        Spacer()
                        Button(plwAllSelected ? "取消全选" : "全选") {
                            if plwAllSelected {
                                plwSelectedIDs.removeAll()
                            } else {
                                plwSelectedIDs = Set(plwRecords.map(\.id))
                            }
                        }
                        .font(PLWTheme.plwFont(28))
                        .foregroundStyle(PLWTheme.plwAccent)
                        .accessibilityIdentifier("files.selectAll")
                    }
                    .padding(.horizontal, 12)
                }
                .frame(height: 44)
                .background(Color.white.ignoresSafeArea(edges: .top))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(PLWTheme.plwStroke).frame(height: 0.5)
                }
            } else {
                PLWTopBar("文件管理", plwOnBack: { plwModel.plwPopRoute() }) {
                    HStack(spacing: 0) {
                        PLWIconButton(
                            plwSystemName: "magnifyingglass",
                            plwAccessibilityLabel: "搜索",
                            plwAction: { plwModel.plwOpenSearch() }
                        )
                        .accessibilityIdentifier("files.search")
                        PLWIconButton(
                            plwSystemName: "checklist",
                            plwAccessibilityLabel: "管理",
                            plwAction: { plwSelecting = true }
                        )
                        .accessibilityIdentifier("files.manage")
                    }
                }
            }
        }
    }

    private var plwBottomBar: some View {
        let plwSelectedCount = plwSelectedRecords.count
        let plwCanPrint = plwSelectedCount == 1
        let plwCanRename = plwSelectedCount == 1
        let plwCanShare = plwSelectedCount >= 1
        let plwCanDelete = plwSelectedCount >= 1
        let plwBatch = plwSelectedCount > 1
        return PLWBottomActionBar(plwActions: [
            PLWBottomAction(
                id: "share",
                plwTitle: "分享文件",
                plwSystemImage: "square.and.arrow.up",
                plwEnabled: plwCanShare,
                plwAction: {
                    guard plwCanShare else {
                        PLWToastCenter.shared.plwShow("请先选择文件")
                        return
                    }
                    let plwPaths = plwSelectedRecords.map(\.mainFilePath)
                    Task { await plwModel.plwSharePaths(plwPaths, plwDebounce: true) }
                }
            ),
            PLWBottomAction(
                id: "print",
                plwTitle: "打印",
                plwSystemImage: plwBatch ? "printer.fill" : "printer",
                plwEnabled: plwCanPrint,
                plwAction: {
                    guard plwCanPrint, let plwRecord = plwSelectedRecords.first else {
                        PLWToastCenter.shared.plwShow("请选择 1 个文件")
                        return
                    }
                    Task {
                        await plwModel.plwPrintPaths(
                            [plwRecord.printableFilePath],
                            plwJobName: (plwRecord.printableFilePath as NSString).lastPathComponent
                        )
                    }
                }
            ),
            PLWBottomAction(
                id: "rename",
                plwTitle: "重命名",
                plwSystemImage: plwBatch ? "textformat" : "pencil",
                plwEnabled: plwCanRename,
                plwAction: {
                    guard plwCanRename, let plwRecord = plwSelectedRecords.first else {
                        PLWToastCenter.shared.plwShow("请选择 1 个文件")
                        return
                    }
                    plwRenameTarget = plwRecord
                }
            ),
            PLWBottomAction(
                id: "delete",
                plwTitle: "删除",
                plwSystemImage: "trash",
                plwEnabled: plwCanDelete,
                plwAction: {
                    guard plwCanDelete else {
                        PLWToastCenter.shared.plwShow("请先选择文件")
                        return
                    }
                    plwDeleteConfirmation = true
                }
            )
        ])
    }

    private func plwTapRecord(_ plwRecord: PLWRecord) {
        if plwSelecting {
            if plwSelectedIDs.contains(plwRecord.id) {
                plwSelectedIDs.remove(plwRecord.id)
            } else {
                plwSelectedIDs.insert(plwRecord.id)
            }
        } else {
            plwModel.plwOpenRecord(plwRecord)
        }
    }

    private func plwPerformDelete() async {
        let plwTargets = plwSelectedRecords
        let plwDeleted = await plwModel.plwDeleteRecords(plwTargets)
        if plwDeleted {
            plwSelectedIDs.removeAll()
            if plwRecords.isEmpty {
                plwSelecting = false
            }
        }
    }
}

struct PLWFileRow: View {
    let plwRecord: PLWRecord
    let plwSelecting: Bool
    let plwChecked: Bool
    let plwIdentifier: String
    let plwAction: () -> Void

    var body: some View {
        Button(action: plwAction) {
            HStack(spacing: 12) {
                if plwSelecting {
                    PLWCheckbox(plwChecked: plwChecked)
                }
                PLWFileTypeIcon(plwType: plwRecord.plwFileType)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text(plwRecord.displayName)
                            .font(PLWTheme.plwFont(28, weight: .medium))
                            .foregroundStyle(PLWTheme.plwPrimaryText)
                            .lineLimit(1)
                        Text(".\(plwRecord.plwFileType)")
                            .font(PLWTheme.plwFont(22))
                            .foregroundStyle(PLWTheme.plwTertiaryText)
                    }
                    Text(plwRecord.displayTime)
                        .font(PLWTheme.plwFont(22))
                        .foregroundStyle(PLWTheme.plwSecondaryText)
                    Text(PLWFormatting.plwSize(plwRecord.fileSize))
                        .font(PLWTheme.plwFont(21))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                }
                Spacer(minLength: 0)
                if !plwSelecting {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(PLWCardBackground())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(plwIdentifier)
    }
}
