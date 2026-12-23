---
name: psk-swiftui
description: "Reference patterns and conventions for SwiftUI in the iOS app. Invoke when creating, modifying, or extending any SwiftUI view or component \u2014 new Views, Custom UI components, nested cells, ViewModifiers, or view extensions."
---

# SwiftUI Reference

Apply all rules and patterns below whenever you write or modify SwiftUI code.

---

## Annotated View Template

```swift
import SwiftUI

struct FeatureView: View {

    // Public properties first (no MARK), then private (no MARK)
    // @ObservedObject VM always first; theme always second
    @ObservedObject private var viewModel: FeatureViewModel
    private let theme: Theme?

    // @State for local UI state only (keyboard, toggles, animation triggers)
    @State private var isPresented = false

    init(viewModel: FeatureViewModel, theme: Theme?) {
        self.viewModel = viewModel
        self.theme = theme
    }

    var body: some View {
        // If there is a full-screen background, always ZStack: full-screen background first, then content and progress hud (if needed)
        // If there is no full-screen background, body can be just the content view without ZStack
        ZStack {
            backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                if viewModel.showsBanner {
                    bannerView
                }

                contentView
            }

            if viewModel.isLoading {
                ProgressView()
            }
        }
        .task { await viewModel.loadItems() }
        .alert(viewModel.alertTitle, isPresented: $isPresented) {
            Button(viewModel.cancelTitle, role: .cancel) {}
        }
    }

    // MARK: - Private

    // Extract sub-views to named computed properties — max 3 nesting levels in body
    private var bannerView: some View {
        Text(viewModel.bannerTitle)
    }

    private var contentView: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.items) { item in
                    itemRow(item)
                }
            }
        }
    }

    // Functions are fine for parameterized sub-views
    private func itemRow(_ item: Item) -> some View {
        ItemCell(item: item, theme: theme)
    }

    // MARK: Colors
    // ALL theme-derived Color/UIColor properties go here, always last in Private

    private var backgroundColor: Color {
        Color(uiColor: theme?.background ?? .systemBackground)
    }

    private var foregroundColor: Color {
        Color(uiColor: theme?.foreground ?? .label)
    }
}

// MARK: - Constants

private extension FeatureView {

    private var horizontalPadding: CGFloat { 16 }
    private var verticalPadding: CGFloat { 12 }
}
```

**Key structural rules:**
- Empty line between type declaration and first property; same for extensions
- Properties before init, functions after init
- Inside `// MARK: - Private`, order is: sub-views (computed props / funcs returning `some View`) first, then `// MARK: Colors`, then `// MARK: Fonts` (if present), then `// MARK: Helpers` last containing all non-view helper functions. Don't leave a non-view helper func loose at the top of Private — give it the `// MARK: Helpers` section.
- **Do NOT extract single-use layout literals into constants.** A one-off padding, spacing, size, corner radius, or line width stays inline (`.padding(16)`, `.frame(width: 16, height: 16)`, `cornerRadius: 24`). Extract a named constant only when the *same logical value* is referenced from 2+ places such that changing it should change all of them together — not merely because the same number appears more than once. Two unrelated `24`s that happen to match are still two inline literals, not one shared constant.
- If genuinely shared constants are needed, group them in a `// MARK: - Constants` private extension at the bottom of the file; no `enum Constants`
- Constants should be private instance vars, not static, to allow for different values in different contexts (e.g. horizontal vs vertical padding); static constants are used if they are used in static functions.

---

## Nested View Template (in separate file or at bottom)

```swift
// MARK: - ItemCell

extension FeatureView {

    struct ItemCell: View {

        private let item: Item
        private let theme: Theme?
        // Builder-modifier state: default values set here
        private var isSelected = false
        private var isHighlighted = false

        init(item: Item, theme: Theme?) {
            self.item = item
            self.theme = theme
        }

        var body: some View {
            HStack {
                // ...
            }
            .background(backgroundColor)
        }

        // MARK: - Modifiers
        // Builder modifiers go between init and MARK: - Private

        func isSelected(_ selected: Bool) -> Self {
            var copy = self
            copy.isSelected = selected
            return copy
        }

        func isHighlighted(_ highlighted: Bool) -> Self {
            var copy = self
            copy.isHighlighted = highlighted
            return copy
        }

        // MARK: - Private

        // MARK: Colors

        private var backgroundColor: Color {
            Color(uiColor: theme?.surface ?? .secondarySystemBackground)
        }
    }
}
```

