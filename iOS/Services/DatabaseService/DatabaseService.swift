import Foundation
@preconcurrency import CoreData

@MainActor
protocol DatabaseServiceProtocol {
    
    /// Finds all objects of the specified type in the database.
    func findAll<Model: NSManagedObject>() -> [Model]
    
    /// Finds all objects of the specified type that satisfy the `predicate`.
    func findAll<Model: NSManagedObject>(where predicate: NSPredicate?) -> [Model]
    
    /// Finds all objects of the specified type that satisfy the `predicate` and returns the first one
    func findFirst<Model: NSManagedObject>(where predicate: NSPredicate?) -> Model?
    
    /// Saves object of the specified type in the database.
    ///
    /// If the object which satisfied the predicate already exists in the datase, it is updated. Otherwise, new object is created.
    ///
    /// - Parameters:
    ///   - predicate: predicate for the object look-up. If the predicate is `nil`, the first object of the specified type will be considered as a match.
    ///   - fill: the closure where the caller can update object's fields.
    func store<Model: NSManagedObject>(where predicate: NSPredicate?, fill: (Model) -> Void)
    
    /// Deletes all objects of the specified type which satisfy predicate. If `predicate` is `nil`, deletes all the objects.
    func deleteAll<Model: NSManagedObject>(from objectType: Model.Type, where predicate: NSPredicate?)
}

@MainActor
final class DatabaseService {
    
    var context: NSManagedObjectContext {
        persistentContainer.viewContext
    }
    
    private var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "Nutrihive")
        
        // encrypt core data contents
        // FileProtectionType.complete means that core data contents will be encrypted at all times when the device is locked
        container.persistentStoreDescriptions.forEach { storeDescription in
            storeDescription.setOption(FileProtectionType.complete as NSObject, forKey: NSPersistentStoreFileProtectionKey)
        }
        
        container.loadPersistentStores(completionHandler: { storeDescription, error in
            if let error = error as NSError? {
                // do nothing
            } else {
                // we do not want to allow backups for this
                var resourceValues = URLResourceValues()
                resourceValues.isExcludedFromBackup = true
                do {
                    try storeDescription.url?.setResourceValues(resourceValues)
                } catch let error {
                    // do nothing
                }
            }
        })
        return container
    }()
    
    init() {
        // do nothing
    }
    
    // MARK: - Public
    
    // not part of protocol, needed for extensions
    
    func saveContext() {
        guard context.hasChanges else { return }
        
        do {
            try context.save()
        } catch {
            // do nothing
        }
    }
    
    // MARK: - Private
    
    private func update<Model: NSManagedObject>(dbObject: Model, fill: (Model) -> Void) {
        context.refreshAllObjects()
        fill(dbObject)
        saveContext()
    }
    
    private func create<Model: NSManagedObject>(_ fill: (Model) -> Void) {
        let object = Model(context: context)
        context.refreshAllObjects()
        fill(object)
        saveContext()
    }
}

// MARK: - DatabaseProtocol

@MainActor
extension DatabaseService: DatabaseServiceProtocol {
    
    func findFirst<Model: NSManagedObject>(where predicate: NSPredicate?) -> Model? {
        let results: [Model] = findAll(where: predicate)
        return results.first
    }
    
    func findAll<Model: NSManagedObject>() -> [Model] {
        findAll(where: nil)
    }
    
    func findAll<Model: NSManagedObject>(where predicate: NSPredicate?) -> [Model] {
        let fetchRequest = NSFetchRequest<Model>(entityName: String(describing: Model.self))
        fetchRequest.predicate = predicate
        return (try? context.fetch(fetchRequest)) ?? []
    }
    
    func store<Model: NSManagedObject>(where predicate: NSPredicate?, fill: (Model) -> Void) {
        if let model: Model = findFirst(where: predicate) {
            update(dbObject: model, fill: fill)
        } else {
            create(fill)
        }
    }
    
    func deleteAll<Model: NSManagedObject>(from objectType: Model.Type, where predicate: NSPredicate?) {
        let fetchRequest: NSFetchRequest<Model> = (NSFetchRequest(entityName: String(describing: objectType.self)))
        fetchRequest.predicate = predicate
        if let formatter = fetchRequest as? NSFetchRequest<NSFetchRequestResult> {
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: formatter)
            _ = try? context.execute(deleteRequest)
            context.refreshAllObjects()
        }
    }
}
