// Architecture: ModelViewUpdate
// Layer: Application
import SwiftUI

struct PLWMessageWorkspace: View {
    @ObservedObject var plwModel: PLWWorkspaceModel
    @ObservedObject private var plwToasts = PLWToastCenter.shared

    var body: some View {
        ZStack {
            if plwModel.plwShowsSplash {
                PLWSplashScreen()
                    .transition(.opacity)
            } else {
                plwNavigation
            }
            if let plwLoadingText = plwModel.plwLoadingText {
                PLWLoadingOverlay(plwText: plwLoadingText)
            }
            PLWToastOverlay(plwCenter: plwToasts)
        }
        .animation(.easeInOut(duration: 0.2), value: plwModel.plwShowsSplash)
        .task { await plwModel.plwStart() }
        .onOpenURL { plwURL in
            plwModel.plwReceiveIncomingURL(plwURL)
        }
        .onReceive(NotificationCenter.default.publisher(for: PLWFileOpenInbox.plwIncomingFileNotification)) { _ in
            plwModel.plwConsumeIncomingFile()
        }
        .fullScreenCover(item: $plwModel.plwPaywall) { plwRequest in
            PLWPaywallScreen(plwModel: plwModel, plwRequest: plwRequest)
        }
        .fullScreenCover(item: $plwModel.plwQuickLook) { plwRequest in
            PLWQuickLookController(plwURLs: plwRequest.plwURLs, plwInitialIndex: plwRequest.plwInitialIndex)
                .ignoresSafeArea()
        }
        .alert(item: $plwModel.plwAlert) { plwAlert in
            if let plwCancelTitle = plwAlert.plwCancelTitle {
                return Alert(
                    title: Text(plwAlert.plwTitle),
                    message: plwAlert.plwMessage.isEmpty ? nil : Text(plwAlert.plwMessage),
                    primaryButton: .default(Text(plwAlert.plwConfirmTitle)) { plwAlert.plwOnConfirm() },
                    secondaryButton: .cancel(Text(plwCancelTitle)) { plwAlert.plwOnCancel?() }
                )
            }
            return Alert(
                title: Text(plwAlert.plwTitle),
                message: plwAlert.plwMessage.isEmpty ? nil : Text(plwAlert.plwMessage),
                dismissButton: .default(Text(plwAlert.plwConfirmTitle)) { plwAlert.plwOnConfirm() }
            )
        }
    }

    private var plwNavigation: some View {
        NavigationStack(path: $plwModel.plwPath) {
            PLWHomeScreen(plwModel: plwModel)
                .navigationDestination(for: PLWRoute.self) { plwRoute in
                    switch plwRoute {
                    case .plwSettings:
                        PLWSettingsScreen(plwModel: plwModel)
                    case .plwSubscriptionCenter:
                        PLWSubscriptionScreen(plwModel: plwModel)
                    case .plwAbout:
                        PLWAboutScreen(plwModel: plwModel)
                    case .plwPrintGuide:
                        PLWGuideScreen(plwModel: plwModel, plwKind: .plwPrint)
                    case .plwImportGuide:
                        PLWGuideScreen(plwModel: plwModel, plwKind: .plwImport)
                    case .plwFiles:
                        PLWFilesScreen(plwModel: plwModel)
                    case .plwSearch:
                        PLWSearchScreen(plwModel: plwModel)
                    case .plwPreview(let plwImagePath):
                        PLWPreviewScreen(plwModel: plwModel, plwImagePath: plwImagePath)
                    case .plwResult(let plwPayload):
                        PLWResultScreen(plwModel: plwModel, plwPayload: plwPayload)
                    case .plwAgreement(let plwKind):
                        PLWAgreementScreen(plwKind: plwKind)
                    }
                }
        }
        .tint(PLWTheme.plwAccent)
    }
}
