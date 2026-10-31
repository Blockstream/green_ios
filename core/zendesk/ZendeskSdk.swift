import Foundation

/// Public Zendesk Requests/Uploads API. The tenant must allow anonymous requests
/// and uploads. No Classic SDK credentials or agent API tokens are used.
public final class ZendeskSdk {
    public static let shared = ZendeskSdk()
    public static let maxLogBytes = 5 * 1024 * 1024
    public static let baseURL = URL(string: "https://blockstream.zendesk.com")!
    public static let uploadsPath = "api/v2/uploads"
    public static let requestsPath = "api/v2/requests"
    public let session: URLSession = getSession()

    private static func getSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    public func uploadAttachment(
        _ data: Data,
        filename: String,
        contentType: String = "text/plain")
    async throws -> String {
        guard !data.isEmpty, data.count <= Self.maxLogBytes, !filename.isEmpty, !contentType.isEmpty else {
            throw ZendeskError.invalidInput
        }
        var request = try makeRequest(path: Self.uploadsPath, contentType: contentType)
        guard var components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false) else {
            throw ZendeskError.invalidInput
        }
        components.queryItems = [URLQueryItem(name: "filename", value: filename)]
        request.url = components.url
        request.httpBody = data
        let (body, _) = try await perform(request)
        guard let response = try? JSONDecoder().decode(ZendeskUploadResponse.self, from: body),
              !response.upload.token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ZendeskError.invalidResponse
        }
        return response.upload.token
    }

    public func createRequest(
        _ request: ZendeskRequest,
        uploadTokens: [String] = [])
    async throws -> ZendeskSubmission {
        guard !request.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !request.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              uploadTokens.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            throw ZendeskError.invalidInput
        }
        var httpRequest = try makeRequest(path: Self.requestsPath, contentType: "application/json")
        httpRequest.httpBody = try JSONEncoder().encode(ZendeskRequestEnvelope(request: ZendeskTicket(request, tokens: uploadTokens)))
        let (body, response) = try await perform(httpRequest)
        let decoded = try? JSONDecoder().decode(ZendeskCreatedResponse.self, from: body)
        return ZendeskSubmission(requestId: decoded?.request?.id, statusCode: response.statusCode)
    }

    public func submitNewTicket(req: ZendeskRequest, logs: [ZendeskUploadFile] = []) async throws -> ZendeskSubmission {
        guard !req.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !req.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ZendeskError.invalidInput
        }
        var tokens: [String] = []
        for log in logs where !log.text.isEmpty {
            try Task.checkCancellation()
            var data = Data(log.text.utf8.suffix(Self.maxLogBytes))
            // The byte cap can split the leading UTF-8 scalar. Drop continuation
            // bytes instead of corrupting the first character of the log tail.
            while let first = data.first, first & 0xC0 == 0x80 {
                data.removeFirst()
            }
            tokens.append(try await uploadAttachment(data, filename: log.filename))
        }
        try Task.checkCancellation()
        return try await createRequest(req, uploadTokens: tokens)
    }

    private func makeRequest(path: String, contentType: String) throws -> URLRequest {
        var request = URLRequest(
            url: Self.baseURL.appendingPathComponent(path),
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 60)
        request.httpMethod = "POST"
        request.httpShouldHandleCookies = false
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ZendeskError.invalidResponse
        }
        guard http.statusCode == 201 else {
            throw ZendeskError.http(
                statusCode: http.statusCode,
                retryAfter: http.value(forHTTPHeaderField: "Retry-After"))
        }
        return (data, http)
    }
}
