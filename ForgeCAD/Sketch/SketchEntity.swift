import Foundation
import simd

protocol SketchEntity: Identifiable {
    var id: UUID { get }
    var entityType: SketchEntityType { get }
    var controlPointIDs: [UUID] { get }
}

enum SketchEntityType: String, Codable {
    case point
    case line
    case arc
    case circle
    case rectangle
    case spline
}

struct SketchPoint: SketchEntity {
    let id: UUID
    let entityType: SketchEntityType = .point
    var position: SIMD2<Float>
    var controlPointIDs: [UUID] { [id] }

    init(id: UUID = UUID(), position: SIMD2<Float>) {
        self.id = id
        self.position = position
    }
}

struct SketchLine: SketchEntity {
    let id: UUID
    let entityType: SketchEntityType = .line
    var startPointID: UUID
    var endPointID: UUID
    var controlPointIDs: [UUID] { [startPointID, endPointID] }

    init(id: UUID = UUID(), startPointID: UUID, endPointID: UUID) {
        self.id = id
        self.startPointID = startPointID
        self.endPointID = endPointID
    }
}

struct SketchArc: SketchEntity {
    let id: UUID
    let entityType: SketchEntityType = .arc
    var centerPointID: UUID
    var startPointID: UUID
    var endPointID: UUID
    var controlPointIDs: [UUID] { [centerPointID, startPointID, endPointID] }
}

struct SketchCircle: SketchEntity {
    let id: UUID
    let entityType: SketchEntityType = .circle
    var centerPointID: UUID
    var radiusPointID: UUID
    var controlPointIDs: [UUID] { [centerPointID, radiusPointID] }
}
