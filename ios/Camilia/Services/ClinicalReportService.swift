import Foundation
import UIKit
import PDFKit

struct ClinicalReportData: Decodable {
    let summary: String
    let stats: ReportStats
    let generated_at: String
    let disclaimer: String

    struct ReportStats: Decodable {
        let period_days: Int
        let current_streak: Int
        let conditions: [String]
        let food_logs_count: Int
        let cravings_count: Int
        let cravings_overcome: Int
        let relapses_count: Int
        let sessions_completed: Int
    }
}

@MainActor
final class ClinicalReportService: ObservableObject {
    static let shared = ClinicalReportService()

    @Published var isGenerating = false
    @Published var lastError: String?

    private init() {}

    func generatePDF() async -> URL? {
        isGenerating = true
        lastError = nil
        defer { isGenerating = false }

        guard let token = await AuthService.shared.accessToken else {
            lastError = "Debes iniciar sesión"
            return nil
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-clinical-report"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = "{}".data(using: .utf8)

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200 else {
            lastError = "No se pudo generar el informe"
            return nil
        }

        guard let report = try? JSONDecoder().decode(ClinicalReportData.self, from: data) else {
            lastError = "Error leyendo informe"
            return nil
        }

        return renderPDF(report: report)
    }

    private func renderPDF(report: ClinicalReportData) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("camilia-informe-medico.pdf")

        do {
            try renderer.writePDF(to: url) { context in
                context.beginPage()
                var y: CGFloat = 40
                let margin: CGFloat = 40
                let width = pageRect.width - margin * 2

                func draw(_ text: String, font: UIFont, spacing: CGFloat = 8) {
                    let attrs: [NSAttributedString.Key: Any] = [.font: font]
                    let rect = CGRect(x: margin, y: y, width: width, height: 1000)
                    let box = text.boundingRect(
                        with: CGSize(width: width, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: attrs,
                        context: nil
                    )
                    text.draw(in: CGRect(x: margin, y: y, width: width, height: box.height), withAttributes: attrs)
                    y += box.height + spacing
                }

                draw("Informe Camilia — 30 días", font: .boldSystemFont(ofSize: 20), spacing: 16)
                draw("Generado: \(report.generated_at.prefix(10))", font: .systemFont(ofSize: 11), spacing: 12)

                let stats = report.stats
                draw("""
                Racha actual: \(stats.current_streak) días
                Comidas registradas: \(stats.food_logs_count)
                Antojos registrados: \(stats.cravings_count) (superados: \(stats.cravings_overcome))
                Recaídas: \(stats.relapses_count)
                Sesiones completadas: \(stats.sessions_completed)
                Condiciones: \(stats.conditions.joined(separator: ", "))
                """, font: .systemFont(ofSize: 12), spacing: 16)

                draw("Resumen", font: .boldSystemFont(ofSize: 14), spacing: 8)
                draw(report.summary, font: .systemFont(ofSize: 12), spacing: 16)
                draw(report.disclaimer, font: .italicSystemFont(ofSize: 10))
            }
            return url
        } catch {
            lastError = error.localizedDescription
            return nil
        }
    }
}
