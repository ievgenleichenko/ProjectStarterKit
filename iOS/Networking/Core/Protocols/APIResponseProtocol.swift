import Foundation

/// Describes responses returned by the service that implements `Networking`.
///
/// The implementation can have any number of additional fields, each of which could be initialized after parsing the received value.
nonisolated protocol APIResponseProtocol: Sendable {

    init(with value: Any?)
}
