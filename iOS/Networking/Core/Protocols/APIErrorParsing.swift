import Foundation

nonisolated protocol APIErrorParsing: Sendable {

    /// Parses received response and data to detect if an error occurred.
    /// - Parameters:
    ///   - response: response received from the remote server.
    ///   - data: data received from the remote server.
    /// - Returns: detected error, or nil.
    func parse(response: HTTPURLResponse, data: Data?) -> (any Error)?
}
