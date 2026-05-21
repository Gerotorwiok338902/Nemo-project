import Foundation

struct ChatRequest: Codable {
    let message: String
}

struct ChatResponse: Codable {
    let text: String
    let tools_called: [String]
}

struct HealthResponse: Codable {
    let status: String
    let model: String
    let tier: String?
    let tools: Int
    let ready: Bool
}

struct TierRequest: Codable {
    let tier: String
}

struct TierResponse: Codable {
    let status: String?
    let tier: String
    let model: String
    let tools: Int?
}

enum JarvisAPIError: Error, LocalizedError {
    case offline
    case http(Int, String)

    var errorDescription: String? {
        switch self {
        case .offline:
            return "Backend offline (localhost:8765 nie odpowiada)"
        case .http(let code, let body):
            return "HTTP \(code): \(body)"
        }
    }
}

final class JarvisAPI {
    static let shared = JarvisAPI()
    private let baseURL = URL(string: "http://127.0.0.1:8765")!

    private var session: URLSession {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 180
        cfg.timeoutIntervalForResource = 180
        return URLSession(configuration: cfg)
    }

    func chat(_ message: String) async throws -> ChatResponse {
        var req = URLRequest(url: baseURL.appendingPathComponent("chat"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(ChatRequest(message: message))
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw JarvisAPIError.offline }
        if http.statusCode != 200 {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw JarvisAPIError.http(http.statusCode, body)
        }
        return try JSONDecoder().decode(ChatResponse.self, from: data)
    }

    func health() async -> HealthResponse? {
        var req = URLRequest(url: baseURL.appendingPathComponent("health"))
        req.timeoutInterval = 3
        do {
            let (data, _) = try await session.data(for: req)
            return try? JSONDecoder().decode(HealthResponse.self, from: data)
        } catch {
            return nil
        }
    }

    func reset() async {
        var req = URLRequest(url: baseURL.appendingPathComponent("reset"))
        req.httpMethod = "POST"
        req.timeoutInterval = 5
        _ = try? await session.data(for: req)
    }

    @discardableResult
    func setTier(_ tier: String) async throws -> TierResponse {
        var req = URLRequest(url: baseURL.appendingPathComponent("tier"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(TierRequest(tier: tier))
        req.timeoutInterval = 15
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw JarvisAPIError.offline }
        if http.statusCode != 200 {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw JarvisAPIError.http(http.statusCode, body)
        }
        return try JSONDecoder().decode(TierResponse.self, from: data)
    }
}
