//
//  ShareSheet.swift
//  BuildLedger
//
//  UIActivityViewController bridge + a PDF renderer used by Report Builder to
//  export a real, shareable project report (works on iOS 14+).
//

import SwiftUI
import UIKit

// MARK: - Image picker bridge (camera roll)

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Share sheet bridge

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - PDF report generator

enum ReportPDF {
    struct Section {
        var title: String
        var lines: [String]
    }

    /// Renders a simple multi-section A4 PDF and returns the file URL.
    static func generate(projectTitle: String, generatedOn: String, sections: [Section]) -> URL? {
        let pageW: CGFloat = 595, pageH: CGFloat = 842
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BuildLedger-Report.pdf")

        let margin: CGFloat = 40
        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 24, weight: .heavy),
            .foregroundColor: UIColor(red: 0.11, green: 0.23, blue: 0.37, alpha: 1)
        ]
        let headAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15, weight: .bold),
            .foregroundColor: UIColor(red: 0.96, green: 0.65, blue: 0.0, alpha: 1)
        ]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                projectTitle.draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttr)
                y += 34
                "Generated \(generatedOn) · Offline Build Ledger"
                    .draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
                y += 28

                // accent rule
                let rule = UIBezierPath(rect: CGRect(x: margin, y: y, width: pageW - margin * 2, height: 2))
                UIColor(red: 1, green: 0.77, blue: 0, alpha: 1).setFill()
                rule.fill()
                y += 18

                for section in sections {
                    if y > pageH - margin - 60 { ctx.beginPage(); y = margin }
                    section.title.uppercased().draw(at: CGPoint(x: margin, y: y), withAttributes: headAttr)
                    y += 22
                    for line in section.lines {
                        if y > pageH - margin - 20 { ctx.beginPage(); y = margin }
                        ("•  " + line).draw(at: CGPoint(x: margin + 6, y: y), withAttributes: bodyAttr)
                        y += 18
                    }
                    y += 14
                }
            }
            return url
        } catch {
            return nil
        }
    }
}
