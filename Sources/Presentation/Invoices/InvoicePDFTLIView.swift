// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import PDFKit
import MessageUI
import UIKit

struct InvoicePDFTLIView: View {
    let documentTLI: RecordsTLIRecord
    let settingsTLI: SettingsTLIValue

    @State private var pdfTLIDocument: PDFDocument?
    @State private var failureTLIMessage: String?

    var body: some View {
        Group {
            if let pdfTLIDocument {
                PDFKitRepresentedView(documentTLI: pdfTLIDocument)
                    .background(Color(white: 0.94))
            } else if let failureTLIMessage {
                TLIEmptyStateView(icon: "exclamationmark.triangle", title: "PDF 生成失败", detail: failureTLIMessage)
            } else {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("正在生成 PDF...")
                        .font(.system(size: 13))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: documentTLI) {
            pdfTLIDocument = nil
            if let data = InvoicePDFTLIRenderer.renderTLIPDF(documentTLI, settings: settingsTLI) {
                pdfTLIDocument = PDFDocument(data: data)
            } else {
                failureTLIMessage = "抱歉，生成 PDF 时出现问题。"
            }
        }
    }
}

private struct PDFKitRepresentedView: UIViewRepresentable {
    let documentTLI: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = UIColor(white: 0.94, alpha: 1)
        view.minScaleFactor = 0.4
        view.maxScaleFactor = 3
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document !== documentTLI {
            uiView.document = documentTLI
            uiView.autoScales = true
        }
    }
}

extension Notification.Name {
    static let tliDeliveryCompleted = Notification.Name("tli.delivery.completed")
}

struct TLIActivityView: UIViewControllerRepresentable {
    let activityTLIItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityTLIItems, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in
            NotificationCenter.default.post(
                name: .tliDeliveryCompleted,
                object: nil,
                userInfo: ["sent": completed]
            )
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct TLIMailComposeView: UIViewControllerRepresentable {
    let recipientsTLI: [String]
    let subjectTLI: String
    let bodyTLI: String
    let attachmentTLI: Data?
    let filenameTLI: String

    func makeCoordinator() -> CoordinatorTLI {
        CoordinatorTLI()
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients(recipientsTLI)
        controller.setSubject(subjectTLI)
        controller.setMessageBody(bodyTLI, isHTML: false)
        if let attachmentTLI {
            controller.addAttachmentData(attachmentTLI, mimeType: "application/pdf", fileName: filenameTLI)
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    final class CoordinatorTLI: NSObject, MFMailComposeViewControllerDelegate {
        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            let sent = result == .sent
            controller.dismiss(animated: true) {
                NotificationCenter.default.post(
                    name: .tliDeliveryCompleted,
                    object: nil,
                    userInfo: ["sent": sent]
                )
            }
        }
    }
}

struct TLIMessageComposeView: UIViewControllerRepresentable {
    let recipientsTLI: [String]
    let bodyTLI: String

    func makeCoordinator() -> CoordinatorTLI {
        CoordinatorTLI()
    }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.recipients = recipientsTLI
        controller.body = bodyTLI
        return controller
    }

    func updateUIViewController(_ uiViewController: MFMessageComposeViewController, context: Context) {}

    final class CoordinatorTLI: NSObject, MFMessageComposeViewControllerDelegate {
        func messageComposeViewController(
            _ controller: MFMessageComposeViewController,
            didFinishWith result: MessageComposeResult
        ) {
            let sent = result == .sent
            controller.dismiss(animated: true) {
                NotificationCenter.default.post(
                    name: .tliDeliveryCompleted,
                    object: nil,
                    userInfo: ["sent": sent]
                )
            }
        }
    }
}

enum TLIPrintController {
    static func printTLI(data: Data, jobName: String) {
        let info = UIPrintInfo.printInfo()
        info.outputType = .general
        info.jobName = jobName
        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = data
        guard let presenter = topTLIViewController() else { return }
        if UIDevice.current.userInterfaceIdiom == .pad {
            controller.present(from: CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1), in: presenter.view, animated: true)
        } else {
            controller.present(animated: true)
        }
    }

    static func topTLIViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
        guard let windowScene = scenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }) else { return nil }
        var controller = window.rootViewController
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }
}
