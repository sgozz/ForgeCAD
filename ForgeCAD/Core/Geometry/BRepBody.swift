import Foundation
import simd

struct BRepBody: Identifiable, Codable {
    let id: UUID
    var faces: [BRepFace]
    var edges: [BRepEdge]
    var vertices: [BRepVertex]

    var isValid: Bool { !faces.isEmpty && !edges.isEmpty && !vertices.isEmpty }

    var isManifold: Bool {
        edges.allSatisfy { $0.adjacentFaceIDs.count == 2 }
    }

    var isClosed: Bool {
        isManifold && !faces.isEmpty
    }

    var boundingBox: (min: SIMD3<Float>, max: SIMD3<Float>) {
        guard let first = vertices.first else {
            return (min: .zero, max: .zero)
        }
        var minP = first.position
        var maxP = first.position
        for v in vertices.dropFirst() {
            minP = pointwiseMin(minP, v.position)
            maxP = pointwiseMax(maxP, v.position)
        }
        return (min: minP, max: maxP)
    }

    var volume: Float {
        // Divergence theorem: V = (1/6) * Σ (v0 · (v1 × v2)) for each triangle
        // Requires tessellated mesh — placeholder
        0
    }
}

struct BRepFace: Identifiable, Codable {
    let id: UUID
    var surfaceType: SurfaceType
    var edgeLoopIDs: [[UUID]]
    var isReversed: Bool = false
}

struct BRepEdge: Identifiable, Codable {
    let id: UUID
    var curveType: CurveType
    var startVertexID: UUID
    var endVertexID: UUID
    var adjacentFaceIDs: [UUID]
}

struct BRepVertex: Identifiable, Codable {
    let id: UUID
    var position: SIMD3<Float>
}

enum SurfaceType: String, Codable {
    case plane
    case cylinder
    case cone
    case sphere
    case torus
    case bspline
}

enum CurveType: String, Codable {
    case line
    case circle
    case ellipse
    case bspline
}

func pointwiseMin(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> SIMD3<Float> {
    SIMD3(min(a.x, b.x), min(a.y, b.y), min(a.z, b.z))
}

func pointwiseMax(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> SIMD3<Float> {
    SIMD3(max(a.x, b.x), max(a.y, b.y), max(a.z, b.z))
}
