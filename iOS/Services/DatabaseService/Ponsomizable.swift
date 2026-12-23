import Foundation

/// Database models should implement this protocol to support conversion to and from plain objects
///
/// Database objects should not be used in app layers higher than services
///
/// Objects' relationships (if any) should be managed by responsible services
protocol Ponsomizable {
    associatedtype PlainObject
    
    func update(from object: PlainObject)
    func makePlainObject() -> PlainObject
}

extension Ponsomizable {
    func transform(json: Any?) -> Data? {
        guard let json = json else { return nil }
        let data = try? JSONSerialization.data(withJSONObject: json, options: [])
        return data
    }

    func transform(data: Data?) -> Any? {
        guard let data = data else { return nil }
        let json = try? JSONSerialization.jsonObject(with: data, options: [])
        return json
    }
}
