import Foundation

extension Dictionary {
    
    subscript(jsonDictionary key: Key) -> [String: Sendable]? {
        get {
            self[key] as? [String: Sendable]
        }
        set {
            self[key] = newValue as? Value
        }
    }
    
    subscript(jsonArray key: Key) -> [[String: Sendable]]? {
        get {
            self[key] as? [[String: Sendable]]
        }
        set {
            self[key] = newValue as? Value
        }
    }
    
    subscript(string key: Key) -> String? {
        get {
            self[key] as? String
        }
        set {
            self[key] = newValue as? Value
        }
    }
    
    subscript(bool key: Key) -> Bool? {
        get {
            self[key] as? Bool ?? (self[key] as? NSNumber)?.boolValue
        }
        set {
            self[key] = newValue as? Value
        }
    }
    
    subscript(int key: Key) -> Int? {
        get {
            self[key] as? Int
        }
        set {
            self[key] = newValue as? Value
        }
    }
    
    subscript(double key: Key) -> Double? {
        get {
            self[key] as? Double
        }
        set {
            self[key] = newValue as? Value
        }
    }

    subscript(timeInterval key: Key) -> TimeInterval? {
        get {
            self[key] as? TimeInterval
        }
        set {
            self[key] = newValue as? Value
        }
    }
}
