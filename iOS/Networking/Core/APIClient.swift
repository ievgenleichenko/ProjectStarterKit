import Foundation

nonisolated enum HTTPMethod: String {

    case get = "GET"
    case post = "POST"
    case put = "PUT"
}

nonisolated protocol APICalling: Sendable {

    typealias ApiCallResult = Result<(any Sendable)?, any Error>

    /// Wrapper around `URLSession`
    /// - Parameters:
    ///   - endpoint: remote endpoint.
    ///   - method: HTTP method of the request.
    ///   - parameters: payload of the request; valid JSON is expected.
    ///   - headers: additional headers that need to be added to the request.
    ///   - validateResponse: closure that is called before converting response to JSON. This is a chance for the caller to validate if the received response is correct.
    /// - Returns: result of the remote request.
    func call(endpoint: String,
              method: HTTPMethod,
              parameters: [String: any Sendable],
              headers: [String: String],
              timeoutInterval: TimeInterval,
              validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> ApiCallResult

    /// Wrapper around `URLSession`. Performs specifically prepared `GET` request and expects `Data` in the response.
    /// - Parameters:
    ///   - endpoint: link to the resource.
    ///   - headers: additional headers that need to be added to the request.
    ///   - validateResponse: closure that is called before converting response to JSON. This is a chance for the caller to validate if the received response is correct.
    ///  - Returns: tuple with the results of the remote request: downloaded data, response and error.
    func download(fromEndpoint endpoint: String,
                  headers: [String: String],
                  validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> (Data?, HTTPURLResponse?, (any Error)?)

    /// Wrapper around `URLSession`. Performs specifically prepared `POST` request multipart/form-data
    /// - Parameters:
    ///   - endpoint: link to the resource.
    ///   - headers: additional headers that need to be added to the request.
    ///   - method: HTTP method of the request.
    ///   - httpBody: containing the multi part form data
    ///   - validateResponse: closure that is called before converting response to JSON. This is a chance for the caller to validate if the received response is correct.
    ///  - Returns: result of the remote request.
    func upload(toEndpoint endpoint: String,
                headers: [String: String],
                method: HTTPMethod,
                httpBody: Data,
                validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> ApiCallResult

    /// Use to add the standard headers for any request
    func helperHeaders() -> [String: String]

    /// Clears the URL cache (stored responses and their validators/etags) so the next request is
    /// unconditional — no `If-None-Match`, no `304`.
    func clearCache() async

    /// Clears the cached response of a single `GET` endpoint.
    func clearCache(forEndpoint endpoint: String) async
}

actor APIClient {

    private let urlSession: URLSession
    private let defaultHeaders: [String: String]

    init(session: URLSession? = nil, defaultHeaders: [String: String] = [:]) {
        self.defaultHeaders = defaultHeaders
        if let session = session {
            urlSession = session
        } else {
            let configuration = URLSessionConfiguration.default
            configuration.urlCache = URLCache(memoryCapacity: Self.memoryCacheSize, diskCapacity: Self.diskCacheSize, diskPath: nil)
            urlSession = URLSession(configuration: configuration)
        }
    }

    // MARK: - Private

    private func makeURL(_ endpoint: String) -> URL? {
        guard let url = URL(string: endpoint), let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme), url.host?.isEmpty == false else {
            return nil
        }
        return url
    }

    private func prepareRequest(toEndpoint endpoint: String,
                                method: HTTPMethod,
                                parameters: [String: Any],
                                timeoutInterval: TimeInterval,
                                headers: [String: String]) -> URLRequest? {
        guard let url = makeURL(endpoint) else { return nil }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method.rawValue
        if method == .post || method == .put {
            guard JSONSerialization.isValidJSONObject(parameters),
                  let body = try? JSONSerialization.data(withJSONObject: parameters) else {
                return nil
            }
            urlRequest.httpBody = body
        }
        urlRequest.addValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.addValue("application/json", forHTTPHeaderField: "Accept")

        helperHeaders().forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        headers.forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        urlRequest.timeoutInterval = timeoutInterval
        return urlRequest
    }

    private func prepareDownloadRequest(toEndpoint endpoint: String, headers: [String: String]) -> URLRequest? {
        guard let url = makeURL(endpoint) else { return nil }

        var urlRequest = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData)
        helperHeaders().forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        headers.forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }

        return urlRequest
    }

    private func prepareUploadRequest(toEndpoint endpoint: String, method: HTTPMethod, httpBody: Data, headers: [String: String]) -> URLRequest? {
        guard let url = makeURL(endpoint) else { return nil }

        var urlRequest = URLRequest(url: url)
        helperHeaders().forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        headers.forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        urlRequest.httpBody = httpBody
        urlRequest.httpMethod = method.rawValue

        return urlRequest
    }

    private func perform(urlRequest: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await urlSession.data(for: urlRequest)
        try Task.checkCancellation()
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        return (data, httpResponse)
    }

    private func handleSerializedJSONResult(_ value: Any) -> ApiCallResult {
        // Only these JSON shapes cross the actor boundary.
        if let jsonDict = value as? [String: any Sendable] {
            return .success(jsonDict)
        } else if let jsonArray = value as? [[String: any Sendable]] {
            return .success(jsonArray)
        } else if let jsonString = value as? String {
            return .success(jsonString)
        } else {
            let error = NSError.custom("Expected a JSON object, an array of objects or a string")
            return .failure(error)
        }
    }
}

