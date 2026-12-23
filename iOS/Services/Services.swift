final class Services: Sendable {
    
    static let shared = Services()
    
    private init() {}
    
    private let databaseService = DatabaseService()
    
    // MARK: - Public
    
}
