import Foundation

nonisolated protocol Networking: Sendable {

    /// Executes remote requests.
    /// - Parameters:
    ///     - request: generic request.
    /// - Returns: response and error if any.
    ///
    /// The response type should be always specified explicitly at the call site, because Swift cannot infer it otherwise.
    ///
    /// In most cases the error will be an `NSError` instance.
    func execute<Response: APIResponseProtocol>(request: any APIRequestProtocol) async -> (Response?, (any Error)?)

    /// Executes request to download resource.
    /// - Parameters:
    ///   - downloadRequest: generic request.
    ///
    /// - Returns: received data, etag and possible error.
    ///
    /// In most cases the error will be an `NSError` instance.
    func execute(downloadRequest: any APIRequestProtocol) async -> (Data?, String?, (any Error)?)

    /// Executes remote upload requests.
    /// - Parameters:
    ///     - uploadRequest: upload request.
    /// - Returns: response and error if any.
    ///
    /// The response type should be always specified explicitly at the call site, because Swift cannot infer it otherwise.
    ///
    /// In most cases the error will be an `NSError` instance.
    func execute<Response: APIResponseProtocol>(uploadRequest: any APIUploadRequestProtocol) async -> (Response?, (any Error)?)
}

nonisolated final class NetworkService: Sendable {

    private let apiClient: any APICalling
    private let errorParser: any APIErrorParsing

    init(apiClient: any APICalling, errorParser: any APIErrorParsing) {
        self.apiClient = apiClient
        self.errorParser = errorParser
    }
}

// MARK: - Networking

nonisolated extension NetworkService: Networking {

    func execute<Response: APIResponseProtocol>(request: any APIRequestProtocol) async -> (Response?, (any Error)?) {
        let result = await apiClient.call(endpoint: request.endpoint.sanitize(),
                                          method: request.method,
                                          parameters: request.parameters,
                                          headers: request.headers,
                                          timeoutInterval: request.timeoutInterval,
                                          validateResponse: errorParser.parse(response:data:))
        switch result {
        case .success(let value):
            return (Response(with: value), nil)
        case .failure(let error):
            return (nil, error)
        }
    }

    func execute(downloadRequest: any APIRequestProtocol) async -> (Data?, String?, (any Error)?) {
        let (data, httpResponse, error) = await apiClient.download(fromEndpoint: downloadRequest.endpoint.sanitize(),
                                                                   headers: downloadRequest.headers,
                                                                   validateResponse: errorParser.parse(response:data:))
        let etag = httpResponse?.value(forHTTPHeaderField: "ETag")
        return (data, etag, error)
    }

    func execute<Response: APIResponseProtocol>(uploadRequest: any APIUploadRequestProtocol) async -> (Response?, (any Error)?) {
        let httpBody = uploadRequest.getHttpBody()
        guard !httpBody.isEmpty else {
            let error = NSError(domain: "Networking", code: -1001, userInfo: [NSLocalizedDescriptionKey: "Invalid multipart body"])
            return (nil, error)
        }
        let result = await apiClient.upload(toEndpoint: uploadRequest.endpoint.sanitize(),
                                            headers: uploadRequest.headers,
                                            method: uploadRequest.method,
                                            httpBody: httpBody,
                                            validateResponse: errorParser.parse(response:data:))

        switch result {
        case .success(let value):
            return (Response(with: value), nil)
        case .failure(let error):
            return (nil, error)
        }
    }
}

// MARK: - Endpoint normalization

nonisolated private extension String {

    func sanitize() -> String {
        guard var components = URLComponents(string: self) else { return self }
        components.percentEncodedPath = components.percentEncodedPath.replacingOccurrences(of: "/{2,}", with: "/", options: .regularExpression)
        return components.string ?? self
    }
}