---

## State & Bindings

| Wrapper | Use for |
|---|---|
| `@ObservedObject` | ViewModel only — never for other reference types |
| `@State` | Local UI state: keyboard visibility, scroll offset, animation triggers, modal presentation flags |
| `@Binding` | State owned by parent, passed down to child |
| `@Environment(\.dismiss)` | Navigation dismissal inside a presented view |

**Never use:**
- `@StateObject` — VMs are always injected via `init`, never created inside a view
- `@EnvironmentObject` — not used in this codebase

---

## Theme Integration

Always accept `theme: Theme?`. Never hardcode colors.
Define semantic colors in `Core/Theme`. The examples use a theme with UIKit colors and system fallbacks.

```swift
// Color from theme with UIKit fallback
private var backgroundColor: Color {
    Color(uiColor: theme?.background ?? .systemBackground)
}

// UIColor directly (e.g. for UIKit bridging)
private var refreshTintColor: UIColor {
    theme?.foreground ?? .label
}

```

Only colors and fonts are grouped under `// MARK: Colors` / `// MARK: Fonts`. Other theme-derived properties (e.g. image names, booleans), computed properties or helper functions that do not produce View, should be placed under `// MARK: Helpers`, which comes *after* `// MARK: Colors` / `// MARK: Fonts`. A non-view private func (e.g. an animation trigger like `resetProgress()`) goes under `// MARK: Helpers` — never loose at the top of `// MARK: - Private` alongside the sub-views.

---

## Composition Patterns

**ZStack background** — always wrap body if a component has a full-height background:
```swift
var body: some View {
    ZStack {
        backgroundColor.ignoresSafeArea()
        // content
    }
}
```

**Type erasure for conditional view types** — always use the extension, never construct directly:
```swift
// ✅
someView.erasedToAnyView()

// ❌
AnyView(someView)
```

**Builder modifiers** on structs:
```swift
func withState(_ state: Bool) -> Self {
    var copy = self
    copy.state = state
    return copy
}
```

Define the type-erasure helper once in `View+TypeErasure.swift`.

```swift
extension View {

    func erasedToAnyView() -> AnyView {
        AnyView(self)
    }
}
```

## Rules

Things that don't fit a template:

- **No `Group {}`** — use `VStack(spacing: 0)` when grouping is needed
- **No `@ViewBuilder` on computed properties** — use a named `struct` or a function returning `some View`
- **No raw `AnyView(...)`** — always `.erasedToAnyView()`
- **Inline single-use layout literals; extract only genuinely shared values** — a one-off padding/spacing/size/corner-radius stays inline. Pull a value into `// MARK: - Constants` only when the same logical value is reused in 2+ places (changing it must change all). Don't create a named constant per literal "for cleanliness" — it adds indirection and reads worse.
- **No `GeometryReader`** unless absolutely required (causes extra layout passes, breaks hints)
- **Max 3 nesting levels in `body`** — extract deeper content to private computed properties or nested structs
- **No `default` in exhaustive enum switches** — list all cases explicitly
- **No force unwraps** — not even in Previews; use optional chaining or `?? fallback`
- **No `+=` / `+` on arrays** — `.append()` / `.append(contentsOf:)`
- **Line limit: 150 characters**, 4-space indentation (enforced by SwiftLint)
- **Wrapped calls and view initializers:** the first argument stays on the opening-bracket line, later arguments align under it, and `)` closes on the last argument's line. Never start an argument on the line after `(`, never start a line with `)` — shorten a long receiver with a local `let` instead.
- **Comments describe the code as written.** No clause about what it is not, what it replaced, what another implementation would do, or why it changed ("rather than…", "instead of…", "used to…"). Keep only the fact that justifies the code; the rest belongs in the commit message.
- If Swiftlint complains about closure length or function length in views, it is permitted to //swiftlint:disable the specific rule for that function, but only after confirming that extracting subviews or functions is not possible or would not improve readability
