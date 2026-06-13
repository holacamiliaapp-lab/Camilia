import Foundation
import SwiftUI

struct AffiliateProduct: Decodable, Identifiable {
    let id: UUID
    let name: String
    let category: String
    let keywords: [String]
    let affiliateUrl: String

    enum CodingKeys: String, CodingKey {
        case id, name, category, keywords
        case affiliateUrl = "affiliate_url"
    }

    var url: URL? {
        URL(string: affiliateUrl)
    }
}

@MainActor
final class AffiliateService: ObservableObject {
    static let shared = AffiliateService()

    @Published private(set) var products: [AffiliateProduct] = []
    private var loaded = false

    private init() {}

    func loadIfNeeded() async {
        guard !loaded else { return }
        products = (try? await AuthService.shared.client
            .from("affiliate_products")
            .select("id, name, category, keywords, affiliate_url")
            .eq("is_active", value: true)
            .execute()
            .value) ?? []
        loaded = true
    }

    /// Busca un producto afiliado cuya keyword aparezca en el texto
    /// (nombre del alimento escaneado o sugerencia de swap).
    func match(for text: String) -> AffiliateProduct? {
        let lower = text.lowercased()
        return products.first { product in
            product.keywords.contains { lower.contains($0.lowercased()) }
        }
    }
}

/// Botón de alternativa con enlace de afiliado y disclosure legal obligatorio.
struct AffiliateLinkButton: View {
    let product: AffiliateProduct

    var body: some View {
        if let url = product.url {
            VStack(alignment: .leading, spacing: 4) {
                Link(destination: url) {
                    HStack {
                        Image(systemName: "cart.fill")
                        Text("Ver alternativa: \(product.name)")
                            .font(.caption.bold())
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption2)
                    }
                    .padding(10)
                    .background(AppTheme.primary.opacity(0.1))
                    .foregroundStyle(AppTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .simultaneousGesture(TapGesture().onEnded {
                    ModuleService.shared.trackEvent("affiliate_link_tapped", metadata: ["product": product.name])
                })
                Text("Enlace de afiliado: Camilia puede recibir una comisión, sin coste extra para ti.")
                    .font(.system(size: 9))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }
}