// MARK: - APICalling

extension APIClient: APICalling {

    func call(endpoint: String,
              method: HTTPMethod,
              parameters: [String: any Sendable],
              headers: [String: String],
              timeoutInterval: TimeInterval,
              validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> ApiCallResult {
        guard let urlRequest = prepareRequest(toEndpoint: endpoint,
                                              method: method,
                                              parameters: parameters,
                                              timeoutInterval: timeoutInterval,
                                              headers: headers) else {
            let error = NSError.custom("Failed to build server request")
            return .failure(error)
        }

        do {
            let (data, response) = try await perform(urlRequest: urlRequest)

            if let error = validateResponse(response, data) {
                return .failure(error)
            } else if data.isEmpty {
                return .success(nil)
            } else if let value = try? JSONSerialization.jsonObject(with: data, options: .allowFragments) {
                return handleSerializedJSONResult(value)
            } else {
                let error = NSError.custom("Incorrect server response")
                return .failure(error)
            }
        } catch {
            return .failure(error)
        }
    }

    func download(fromEndpoint endpoint: String,
                  headers: [String: String],
                  validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> (Data?, HTTPURLResponse?, (any Error)?) {
        guard let urlRequest = prepareDownloadRequest(toEndpoint: endpoint, headers: headers) else {
            let error = NSError.custom("Failed to build download request")
            return (nil, nil, error)
        }

        do {
            let (data, response) = try await perform(urlRequest: urlRequest)

            if let error = validateResponse(response, nil) {
                return (data, response, error)
            } else {
                return (data, response, nil)
            }
        } catch {
            return (nil, nil, error)
        }
    }

    func upload(toEndpoint endpoint: String,
                headers: [String: String],
                method: HTTPMethod,
                httpBody: Data,
                validateResponse: @Sendable (HTTPURLResponse, Data?) -> (any Error)?) async -> ApiCallResult {
        guard let urlRequest = prepareUploadRequest(toEndpoint: endpoint, method: method, httpBody: httpBody, headers: headers) else {
            let error = NSError.custom("Failed to build upload request")
            return .failure(error)
        }

        do {
            let (data, response) = try await perform(urlRequest: urlRequest)

            if let error = validateResponse(response, data) {
                return .failure(error)
            } else if let value = try? JSONSerialization.jsonObject(with: data, options: .allowFragments) {
                return handleSerializedJSONResult(value)
            } else {
                let error = NSError.custom("Incorrect server response")
                return .failure(error)
            }
        } catch {
            return .failure(error)
        }
    }

    nonisolated func helperHeaders() -> [String: String] {
        defaultHeaders
    }

    func clearCache() {
        urlSession.configuration.urlCache?.removeAllCachedResponses()
    }

    func clearCache(forEndpoint endpoint: String) {
        guard let url = makeURL(endpoint) else { return }

        urlSession.configuration.urlCache?.removeCachedResponse(for: URLRequest(url: url))
    }
}

// MARK: - Custom Error

nonisolated private extension NSError {

    static func custom(_ description: String) -> NSError {
        NSError(domain: "Networking", code: -1001, userInfo: [NSLocalizedDescriptionKey: description])
    }
}

// MARK: - Constants

extension APIClient {

    private static var memoryCacheSize: Int { 1024 * 1024 * 20 } // 20 Mb
    private static var diskCacheSize: Int { 1024 * 1024 * 100 } // 100 Mb
}
