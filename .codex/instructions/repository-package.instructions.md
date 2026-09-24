---
applyTo: "Repository/**/*.swift"
---

# Repository Package — SwiftData Models

## Package Conventions
- Swift tools version: 6.1, platforms: iOS 17+, macOS 14+
- All public types must have explicit access control modifiers
- No UIKit or SwiftUI imports — the package is platform-agnostic for testability

## Model Design
- `@Model` classes are `public final class` inside a `VersionedSchema` enum extension
- Always use `@Attribute(.unique)` for natural keys (e.g. `code` on `Country`)
- Use `@Transient` for lazy/derived properties that should not be stored
- Relationships are bidirectional: both sides must be appended when linking

## Schema Versioning
When changing any model property:
1. Copy the current schema into a new `SchemaVN+1` enum
2. Update `Repository.swift` typealiases to point to the new version
3. Add a `MigrationStage` inside `MigrationPlan.stages` (lightweight or custom)
4. Bump `versionIdentifier` to `Schema.Version(N+1, 0, 0)`

```swift
enum SchemaV5: VersionedSchema {
    static let versionIdentifier = Schema.Version(5, 0, 0)
    static let models: [any PersistentModel.Type] = [Country.self, Plug.self]
}
```

## Data Seeding
- `Repository.preloadData()` seeds from bundled JSON on first launch (guard on count == 0)
- JSON decodable helpers (`CountryDecodable`, `PlugDecodable`) are separate from `@Model` classes

## Testing the Package
```swift
import Testing
import SwiftData
@testable import Repository

@Suite struct RepositoryTests {
    @Test func seedsDataOnFirstCall() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Country.self, Plug.self, configurations: config)
        await Repository.preloadData() // requires @MainActor context
        let count = try container.mainContext.fetchCount(FetchDescriptor<Country>())
        #expect(count > 0)
    }
}
```
