import Foundation
import simd

protocol Feature: Identifiable, Codable {
    var id: UUID { get }
    var name: String { get set }
    var isSuppressed: Bool { get set }

    func rebuild(context: RebuildContext) throws -> BRepBody
}

struct RebuildContext {
    var bodies: [UUID: BRepBody]
    var previousBody: BRepBody?

    static let empty = RebuildContext(bodies: [:], previousBody: nil)
}

enum FeatureError: LocalizedError {
    case missingDependency(UUID)
    case invalidSketchProfile
    case booleanOperationFailed
    case kernelError(String)

    var errorDescription: String? {
        switch self {
        case .missingDependency(let id): return "Missing dependency: \(id)"
        case .invalidSketchProfile: return "Invalid sketch profile"
        case .booleanOperationFailed: return "Boolean operation failed"
        case .kernelError(let msg): return "Kernel error: \(msg)"
        }
    }
}

// MARK: - Concrete Features

struct SketchFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var planeOrigin: SIMD3<Float>
    var planeNormal: SIMD3<Float>
    var entities: [SketchEntityData] = []
    var constraints: [ConstraintData] = []

    func rebuild(context: RebuildContext) throws -> BRepBody {
        BRepBody(id: id, faces: [], edges: [], vertices: [])
    }
}

struct ExtrudeFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var sketchID: UUID
    var distance: Float
    var direction: ExtrudeDirection
    var operation: BooleanOperation

    enum ExtrudeDirection: String, Codable {
        case normal
        case symmetric
        case toFace
    }

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard context.bodies[sketchID] != nil else {
            throw FeatureError.missingDependency(sketchID)
        }
        return BRepBody(id: id, faces: [], edges: [], vertices: [])
    }
}

struct FilletFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var edgeIDs: [UUID]
    var radius: Float

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard let body = context.previousBody else {
            throw FeatureError.missingDependency(id)
        }
        return body
    }
}

struct ChamferFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var edgeIDs: [UUID]
    var distance: Float

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard let body = context.previousBody else {
            throw FeatureError.missingDependency(id)
        }
        return body
    }
}

struct RevolveFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var sketchID: UUID
    var axisOrigin: SIMD3<Float>
    var axisDirection: SIMD3<Float>
    var angle: Float  // radians, 2π = full revolution
    var operation: BooleanOperation

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard context.bodies[sketchID] != nil else {
            throw FeatureError.missingDependency(sketchID)
        }
        return BRepBody(id: id, faces: [], edges: [], vertices: [])
    }
}

struct BooleanFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var targetBodyID: UUID
    var toolBodyID: UUID
    var operation: BooleanOperation

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard context.bodies[targetBodyID] != nil,
              context.bodies[toolBodyID] != nil else {
            throw FeatureError.booleanOperationFailed
        }
        return BRepBody(id: id, faces: [], edges: [], vertices: [])
    }
}

struct ShellFeature: Feature {
    let id: UUID
    var name: String
    var isSuppressed: Bool = false

    var faceIDsToRemove: [UUID]
    var thickness: Float

    func rebuild(context: RebuildContext) throws -> BRepBody {
        guard let body = context.previousBody else {
            throw FeatureError.missingDependency(id)
        }
        return body
    }
}

enum BooleanOperation: String, Codable {
    case join
    case cut
    case intersect
    case newBody
}

struct SketchEntityData: Codable {
    let entityType: String
    let parameters: [String: Float]
}

struct ConstraintData: Codable {
    let constraintType: String
    let entityIDs: [UUID]
    let value: Float?
}
