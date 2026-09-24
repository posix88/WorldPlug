---
applyTo: "**/*.swift"
---

# Testing Guidelines — WorldPlug

## Framework: Swift Testing (not XCTest)
All new tests must use the **Swift Testing** framework:
```swift
import Testing

@Suite struct MyTests {
    @Test func describesBehaviour() {
        #expect(1 + 1 == 2)
    }

    @Test("custom display name") func anotherTest() throws {
        let value = try #require(optionalValue)
        #expect(value > 0)
    }
}
```

Never use `XCTestCase`, `XCTAssert*`, `setUp`, or `tearDown` in new test files.

## Parameterised Tests
```swift
@Test(arguments: ["IT", "GB", "US"])
func countryHasNonEmptyName(code: String) {
    let country = Country(code: code, voltage: "230V", frequency: "50Hz", flagUnicode: "")
    #expect(country.name.isEmpty == false)
}
```

## SwiftData in Tests
Always use in-memory stores:
```swift
let config = ModelConfiguration(isStoredInMemoryOnly: true)
let container = try ModelContainer(for: Country.self, Plug.self, configurations: config)
let context = container.mainContext
```

## Test Location
- Unit tests: `Repository/Tests/`
- UI / integration tests: add a new test target if needed (not yet present)

## What to Test
- Repository data loading and relationships
- ViewModel filtering / search logic
- Schema migration stages
- Edge cases: empty data, missing JSON resources, invalid country codes
