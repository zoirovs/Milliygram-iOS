import Foundation

/// Milliygram serveri (Android'dagi MilliyData bilan bir xil API).
public enum MilliyAPI {
    static let main = "https://milliygram.cyberhimoya.uz/api/v1/"
    static let reserve = "https://platforma.cyberhimoya.uz/api/v1/"

    static func enc(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    /// GET so'rov; asosiy server javob bermasa zaxira server. Javob asosiy oqimda qaytadi.
    static func get(_ path: String, completion: @escaping (Data?) -> Void) {
        func attempt(_ base: String, next: String?) {
            guard let url = URL(string: base + path) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            URLSession.shared.dataTask(with: request) { data, response, _ in
                let ok = ((response as? HTTPURLResponse)?.statusCode ?? 0) == 200 && data != nil
                if ok {
                    DispatchQueue.main.async { completion(data) }
                } else if let next = next {
                    attempt(next, next: nil)
                } else {
                    DispatchQueue.main.async { completion(nil) }
                }
            }.resume()
        }
        attempt(main, next: reserve)
    }
}
