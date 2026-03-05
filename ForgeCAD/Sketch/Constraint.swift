import Foundation
import simd

protocol SketchConstraint: Identifiable {
    var id: UUID { get }
    var constraintType: ConstraintType { get }
    var affectedPointIDs: [UUID] { get }
    var degreesOfFreedomRemoved: Int { get }

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float
    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>]
}

enum ConstraintType: String, Codable {
    case coincident
    case horizontal
    case vertical
    case parallel
    case perpendicular
    case tangent
    case equal
    case fixed
    case distance
    case angle
    case radius
    case midpoint
    case symmetric
}

struct CoincidentConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .coincident
    let pointA: UUID
    let pointB: UUID
    var affectedPointIDs: [UUID] { [pointA, pointB] }
    let degreesOfFreedomRemoved = 2

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let a = points[pointA], let b = points[pointB] else { return 0 }
        let d = a - b
        return 0.5 * dot(d, d)
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        guard let a = points[pointA], let b = points[pointB] else { return [:] }
        let d = a - b
        return [pointA: d, pointB: -d]
    }
}

struct FixedConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .fixed
    let pointID: UUID
    let targetPosition: SIMD2<Float>
    var affectedPointIDs: [UUID] { [pointID] }
    let degreesOfFreedomRemoved = 2

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let p = points[pointID] else { return 0 }
        let d = p - targetPosition
        return 0.5 * dot(d, d)
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        guard let p = points[pointID] else { return [:] }
        return [pointID: p - targetPosition]
    }
}

struct HorizontalConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .horizontal
    let pointA: UUID
    let pointB: UUID
    var affectedPointIDs: [UUID] { [pointA, pointB] }
    let degreesOfFreedomRemoved = 1

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let a = points[pointA], let b = points[pointB] else { return 0 }
        let dy = a.y - b.y
        return 0.5 * dy * dy
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        guard let a = points[pointA], let b = points[pointB] else { return [:] }
        let dy = a.y - b.y
        return [pointA: SIMD2(0, dy), pointB: SIMD2(0, -dy)]
    }
}

struct VerticalConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .vertical
    let pointA: UUID
    let pointB: UUID
    var affectedPointIDs: [UUID] { [pointA, pointB] }
    let degreesOfFreedomRemoved = 1

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let a = points[pointA], let b = points[pointB] else { return 0 }
        let dx = a.x - b.x
        return 0.5 * dx * dx
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        guard let a = points[pointA], let b = points[pointB] else { return [:] }
        let dx = a.x - b.x
        return [pointA: SIMD2(dx, 0), pointB: SIMD2(-dx, 0)]
    }
}

struct DistanceConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .distance
    let pointA: UUID
    let pointB: UUID
    let targetDistance: Float
    var affectedPointIDs: [UUID] { [pointA, pointB] }
    let degreesOfFreedomRemoved = 1

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let a = points[pointA], let b = points[pointB] else { return 0 }
        let dist = simd_length(a - b)
        let error = dist - targetDistance
        return 0.5 * error * error
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        guard let a = points[pointA], let b = points[pointB] else { return [:] }
        let d = a - b
        let dist = simd_length(d)
        guard dist > 1e-8 else { return [:] }
        let error = dist - targetDistance
        let dir = d / dist
        return [pointA: error * dir, pointB: -error * dir]
    }
}

struct ParallelConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .parallel
    let lineAStart: UUID
    let lineAEnd: UUID
    let lineBStart: UUID
    let lineBEnd: UUID
    var affectedPointIDs: [UUID] { [lineAStart, lineAEnd, lineBStart, lineBEnd] }
    let degreesOfFreedomRemoved = 1

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let as0 = points[lineAStart], let ae = points[lineAEnd],
              let bs = points[lineBStart], let be = points[lineBEnd] else { return 0 }
        let dirA = normalize(ae - as0)
        let dirB = normalize(be - bs)
        // cross product in 2D = dirA.x * dirB.y - dirA.y * dirB.x
        let cross = dirA.x * dirB.y - dirA.y * dirB.x
        return 0.5 * cross * cross
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        // Numerical gradient as analytical is complex for normalized directions
        var grad: [UUID: SIMD2<Float>] = [:]
        let eps: Float = 1e-5
        for pid in affectedPointIDs {
            guard let p = points[pid] else { continue }
            var gx: Float = 0, gy: Float = 0
            for axis in 0..<2 {
                var pPlus = points
                var pMinus = points
                var pp = p, pm = p
                pp[axis] += eps
                pm[axis] -= eps
                pPlus[pid] = pp
                pMinus[pid] = pm
                let diff = lossValue(points: pPlus) - lossValue(points: pMinus)
                if axis == 0 { gx = diff / (2 * eps) }
                else { gy = diff / (2 * eps) }
            }
            grad[pid] = SIMD2(gx, gy)
        }
        return grad
    }
}

struct PerpendicularConstraint: SketchConstraint {
    let id: UUID
    let constraintType: ConstraintType = .perpendicular
    let lineAStart: UUID
    let lineAEnd: UUID
    let lineBStart: UUID
    let lineBEnd: UUID
    var affectedPointIDs: [UUID] { [lineAStart, lineAEnd, lineBStart, lineBEnd] }
    let degreesOfFreedomRemoved = 1

    func lossValue(points: [UUID: SIMD2<Float>]) -> Float {
        guard let as0 = points[lineAStart], let ae = points[lineAEnd],
              let bs = points[lineBStart], let be = points[lineBEnd] else { return 0 }
        let dirA = normalize(ae - as0)
        let dirB = normalize(be - bs)
        let dotP = dot(dirA, dirB)
        return 0.5 * dotP * dotP
    }

    func gradient(points: [UUID: SIMD2<Float>]) -> [UUID: SIMD2<Float>] {
        var grad: [UUID: SIMD2<Float>] = [:]
        let eps: Float = 1e-5
        for pid in affectedPointIDs {
            guard let p = points[pid] else { continue }
            var gx: Float = 0, gy: Float = 0
            for axis in 0..<2 {
                var pPlus = points
                var pMinus = points
                var pp = p, pm = p
                pp[axis] += eps
                pm[axis] -= eps
                pPlus[pid] = pp
                pMinus[pid] = pm
                let diff = lossValue(points: pPlus) - lossValue(points: pMinus)
                if axis == 0 { gx = diff / (2 * eps) }
                else { gy = diff / (2 * eps) }
            }
            grad[pid] = SIMD2(gx, gy)
        }
        return grad
    }
}
