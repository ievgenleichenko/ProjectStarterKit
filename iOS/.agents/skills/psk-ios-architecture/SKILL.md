---
name: psk-ios-architecture
description: "Design, implement or review service-oriented MVVM with a router in SwiftUI and UIKit. Use for screen modules, layer boundaries, Modules and Services wiring, data ownership, isolation and navigation."
---

# Architectural pattern - service oriented MVVM (Router)

App should be divided into modules: typically, 1 screen equals 1 module, but this rule is not strict (complex views/cells can be implemented as an individual module as well).
Each module consists of:

**View Controller + xib or SwiftUI view**: UI layer of the module. On one hand, it’s as thin as possible (all and any user action is delegated to the view model). On the other hand, view controller decides HOW to present the data (custom views, alerts etc), as well as initiates the module lifecycle (via `viewDidLoad/Appear/Disappear` methods). Needs to be `@MainActor` (SwiftUI views are main actors by default).

**View Model**: serves as data source for the view; accepts user input and processes user actions. The most prominent tasks of the view model is to request data from outside (backend/db/user defaults etc) via the service layer and to prepare them for display by the view controller (formatting, localization etc). Needs to be `@MainActor`. View model also provides i18n'ed strings for the view (even though it feels like view's responsibility, sometimes there's logic behind building strings; so, it was decided to always do it in the view model for consistency).

Public view-model methods handling user actions are synchronous. Use `Task {}` inside them for async work. Private functions can be sync or async. For appearance-bound loading the view may call an async method directly.

```swift
.task { await viewModel.loadItems() }
```

Await the service directly in that method so cancellation propagates. Never start a second load in `.onAppear`.

**Router**: performs navigation between modules. Needs to be `@MainActor`.

**Cells (.swift + .xib)** (if any): are a part of the module. If the same cell is reused in other modules, it should be moved to some folder upwards the hierarchy. If the cell is complex, it can be implemented as a module itself. In simpler cases, it’s just a single .swift file (+ .xib).

The whole **Model** layer is represented by the number of services each of which is dedicated to a single task.

### Relations between module parts:

- View controller / SwiftUI view strongly references view model
- View model never retains the view. It provides a number of `@Published` properties (for SwiftUI) or `Publisher`s (for view controllers) which reactively update the view.
- View model strongly references router (hidden behind `<_ModuleName_RouterProtocol>` protocol)
- View model strongly references services (each hidden behind protocol)
- Router can only weakly reference view controller, if needed (property type can be `UIViewController`)

Use a weak delegate for controller callbacks. Call `Modules.shared` to assemble a screen. In `Modules.swift`, use the private `services` property backed by `Services.shared`. Keep the assembly method on the main actor.

```swift
extension Modules {

    @MainActor
    func makeSettingsModule() -> UIViewController {
        let router = SettingsRouter()
        let viewModel = SettingsViewModel(router: router, settings: services.makeSettingsService())
        let viewController = SettingsViewController(viewModel: viewModel)

        viewModel.viewDelegate = viewController
        router.viewController = viewController

        return viewController
    }
}
```

Define service creation methods in `Services.swift`. Return a protocol so tests can inject a double.

```swift
extension Services {

    func makeSettingsService() -> any SettingsServiceProtocol {
        SettingsService()
    }
}
```

`Modules.shared` and `Services.shared` are the only singletons. Share a service by passing the same instance between modules or storing it as a property of `Services`. Inject dependencies through initializers. Keep singleton access out of views and view models.

# Swift 6 Concurrency

Use an actor for shared mutable service state. Never put computed or lazy properties on service actors. Never force service work onto the main actor with `Task { @MainActor in ... }`. Use an actor protocol so callers and test doubles share the isolation contract.

```swift
protocol SettingsServiceProtocol: Actor {

    func isEnabled() -> Bool
}

actor SettingsService {

    private var enabled = false
}

extension SettingsService: SettingsServiceProtocol {

    func isEnabled() -> Bool {
        enabled
    }
}
```

Actors are `Sendable` by default. Await isolated service methods from the main-actor view model. Keep formatting, localization and navigation on that actor.

# Unit testing

- Test view models and services thoroughly. Cover the happy path, errors, boundary conditions and unexpected inputs.
- Exercise SwiftUI views, view controllers and navigation through UI tests. Keep branching decisions in the view model and assert router calls with a mock.
- Mock service dependencies. Keep unit tests isolated and deterministic.

The folder structure of the tests should mirror that of the main project. Same goes with the folder structure of mocks and stubs.


See [the account list example](references/module.md) for SwiftUI hosting, published state and routing.

## Task Completion

- When everything is ready, ask yourself **"Would senior iOS engineer approve this?"** If not, iterate until the code meets that standard.
- Before considering any coding task complete, invoke `psk-ios-verify`. Rerun affected checks after every fix.
