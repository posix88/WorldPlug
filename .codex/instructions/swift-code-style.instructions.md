---
applyTo: "**/*.swift"
---

# Swift Code Style — WorldPlug

## Formatting
All Swift files must pass SwiftFormat with the repo-root `.swiftformat` config before merging.

- 4-space indentation, max 130-character line width
- K&R braces, trailing closures, no semicolons
- `--self init-only`: add `self.` only inside `init`, nowhere else
- Import statements sorted alphabetically, one per line
- `MARK: -` comments to separate logical sections

## Naming
- Types: `UpperCamelCase` — `CountriesListViewModel`, `SchemaV4`
- Functions/properties: `lowerCamelCase`
- Constants: `lowerCamelCase` static `let` inside enums (e.g. `LocalizationKeys`)
- Protocol for ViewModel: `XxxViewModelType` alongside `XxxViewModel`

## Concurrency (Swift 6 strict)
- Annotate ViewModels `@Observable @MainActor final class`
- Annotate all UI-touching functions with `@MainActor` where not inherited
- Use `async/await` — never `DispatchQueue` or callbacks in new code
- Use `@preconcurrency import` only for pre-Swift-6 modules

## SwiftData
- All `@Model` types live in the `Repository` package — never in the app target
- Always version schemas; increment `SchemaVN` and add migration stages
- Use `@Transient` for computed/lazy properties that must not be persisted
- Fetch with explicit `SortDescriptor` inside `FetchDescriptor`

## Localization
- Use `String(localized: "key")` — **never** `NSLocalizedString`
- Keys are `static let` constants in `LocalizationKeys` enum
- Add accessibility strings to the `Accessibility` catalog

## Testing
- Framework: Swift Testing (`import Testing`)
- Use `@Suite`, `@Test`, `#expect`, `#require`
- In-memory SwiftData: `ModelConfiguration(isStoredInMemoryOnly: true)`
