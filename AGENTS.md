# AGENTS.md — ForgeCAD

Coding guidelines for agentic AI agents working in this repository.

---

## Project Overview

**ForgeCAD** is an iPad-only CAD application built with **Swift 5.9 + SwiftUI + Metal**.
It uses **XcodeGen** (`project.yml`) to generate the Xcode project from a YAML spec.
There is no Node.js, no npm, and no TypeScript in this project.

- **Language**: Swift 5.9 + Objective-C++ (OCCT bridge)
- **UI Framework**: SwiftUI (`@Observable` macro pattern)
- **Rendering**: Metal / MetalKit
- **Deployment Target**: iOS 17.0, iPad only
- **C++ Interop**: C++17 (for OpenCascade bridge)

---

## Build, Lint & Test Commands

### Prerequisites

```bash
# Regenerate Xcode project after changing project.yml
xcodegen generate
```

Always run `xcodegen generate` after editing `project.yml` before building.

### Build

```bash
# Debug build (simulator)
xcodebuild -scheme ForgeCAD -destination 'platform=iOS Simulator,name=iPad Pro (12.9-inch) (6th generation)' build

# Release build
xcodebuild -scheme ForgeCAD -configuration Release build
```

### Test

```bash
# Run entire test suite
xcodebuild -scheme ForgeCAD -destination 'platform=iOS Simulator,name=iPad Pro (12.9-inch) (6th generation)' test

# Run a single test class
xcodebuild -scheme ForgeCAD -destination 'platform=iOS Simulator,name=iPad Pro (12.9-inch) (6th generation)' test -only-testing:ForgeCADTests/ConstraintSolverTests

# Run a single test method
xcodebuild -scheme ForgeCAD -destination 'platform=iOS Simulator,name=iPad Pro (12.9-inch) (6th generation)' test -only-testing:ForgeCADTests/ConstraintSolverTests/testParallelLines
```

### Lint

No SwiftLint or SwiftFormat is currently configured. Follow Swift API Design Guidelines by convention. If you add SwiftLint, add a `.swiftlint.yml` at the repo root.

---

## Repository Structure

```
ForgeCAD/
├── project.yml                  # XcodeGen config — source of truth for project settings
├── ForgeCAD/                    # Main app target
│   ├── App/                     # Entry point: ForgeCADApp.swift, ContentView.swift
│   ├── Core/
│   │   ├── Commands/            # Undo/redo command pattern (CADCommand protocol)
│   │   ├── Document/            # CADDocument, FeatureTree, Feature protocol
│   │   └── Geometry/            # BRepBody, PrimitiveGenerator
│   ├── Sketch/                  # 2D sketch system + constraint solver
│   ├── Rendering/               # Metal GPU rendering pipeline
│   ├── UI/                      # SwiftUI views (FeatureTreeView, Toolbar, etc.)
│   ├── Input/                   # Apple Pencil + gesture handling
│   ├── Export/                  # STL / OBJ export
│   └── Bridge/                  # Swift ↔ Objective-C++ bridge for OpenCascade
├── ForgeCADTests/               # XCTest unit tests
│   └── GeometryTests.swift      # 11 test classes covering geometry, constraints, export
└── Resources/                   # Asset catalog
```

---

## Code Style Guidelines

### Naming Conventions

| Construct | Convention | Example |
|---|---|---|
| Types (class, struct, enum) | PascalCase | `CADDocument`, `BRepBody`, `SketchEntity` |
| Protocols | PascalCase, no "Protocol" suffix | `Feature`, `CADCommand`, `SketchEntity` |
| Enum cases | camelCase | `.join`, `.cut`, `.newBody` |
| Properties & methods | camelCase | `selectedNodeID`, `addPrimitive()` |
| Boolean properties | `is`/`has`/`show` prefix | `isDirty`, `isSuppressed`, `showGrid` |
| Metal padding fields | underscore prefix | `_pad0`, `_pad1` |

### Imports

Group imports by category separated by a blank line — standard library first, then Apple frameworks, then third-party:

```swift
import Foundation
import SwiftUI

import MetalKit
import simd
```

### Type Annotations

