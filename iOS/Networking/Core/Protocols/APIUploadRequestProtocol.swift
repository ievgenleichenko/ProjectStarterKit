import Foundation

nonisolated protocol APIUploadRequestProtocol: APIRequestProtocol {
    var files: [UploadAttachment] { get }
    var boundaryString: String { get }
    var uploadHeaders: [String: String] { get }
}

nonisolated extension APIUploadRequestProtocol {

    var uploadHeaders: [String: String] { ["Content-Type": "multipart/form-data; boundary=----\(boundaryString)"] }
    var files: [UploadAttachment] { [] }
    var method: HTTPMethod { .post }
    var headers: [String: String] { uploadHeaders }
}

// MARK: - Multipart body

nonisolated extension APIUploadRequestProtocol {

    func getHttpBody() -> Data {
        let files = self.files
        let parameters = self.parameters
        let boundaryString = self.boundaryString
        guard !boundaryString.isEmpty, boundaryString.utf8.count <= 66,
              boundaryString.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0)) }),
              files.allSatisfy({ $0.hasValidFields }) else {
            return Data()
        }
        var body = Data()

        body.append(string: "------\(boundaryString)\r\n")
        body.append(string: "Content-Disposition: form-data; name=\"params\"\r\n\r\n")

        guard JSONSerialization.isValidJSONObject(parameters),
              let jsonData = try? JSONSerialization.data(withJSONObject: parameters, options: [.prettyPrinted]) else {
            return Data()
        }
        body.append(jsonData)
        body.append(string: "\r\n")

        files.forEach { uploadAttachment in
            body.append(string: "------\(boundaryString)\r\n")
            body.append(string: "Content-Disposition: form-data; name=\"\(uploadAttachment.name)\"; filename=\"\(uploadAttachment.filename)\"\r\n")
            body.append(string: "Content-Type: \(uploadAttachment.type)\r\n\r\n")
            body.append(uploadAttachment.data)
            body.append(string: "\r\n")
        }

        body.append(string: "------\(boundaryString)--\r\n")

        return body
    }
}

nonisolated private extension Data {

    mutating func append(string: String) {
        if let data = string.data(using: String.Encoding.utf8, allowLossyConversion: true) {
            append(data)
        }
    }
}

@objc nonisolated final class UploadAttachment: NSObject, Sendable {
    let data: Data
    @objc let type: String
    @objc let name: String
    @objc let filename: String

    var hasValidFields: Bool {
        [name, filename, type].allSatisfy { field in
            !field.isEmpty && field.rangeOfCharacter(from: .controlCharacters) == nil && !field.contains("\"") && !field.contains("\\")
        }
    }

    @objc init(data: Data, type: String, name: String, filename: String) {
        self.data = data
        self.type = type
        self.name = name
        self.filename = filename
    }
}
