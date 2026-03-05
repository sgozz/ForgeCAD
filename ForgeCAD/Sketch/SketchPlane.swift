import Foundation
import simd

struct SketchPlane {
    var origin: SIMD3<Float>
    var normal: SIMD3<Float>

    var xAxis: SIMD3<Float>
    var yAxis: SIMD3<Float>

    init(origin: SIMD3<Float>, normal: SIMD3<Float>) {
        self.origin = origin
        self.normal = normalize(normal)

        let up: SIMD3<Float> = abs(dot(self.normal, SIMD3(0, 1, 0))) > 0.99
            ? SIMD3(1, 0, 0)
            : SIMD3(0, 1, 0)
        self.xAxis = normalize(cross(up, self.normal))
        self.yAxis = cross(self.normal, self.xAxis)
    }

    static let xy = SketchPlane(origin: .zero, normal: SIMD3(0, 0, 1))
    static let xz = SketchPlane(origin: .zero, normal: SIMD3(0, 1, 0))
    static let yz = SketchPlane(origin: .zero, normal: SIMD3(1, 0, 0))

    func projectToSketch(_ worldPoint: SIMD3<Float>) -> SIMD2<Float> {
        let v = worldPoint - origin
        return SIMD2(dot(v, xAxis), dot(v, yAxis))
    }

    func liftToWorld(_ sketchPoint: SIMD2<Float>) -> SIMD3<Float> {
        origin + sketchPoint.x * xAxis + sketchPoint.y * yAxis
    }

    func intersectRay(origin rayOrigin: SIMD3<Float>, direction: SIMD3<Float>) -> SIMD3<Float>? {
        let denom = dot(direction, normal)
        guard abs(denom) > 1e-6 else { return nil }
        let t = dot(origin - rayOrigin, normal) / denom
        guard t > 0 else { return nil }
        return rayOrigin + t * direction
    }
}
