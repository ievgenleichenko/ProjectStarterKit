# Account list example

This example shows how to wire a SwiftUI module with a navigation controller and a shared service.

## 1. Construction

In `Core/Modules/Modules.swift`, `Modules` holds `private let services = Services.shared`. The caller supplies a navigation controller. The method returns a configured controller.

```swift
@MainActor
func makeAccountsListModule(navigationController: UINavigationController) -> UIViewController {
    let router = AccountsListRouter(navigationController: navigationController)
    let viewModel = AccountsListViewModel(router: router, accountService: services.makeAccountService())
    let view = AccountsListView(viewModel: viewModel)
    let viewController = AccountsHostingController(rootView: view)

    return viewController
}
```

`AccountsHostingController` is a UIHostingController subclass. This module passes a navigation controller into the router at initialization. Other modules create a router first and connect its weak `viewController` after creating the hosting controller.

## 2. Service lifetime and data

In `Core/Services/Services.swift`, `makeAccountService()` returns the shared account service. Keep the shared service in `Services` so its state survives screen transitions.

The list uses the synchronous `findAccounts()` method of `AccountServiceProtocol`. The implementation in `Core/Services/AccountService/AccountService.swift` reads the local database and converts managed records immediately.

```swift
func findAccounts() -> [Account] {
    let dbAccounts: [DBAccount] = databaseService.findAll()
    return dbAccounts.map { $0.makePlainObject() }
}
```

Run the fetch and mapping on `@MainActor`. Inject `any DatabaseServiceProtocol` into the account service. Implement `Ponsomizable` on `DBAccount` as described in `psk-ios-persistence`.

## 3. View model

`AccountsListViewModel.swift` holds both protocol dependencies and prepares its initial state during construction.

```swift
@MainActor
class AccountsListViewModel: ObservableObject {

    @Published private(set) var accounts: [Account] = []

    private let router: any AccountListRouterProtocol
    private let accountService: any AccountServiceProtocol

    init(router: any AccountListRouterProtocol, accountService: any AccountServiceProtocol) {
        self.router = router
        self.accountService = accountService

        updateAccounts()
    }

    // MARK: - Public

    func showAccountInfo(_ account: Account) {
        router.openAccountInfo(account)
    }

    func viewDidAppear() {
        updateAccounts()

        if accounts.isEmpty {
            router.hide()
        }
    }

    // MARK: - Private

    private func updateAccounts() {
        accounts = accountService.findAccounts()
    }
}
```

The appearance callback reads the accounts again. This is where this particular feature decides to leave the list if it is empty. `Modules` and the view make no such decision.

## 4. SwiftUI events

`AccountsListView.swift` receives the concrete instance created by `Modules.shared`.

```swift
@ObservedObject private var viewModel: AccountsListViewModel

init(viewModel: AccountsListViewModel) {
    self.viewModel = viewModel
}
```

Its `.onAppear` calls `viewModel.viewDidAppear()`. Its `ForEach` renders `viewModel.accounts`. The row tap forwards the selected account to `viewModel.showAccountInfo(account)`. The view never reaches into the database or constructs the detail screen.

## 5. Navigation

The implementation in `AccountsListRouter.swift` conforms to `AccountListRouterProtocol`.

```swift
func openAccountInfo(_ account: Account) {
    let viewController = Modules.shared.makeAccountDetailModule(for: account, navigationController: navigationController)
    navigationController?.pushViewController(viewController, animated: true)
}

func hide() {
    navigationController?.popViewController(animated: true)
}
```

Store the navigation controller weakly. The navigation stack retains the hosting controller, which owns the view model and its router.

## 6. What to test

- Inject an account service double and confirm the initial list comes from it. Change its returned accounts and invoke the appearance callback. Check the new published value.
- Have the service return an empty list on appearance. Confirm the mock router receives `hide()`. Check initialization separately because the initializer only refreshes the list.
- Pass an account to `showAccountInfo(_:)` and check the router receives that account. Test the actual push and pop through the UI.
- In the service test, inject a database double and check the mapping from stored records to plain models. This belongs below the view-model boundary.
