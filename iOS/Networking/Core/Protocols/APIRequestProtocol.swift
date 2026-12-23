import Foundation

/// Describes requests that are executed by the service that implements `Networking`.
nonisolated protocol APIRequestProtocol: Sendable {

    var endpoint: String { get }
    var method: HTTPMethod { get }
    var parameters: [String: any Sendable] { get }
    var headers: [String: String] { get }
    var timeoutInterval: TimeInterval { get }
}

nonisolated extension APIRequestProtocol {
    var method: HTTPMethod { .get }
    var parameters: [String: any Sendable] { [:] }
    var headers: [String: String] { [:] }
    var timeoutInterval: TimeInterval { 60 }
}
