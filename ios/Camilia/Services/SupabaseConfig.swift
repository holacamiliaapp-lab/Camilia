import Foundation

enum SupabaseConfig {
    private static func cleaned(_ value: String?) -> String? {
        guard var s = value?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else {
            return nil
        }
        if s.hasPrefix("$(") { return nil }
        if s.hasPrefix("\"") && s.hasSuffix("\"") {
            s = String(s.dropFirst().dropLast())
        }
        return s.isEmpty ? nil : s
    }

    static var url: URL {
        let urlString = cleaned(Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String)
            ?? "https://tqonknjsepafdrsptlfu.supabase.co"
        guard let url = URL(string: urlString), url.host != nil else {
            fatalError("SUPABASE_URL inválida: \(urlString)")
        }
        return url
    }

    static var anonKey: String {
        cleaned(Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String)
            ?? "your-anon-key"
    }

    static var functionsURL: URL {
        url.appendingPathComponent("functions/v1")
    }
}
