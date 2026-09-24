---
applyTo: "WorldPlug/Sources/**/*.swift"
---

# SwiftUI + MVVM — WorldPlug App Target

## Feature Structure
Every feature lives in its own folder under `WorldPlug/Sources/<Feature Name>/` and contains:
- `<Feature>View.swift` — SwiftUI view, layout only
- `<Feature>ViewModel.swift` — `@Observable @MainActor final class` with all business logic
- A `<Feature>ViewModelType` protocol listing the public API

## Views
- Views must be structs conforming to `View`
- Keep `body` short — extract subviews and helper `@ViewBuilder` functions
- Pass `ModelContext` at init time; never reach into the environment for it
- Use `#Preview` macro with an in-memory `ModelContainer` for all previews

## ViewModels
```swift
@Observable
@MainActor
final class ExampleViewModel: ExampleViewModelType {
    @ObservationIgnored private var modelContext: ModelContext

    var items: [Item] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchData()
    }

    func fetchData() {
        // ...
    }
}
```

## Navigation
- Use `NavigationStack(path: $path)` with a typed `NavigationPath`
- Register destinations with `.navigationDestination(for: ModelType.self)`
- Navigate by appending to `path` — never use `NavigationLink(destination:)`

## Design System
- Spacing: use `CGFloat` extension values in `Spacing.swift` (`.xs`, `.sm`, `.md`, `.lg`, `.xl`, `.xxl`)
- Icons: use `SFSymbols` enum for all SF Symbol names
- Card UI: use the `Card` view modifier from `UI Components/Card.swift`

## Accessibility
- Every interactive element must have `.accessibilityLabel` and `.accessibilityHint`
- Use the `Accessibility` string catalog for all accessibility strings
- Group related elements with `.accessibilityElement(children: .combine)`
