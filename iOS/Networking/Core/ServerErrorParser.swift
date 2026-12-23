import Foundation

nonisolated struct ServerErrorParser: APIErrorParsing {

    func parse(response: HTTPURLResponse, data: Data?) -> (any Error)? {
        if !isSuccessStatusCode(response.statusCode) {
            let errorInfo = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            return NSError(domain: "Networking", code: response.statusCode, userInfo: errorInfo)
        }

        // sometimes information about the error can come inside json
        if let error = parseError(in: data) {
            return error
        }

        return nil
    }

    // MARK: - Private

    private func isSuccessStatusCode(_ statusCode: Int) -> Bool {
        (200..<300) ~= statusCode
    }

    private func parseError(in data: Data?) -> NSError? {
        guard let data = data,
              !data.isEmpty,
              let json = try? JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any] else {
            return nil
        }

        // json contains custom error code
        if let errorCode = json["error_code"] as? Int {
            return NSError(domain: "Networking", code: errorCode, userInfo: nil)
        }

        return nil
    }
}
