import Foundation
import Testing

nonisolated private struct Request: APIRequestProtocol {

    var endpoint = "https://example.invalid//echo?path=a//b"
    var method: HTTPMethod = .get
    var parameters: [String: any Sendable] = [:]
    var headers = ["X-Request": "request"]
    var timeoutInterval: TimeInterval = 12
}

nonisolated private struct Upload: APIUploadRequestProtocol {

    var endpoint = "https://example.invalid/echo"
    let boundaryString = "test"
    var parameters: [String: any Sendable] = ["id": 3]
    var files = [UploadAttachment(data: Data([0, 255]), type: "application/octet-stream", name: "file", filename: "item.bin")]
}

nonisolated private struct Response: APIResponseProtocol {

    let object: [String: String]?
    let items: [[String: Int]]?
    let text: String?
    let empty: Bool

    init(with value: Any?) {
        object = value as? [String: String]
        items = value as? [[String: Int]]
        text = value as? String
        empty = value == nil
    }
}

nonisolated private final class StubProtocol: URLProtocol, @unchecked Sendable {

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        if url.path == "/offline" {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let (status, body) = reply(for: url)
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: ["eTag": "v1"]) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    // MARK: - Private

    private func reply(for url: URL) -> (Int, Data) {
        switch url.path {
        case "/empty":
            return (204, Data())
        case "/denied":
            return (403, Data(#"{"reason":"denied","error_code":12}"#.utf8))
        case "/rejected":
            return (200, Data(#"{"error_code":42}"#.utf8))
        case "/array":
            return (200, Data(#"[{"id":3}]"#.utf8))
        case "/string":
            return (200, Data(#""saved""#.utf8))
        case "/number":
            return (200, Data("123".utf8))
        case "/invalid":
            return (200, Data("invalid".utf8))
        case "/binary":
            return (200, Data([0, 255]))
        case "/cached":
            return (304, Data())
        default:
            return (200, echo(url))
        }
    }

    private func echo(_ url: URL) -> Data {
        let values = ["url": url.absoluteString,
                      "method": request.httpMethod ?? "",
                      "accept": request.value(forHTTPHeaderField: "Accept") ?? "",
                      "type": request.value(forHTTPHeaderField: "Content-Type") ?? "",
                      "app": request.value(forHTTPHeaderField: "X-App") ?? "",
                      "request": request.value(forHTTPHeaderField: "X-Request") ?? "",
                      "timeout": String(request.timeoutInterval),
                      "body": readBody().base64EncodedString()]
        return (try? JSONSerialization.data(withJSONObject: values)) ?? Data()
    }

    private func readBody() -> Data {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(contentsOf: buffer.prefix(count))
        }
        return data
    }
}

@Suite
struct NetworkServiceTests {

    private let session: URLSession
    private let client: APIClient
    private let service: any Networking

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        configuration.urlCache = URLCache(memoryCapacity: 1024 * 1024, diskCapacity: 0)
        session = URLSession(configuration: configuration)
        client = APIClient(session: session, defaultHeaders: ["X-App": "test", "X-Request": "default"])
        service = NetworkService(apiClient: client, errorParser: ServerErrorParser())
    }

    @Test func execute() async {
        let (response, error): (Response?, _) = await service.execute(request: Request())
        #expect(error == nil)
        let object = response?.object
        #expect(object?["url"] == "https://example.invalid/echo?path=a//b")
        #expect(object?["method"] == "GET")
        #expect(object?["body"]?.isEmpty == true)
        #expect(object?["app"] == "test")
        #expect(object?["request"] == "request")
        #expect(object?["timeout"] == "12.0")
        #expect(object?["accept"] == "application/json")
    }

    @Test(arguments: [HTTPMethod.post, .put])
    func executeWithBody(method: HTTPMethod) async {
        let request = Request(method: method, parameters: ["id": 3])
        let (response, error): (Response?, _) = await service.execute(request: request)
        #expect(error == nil)
        #expect(response?.object?["method"] == method.rawValue)
        #expect(response?.object?["type"] == "application/json")
        #expect(response?.object?["body"] == Data(#"{"id":3}"#.utf8).base64EncodedString())
    }

    @Test func executeResponseShapes() async {
        let (array, _): (Response?, _) = await service.execute(request: request("array"))
        let (string, _): (Response?, _) = await service.execute(request: request("string"))
        let (empty, _): (Response?, _) = await service.execute(request: request("empty"))
        #expect(array?.items == [["id": 3]])
        #expect(string?.text == "saved")
        #expect(empty?.empty == true)
    }

    @Test(arguments: ["number", "invalid", "offline"])
    func executeFailure(path: String) async {
        let (response, error): (Response?, _) = await service.execute(request: request(path))
        #expect(response == nil)
        #expect(error != nil)
        if path == "offline" {
            #expect((error as? URLError)?.code == .notConnectedToInternet)
        }
    }

    @Test func executeServerErrors() async {
        let (_, denied): (Response?, _) = await service.execute(request: request("denied"))
        let (_, rejected): (Response?, _) = await service.execute(request: request("rejected"))
        #expect((denied as NSError?)?.code == 403)
        #expect((denied as NSError?)?.userInfo["reason"] as? String == "denied")
        #expect((rejected as NSError?)?.code == 42)
    }

    @Test func executeDownload() async {
        let (bytes, etag, error) = await service.execute(downloadRequest: request("binary"))
        #expect(bytes == Data([0, 255]))
        #expect(etag == "v1")
        #expect(error == nil)
        let (data, _, denied) = await service.execute(downloadRequest: request("denied"))
        #expect(data?.isEmpty == false)
        #expect((denied as NSError?)?.code == 403)
        let (_, _, cached) = await service.execute(downloadRequest: request("cached"))
        #expect((cached as NSError?)?.code == 304)
        let (_, _, success) = await service.execute(downloadRequest: request("rejected"))
        #expect(success == nil)
    }

    @Test func executeUpload() async {
        let upload = Upload()
        let (response, error): (Response?, _) = await service.execute(uploadRequest: upload)
        #expect(error == nil)
        #expect(response?.object?["method"] == "POST")
        #expect(response?.object?["type"] == "multipart/form-data; boundary=----test")
        let body = upload.getHttpBody()
        #expect(response?.object?["body"] == body.base64EncodedString())
        #expect(body.starts(with: Data("------test\r\nContent-Disposition: form-data; name=\"params\"\r\n\r\n".utf8)))
        #expect(body.contains(Data("filename=\"item.bin\"".utf8)))
        let suffix = Data([0, 255]) + Data("\r\n------test--\r\n".utf8)
        #expect(body.suffix(suffix.count) == suffix)
        let (_, emptyError): (Response?, _) = await service.execute(uploadRequest: Upload(endpoint: request("empty").endpoint))
        #expect(emptyError != nil)
    }

    @Test func invalidInput() async {
        let (_, urlError): (Response?, _) = await service.execute(request: Request(endpoint: "file:///tmp"))
        let invalid = Request(method: .post, parameters: ["value": Double.nan])
        let (_, jsonError): (Response?, _) = await service.execute(request: invalid)
        let attachment = UploadAttachment(data: Data(), type: "text/plain", name: "file", filename: "bad\r\nname")
        let (_, uploadError): (Response?, _) = await service.execute(uploadRequest: Upload(files: [attachment]))
        #expect(urlError != nil)
        #expect(jsonError != nil)
        #expect(uploadError != nil)
    }

    @Test func validateBeforeParsing() async {
        let result = await client.call(endpoint: request("invalid").endpoint,
                                       method: .get,
                                       parameters: [:],
                                       headers: [:],
                                       timeoutInterval: 60,
                                       validateResponse: { response, data in
            #expect(response.statusCode == 200)
            #expect(data == Data("invalid".utf8))
            return URLError(.userAuthenticationRequired)
        })
        guard case .failure(let error) = result else {
            Issue.record("Validation must reject the response")
            return
        }
        #expect((error as? URLError)?.code == .userAuthenticationRequired)
    }

    @Test func downloadValidation() async {
        let (bytes, _, error) = await client.download(fromEndpoint: request("binary").endpoint,
                                                      headers: [:],
                                                      validateResponse: { _, data in
            #expect(data == nil)
            return URLError(.cancelled)
        })
        #expect(bytes == Data([0, 255]))
        #expect((error as? URLError)?.code == .cancelled)
    }

    @Test func clearCache() async throws {
        let cache = try #require(session.configuration.urlCache)
        let first = try #require(URL(string: request("first").endpoint))
        let second = try #require(URL(string: request("second").endpoint))
        for url in [first, second] {
            let response = URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
            cache.storeCachedResponse(CachedURLResponse(response: response, data: Data([1])), for: URLRequest(url: url))
        }
        #expect(cache.cachedResponse(for: URLRequest(url: first)) != nil)
        await client.clearCache(forEndpoint: first.absoluteString)
        #expect(cache.cachedResponse(for: URLRequest(url: first)) == nil)
        #expect(cache.cachedResponse(for: URLRequest(url: second)) != nil)
        await client.clearCache()
        #expect(cache.cachedResponse(for: URLRequest(url: second)) == nil)
    }

    // MARK: - Private

    private func request(_ path: String) -> Request {
        Request(endpoint: "https://example.invalid/\(path)")
    }
}