- Use **explicit annotations** for stored properties: `var name: String`, `let id: UUID`
- Allow **type inference** for local variables and computed properties when the type is obvious
- Use **`any` keyword** for protocol existentials: `any Feature`, `any CADCommand`
- Use **SIMD types** for all 3D/2D math: `SIMD3<Float>`, `SIMD2<Float>`, `float4x4`
- Use **`UUID`** for all entity identifiers

```swift
// Correct
let id: UUID = UUID()
var features: [any Feature] { featureTree.features }
var origin: SIMD3<Float> = .zero

// Wrong — don't use raw Int or String for IDs
var id: Int = 0
```

### Error Handling

Define errors as custom enums conforming to `LocalizedError`. Use `throws` on fallible functions. Use `guard … else { throw … }` for early validation.

```swift
enum FeatureError: LocalizedError {
    case missingDependency(UUID)
    case invalidSketchProfile
    case booleanOperationFailed
    case kernelError(String)

    var errorDescription: String? {
        switch self {
        case .missingDependency(let id): return "Missing dependency: \(id)"
        // …
        }
    }
}

func rebuild(context: RebuildContext) throws -> BRepBody {
    guard let sketch = context.bodies[sketchID] else {
        throw FeatureError.missingDependency(sketchID)
    }
    // …
}
```

Never use `try?` to silently discard errors in production code paths.

### Access Control

- Mark implementation details `private`
- Use `private(set)` for read-externally / write-internally properties
- Mark non-subclassable types `final`

```swift
final class Renderer {
    private(set) var sceneNodes: [RenderNode] = []
    private func buildPipelines() { … }
}
```

### File Organization

- **One primary type per file**. Supporting nested types are fine in the same file.
- Use `// MARK: -` to separate logical sections and protocol conformances:

```swift
// MARK: - MTKViewDelegate
extension Renderer: MTKViewDelegate { … }
```

### Architecture Patterns

- **Protocol-based design**: define capabilities as protocols (`Feature`, `SketchEntity`, `CADCommand`)
- **Command pattern**: all undoable operations implement `CADCommand` with `execute()` and `undo()`
- **Observable state**: use `@Observable` macro (iOS 17+) for SwiftUI-observable classes — not `ObservableObject`
- **Dependency injection via context**: pass context objects to methods (`rebuild(context: RebuildContext)`)
- **Namespace enums**: use caseless enums as namespaces for utility functions (`enum STLExporter { static func … }`)

### Codable & Persistence

All serializable types must conform to `Codable`. Use `UUID` for cross-session stable identifiers.

```swift
struct ExtrudeFeature: Feature, Codable {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false
}
```

### Metal / GPU Code

- Use `SIMD` types for all vertex data and uniforms
- Pad Metal structs explicitly to 16-byte alignment using `_pad` fields
- Always guard Metal device/resource creation with `guard let` + early return or `init?`

---

## Testing Guidelines

- Test file: `ForgeCADTests/GeometryTests.swift`
- Use **XCTest** — `XCTestCase` subclasses, `func test…()` naming
- Add new test classes for new subsystems; add test methods to the matching existing class for existing subsystems
- Prefer `XCTAssertEqual`, `XCTAssertNil`, `XCTAssertThrowsError` over raw asserts
- Do **not** test private implementation details — test observable behavior and public API

---

## Key Files to Know

| File | Purpose |
|---|---|
| `project.yml` | XcodeGen config — add new files/targets here |
| `ForgeCAD/App/ForgeCADApp.swift` | App entry point and root state |
| `ForgeCAD/Core/Document/CADDocument.swift` | Core document model |
| `ForgeCAD/Core/Document/Feature.swift` | `Feature` protocol + `FeatureError` |
| `ForgeCAD/Core/Commands/CADCommand.swift` | Undo/redo command protocol |
| `ForgeCAD/Rendering/Renderer.swift` | Metal render loop |
| `ForgeCAD/Bridge/OCCTBridge.mm` | OpenCascade Objective-C++ bridge |
| `ForgeCAD/Bridge/ForgeCAD-Bridging-Header.h` | Swift ↔ ObjC++ bridging header |
