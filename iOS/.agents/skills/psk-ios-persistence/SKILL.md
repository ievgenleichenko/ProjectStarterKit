---
name: psk-ios-persistence
description: "Implement and review Core Data persistence using DatabaseServiceProtocol and Ponsomizable. Use for managed and plain models, predicates, upserts, relationship synchronization, deletes, isolation, migrations and persistence tests."
---

# Core Data persistence

## Responsibilities

- `Services` owns the shared `DatabaseService`. Inject it into feature services as `any DatabaseServiceProtocol` or a narrow protocol for a related set of records.
- `DatabaseService` owns the persistent container, context, fetches, inserts, saves and deletes. The container name must match the compiled Core Data model. Entity names must match their Swift managed class names because fetches use `String(describing: Model.self)`.
- Each managed model conforms to `Ponsomizable` and converts its own attributes in both directions. Put this conformance in the managed class file or a separate extension. Keep generated property declarations free of custom logic.
- The responsible service owns relationships, ordering and the decision to create, update or remove a record. Return plain Swift models to the view model. Never expose managed objects, contexts or fetch requests above the service layer.
- Both `DatabaseServiceProtocol` and `DatabaseService` are `@MainActor`. Perform the entire fetch, mapping or mutation on the main actor using the container’s `viewContext`. Await network work before starting a write. Never capture a managed object in detached work or hold it across a suspension point.

## 1. Pair a managed model with a plain model

Define the plain Swift value and its Core Data entity in `Application/Core/Database`. For example, an `Account` with a required identifier, an optional display name and optional JSON metadata maps to a `DBAccount` entity with String, optional String and optional Binary Data attributes.

```swift
struct Account: Sendable {

    let identifier: String
    let displayName: String?
    let metadata: [String: String]?
}

extension DBAccount: Ponsomizable {

    func update(from account: Account) {
        identifier = account.identifier
        displayName = account.displayName
        metadata = transform(json: account.metadata)
    }

    func makePlainObject() -> Account {
        Account(identifier: identifier,
                displayName: displayName,
                metadata: transform(data: metadata) as? [String: String])
    }
}
```

Swift infers the associated type `PlainObject` from the two method signatures. Keep the mapping symmetric. Write optional fields even when nil so clearing a value removes the previous stored value. Validate required identifiers before storing. Never synthesize a new identity when reading a row.

Use `transform(json:)` and `transform(data:)` for JSON dictionaries and arrays stored as binary data. Both return nil for nil input. The read helper returns `Any?`, so cast it to the expected shape. Pass only JSON-compatible objects to the write helper. Keep fetching, saving, deletion and relationship traversal out of both mapping methods.

## 2. Read and write individual records

Use explicit managed types to resolve the generic database methods. For example, these methods belong to a main-actor account service.

```swift
@MainActor
final class AccountService {

    private let databaseService: any DatabaseServiceProtocol

    init(databaseService: any DatabaseServiceProtocol) {
        self.databaseService = databaseService
    }

    // MARK: - Public

    func findAccounts() -> [Account] {
        let accounts: [DBAccount] = databaseService.findAll()
        return accounts.map { $0.makePlainObject() }
    }

    func findAccount(identifier: String) -> Account? {
        let account: DBAccount? = databaseService.findFirst(where: predicate(for: identifier))
        return account?.makePlainObject()
    }

    func store(_ account: Account) {
        databaseService.store(where: predicate(for: account.identifier)) { (record: DBAccount) in
            record.update(from: account)
        }
    }

    func deleteAccount(identifier: String) {
        databaseService.deleteAll(from: DBAccount.self, where: predicate(for: identifier))
    }

    // MARK: - Private

    private func predicate(for identifier: String) -> NSPredicate {
        NSPredicate(format: "identifier == %@", identifier)
    }
}
```

- Use `findAll(where:)` for a filtered collection. Define deterministic ordering explicitly. The generic fetch has no sort descriptors.
- `findFirst(where:)` fetches the matches and returns the first. Use a unique predicate. Reserve `findFirst(where: nil)` for an entity with exactly one logical row. Never use it to select the latest record.
- `store(where:fill:)` updates the first match or inserts a new object, runs the fill closure and calls `saveContext()`. A nil predicate can overwrite the first row. Use the same identity and owner constraints for reads, updates and deletes.
- `deleteAll(from:where:)` executes a batch delete and refreshes the context. A nil predicate deletes every row of the entity. Scope user-owned deletes to the owner. Verify affected relationships after deletion.
- Generic fetch failures produce an empty array. A failed lookup can therefore appear to be a missing record. Writes return `Void` and suppress errors. For a workflow that must confirm persistence, expose an explicit nonthrowing result from a dedicated operation and handle fetch and save failures there.

## 3. Save a related graph once

The generic store refreshes objects and saves after each call. For a parent and its children, define a small `@MainActor` protocol accepting and returning plain models. Implement it in `DatabaseService+<Feature>.swift`. Inject that protocol into the feature service. Only the concrete database extension needs `context` and `saveContext()`.

1. Resolve the owner and parent with a scoped predicate. Update the parent or create it with `DBParent(context: context)`. Call `update(from:)` for its attributes.
2. Index the parent’s current children by stable identifier. Reject duplicate incoming IDs before mutating the graph. Reuse a matching managed child or insert it into the same context.
3. Call each child’s `update(from:)`. Synchronize nested relationships before attaching the completed collection. Respect inverse relationships and delete rules.
4. For an authoritative snapshot, remove missing links and delete only children owned exclusively by this parent. A partial update or a single page leaves omitted children intact.
5. Set the final relationships and call `saveContext()` once. Never call the generic store inside the synchronization loop.
6. On read, convert the parent with `makePlainObject()`, map the children separately, sort them by the domain order and attach the plain values. An unordered Core Data relationship supplies no display order.

## 4. Verify persistence

- Use a database protocol double for feature-service tests. Assert the predicate selects the correct owner and verify the values returned to callers.
- Test `update(from:)` followed by `makePlainObject()` on a managed instance in a disposable context. Exercise missing optional values, clearing a previous field, JSON round trips and malformed stored data.
- Store twice with the same identifier and verify a single updated row. Test a second owner, missing lookup, scoped deletion, child reuse, removal and partial updates. Refetch from a fresh context to verify persisted state.
- Use disposable SQLite stores for batch deletes and migrations. Version the model before changing a shipped schema. Preserve identity across renames, backfill required fields and resolve duplicates before adding constraints. Migrate a prior-version fixture and reopen it twice. Check counts, identifiers, relationships and representative values. Never discard the user’s store on migration failure.
- Run `psk-ios-unit-tests` for coverage and `psk-ios-verify` before handoff.
