// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import CoreText
import PDFKit
import UIKit

/// 本地转换引擎。无匹配的转换服务接口文档时，由系统能力完整实现
/// 图片→PDF、TXT→PDF、PDF→页面图以及网页→PDF；其余需服务端排版引擎的格式按授权移除。
actor PLWConversionEngine {
    private let plwWorkspace: PLWFileWorkspace

    init(plwWorkspace: PLWFileWorkspace) {
        self.plwWorkspace = plwWorkspace
    }

    func plwConvertImageToPDF(imageURL: URL) throws -> PLWConversionProduct {
        guard let plwImage = UIImage(contentsOfFile: imageURL.path), plwImage.size.width > 0 else {
            throw PLWAppError.plwConversionFailed
        }
        let plwBase = PLWFormatting.plwDisplayName(fromPath: imageURL.path)
        let plwPDFURL = try plwWriteImagePDF(plwImage, plwBaseName: "图片转PDF_\(plwBase)")
        return PLWConversionProduct(
            plwPDFPath: plwPDFURL.path,
            plwPageImagePaths: [imageURL.path],
            plwSourceDescription: "图片转PDF"
        )
    }

    func plwConvertTXTToPDF(fileURL: URL) throws -> PLWConversionProduct {
        let plwText = try plwReadText(from: fileURL)
        let plwBase = PLWFormatting.plwDisplayName(fromPath: fileURL.path)
        let plwPDFURL = try plwWriteTextPDF(plwText, plwBaseName: "TXT转PDF_\(plwBase)")
        let plwImages = try plwRenderPageImages(pdfURL: plwPDFURL)
        return PLWConversionProduct(
            plwPDFPath: plwPDFURL.path,
            plwPageImagePaths: plwImages.map(\.path),
            plwSourceDescription: "TXT转PDF"
        )
    }

    /// 外部导入链：按文件自身后缀转换，不做白名单校验；不支持的格式给出“导入失败”。
    func plwImport(fileURL: URL) throws -> PLWConversionProduct {
        let plwExtension = fileURL.pathExtension.lowercased()
        let plwBase = PLWFormatting.plwDisplayName(fromPath: fileURL.path)
        switch plwExtension {
        case "pdf":
            let plwData: Data
            do {
                plwData = try Data(contentsOf: fileURL)
            } catch {
                throw PLWAppError.plwImportFailed
            }
            let plwPDFURL = try plwWorkspace.plwPersistConvertedPDF(
                data: plwData,
                plwBaseName: "导入_\(plwBase)"
            )
            let plwImages = try plwRenderPageImages(pdfURL: plwPDFURL)
            return PLWConversionProduct(
                plwPDFPath: plwPDFURL.path,
                plwPageImagePaths: plwImages.map(\.path),
                plwSourceDescription: "导入"
            )
        case "txt":
            let plwText = try plwReadText(from: fileURL)
            let plwPDFURL = try plwWriteTextPDF(plwText, plwBaseName: "导入_\(plwBase)")
            let plwImages = try plwRenderPageImages(pdfURL: plwPDFURL)
            return PLWConversionProduct(
                plwPDFPath: plwPDFURL.path,
                plwPageImagePaths: plwImages.map(\.path),
                plwSourceDescription: "导入"
            )
        case "jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "tif", "tiff", "bmp":
            guard let plwImage = UIImage(contentsOfFile: fileURL.path) else {
                throw PLWAppError.plwImportFailed
            }
            let plwPDFURL = try plwWriteImagePDF(plwImage, plwBaseName: "导入_\(plwBase)")
            return PLWConversionProduct(
                plwPDFPath: plwPDFURL.path,
                plwPageImagePaths: [fileURL.path],
                plwSourceDescription: "导入"
            )
        default:
            throw PLWAppError.plwImportFailed
        }
    }

    func plwConvertWebPageToPDF(url plwURL: URL) async throws -> URL {
        let plwData = try await PLWWebPDFRenderer.plwRenderPDF(url: plwURL)
        return try plwWorkspace.plwPersistConvertedPDF(data: plwData, plwBaseName: "网页打印")
    }

    // MARK: - 渲染实现

    private func plwWriteImagePDF(_ plwImage: UIImage, plwBaseName: String) throws -> URL {
        let plwPageSize = CGSize(width: 595, height: 842)
        let plwRenderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: plwPageSize))
        let plwData = plwRenderer.pdfData { plwContext in
            plwContext.beginPage()
            let plwScale = min(
                plwPageSize.width / max(plwImage.size.width, 1),
                plwPageSize.height / max(plwImage.size.height, 1)
            )
            let plwDrawSize = CGSize(
                width: plwImage.size.width * plwScale,
                height: plwImage.size.height * plwScale
            )
            let plwRect = CGRect(
                x: (plwPageSize.width - plwDrawSize.width) / 2,
                y: (plwPageSize.height - plwDrawSize.height) / 2,
                width: plwDrawSize.width,
                height: plwDrawSize.height
            )
            plwImage.draw(in: plwRect)
        }
        return try plwWorkspace.plwPersistConvertedPDF(data: plwData, plwBaseName: plwBaseName)
    }

    private func plwWriteTextPDF(_ plwText: String, plwBaseName: String) throws -> URL {
        let plwPageSize = CGSize(width: 595, height: 842)
        let plwMargin: CGFloat = 40
        let plwFont = UIFont.systemFont(ofSize: 12)
        let plwParagraph = NSMutableParagraphStyle()
        plwParagraph.lineSpacing = 4
        plwParagraph.lineBreakMode = .byWordWrapping
        let plwAttributes: [NSAttributedString.Key: Any] = [
            .font: plwFont,
            .foregroundColor: UIColor.black,
            .paragraphStyle: plwParagraph
        ]
        let plwContent = plwText.isEmpty ? " " : plwText
        let plwAttributed = NSAttributedString(string: plwContent, attributes: plwAttributes)
        let plwFramesetter = CTFramesetterCreateWithAttributedString(plwAttributed)
        let plwPathRect = CGRect(
            x: plwMargin,
            y: plwMargin,
            width: plwPageSize.width - plwMargin * 2,
            height: plwPageSize.height - plwMargin * 2
        )
        let plwRenderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: plwPageSize))
        let plwData = plwRenderer.pdfData { plwContext in
            var plwLocation = 0
            let plwTotalLength = plwAttributed.length
            repeat {
                plwContext.beginPage()
                let plwCGContext = plwContext.cgContext
                plwCGContext.saveGState()
                plwCGContext.translateBy(x: 0, y: plwPageSize.height)
                plwCGContext.scaleBy(x: 1, y: -1)
                let plwPath = CGPath(rect: plwPathRect, transform: nil)
                let plwRange = CFRange(location: plwLocation, length: 0)
                let plwFrame = CTFramesetterCreateFrame(plwFramesetter, plwRange, plwPath, nil)
                CTFrameDraw(plwFrame, plwCGContext)
                let plwVisible = CTFrameGetVisibleStringRange(plwFrame)
                plwCGContext.restoreGState()
                if plwVisible.length <= 0 { break }
                plwLocation += plwVisible.length
            } while plwLocation < plwTotalLength
        }
        return try plwWorkspace.plwPersistConvertedPDF(data: plwData, plwBaseName: plwBaseName)
    }

    func plwRenderPageImages(pdfURL: URL) throws -> [URL] {
        guard let plwDocument = PDFDocument(url: pdfURL) else { throw PLWAppError.plwConversionFailed }
        var plwImages: [URL] = []
        let plwScale: CGFloat = 2.0
        for plwIndex in 0..<plwDocument.pageCount {
            guard let plwPage = plwDocument.page(at: plwIndex) else { continue }
            let plwBounds = plwPage.bounds(for: .mediaBox)
            guard plwBounds.width > 0, plwBounds.height > 0 else { continue }
            let plwSize = CGSize(width: plwBounds.width * plwScale, height: plwBounds.height * plwScale)
            let plwRenderer = UIGraphicsImageRenderer(size: plwSize)
            let plwImage = plwRenderer.image { plwContext in
                UIColor.white.setFill()
                plwContext.fill(CGRect(origin: .zero, size: plwSize))
                let plwCGContext = plwContext.cgContext
                plwCGContext.saveGState()
                plwCGContext.translateBy(x: 0, y: plwSize.height)
                plwCGContext.scaleBy(x: plwScale, y: -plwScale)
                plwPage.draw(with: .mediaBox, to: plwCGContext)
                plwCGContext.restoreGState()
            }
            guard let plwJPEG = plwImage.jpegData(compressionQuality: 0.9) else { continue }
            let plwImageURL = try plwWorkspace.plwPersistConvertedImage(
                data: plwJPEG,
                plwBaseName: "预览_\(plwIndex + 1)",
                plwExtension: "jpg"
            )
            plwImages.append(plwImageURL)
        }
        return plwImages
    }

    private func plwReadText(from plwURL: URL) throws -> String {
        let plwData: Data
        do {
            plwData = try Data(contentsOf: plwURL)
        } catch {
            throw PLWAppError.plwReadFailed
        }
        if let plwText = String(data: plwData, encoding: .utf8) { return plwText }
        if let plwText = String(data: plwData, encoding: .utf16) { return plwText }
        if let plwText = String(data: plwData, encoding: .isoLatin1) { return plwText }
        let plwGB18030 = CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
        )
        if let plwText = String(data: plwData, encoding: String.Encoding(rawValue: plwGB18030)) {
            return plwText
        }
        throw PLWAppError.plwConversionFailed
    }
}
