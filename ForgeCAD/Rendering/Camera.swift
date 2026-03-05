import Foundation
import simd

// MARK: - Orbital Camera

/// Orbit camera for CAD viewport — supports orbit, pan, zoom with smooth damping.
final class Camera {

    // MARK: - Orbit State

    /// Horizontal angle (radians, around Y axis)
    var azimuth: Float = Float.pi / 4

    /// Vertical angle (radians, from XZ plane)
    var elevation: Float = Float.pi / 6

    /// Distance from target point
    var distance: Float = 30.0

    /// The point the camera orbits around
    var target: SIMD3<Float> = .zero

    // MARK: - Projection

    var fieldOfView: Float = 45.0  // degrees
    var aspectRatio: Float = 1.0
    var nearPlane: Float = 0.1
    var farPlane: Float = 1000.0

    /// Use orthographic projection (common in CAD)
    var isOrthographic: Bool = false
    var orthoScale: Float = 20.0

    // MARK: - Limits

    var minDistance: Float = 1.0
    var maxDistance: Float = 500.0
    var minElevation: Float = -Float.pi / 2 + 0.01
    var maxElevation: Float = Float.pi / 2 - 0.01

    // MARK: - Computed Properties

    var position: SIMD3<Float> {
        let x = distance * cos(elevation) * sin(azimuth)
        let y = distance * sin(elevation)
        let z = distance * cos(elevation) * cos(azimuth)
        return target + SIMD3(x, y, z)
    }

    var viewMatrix: float4x4 {
        float4x4.lookAt(eye: position, target: target, up: SIMD3(0, 1, 0))
    }

    var projectionMatrix: float4x4 {
        if isOrthographic {
            let halfWidth = orthoScale * aspectRatio
            let halfHeight = orthoScale
            return float4x4.orthographic(
                left: -halfWidth, right: halfWidth,
                bottom: -halfHeight, top: halfHeight,
                near: nearPlane, far: farPlane
            )
        } else {
            return float4x4.perspective(
                fovY: fieldOfView * .pi / 180,
                aspect: aspectRatio,
                near: nearPlane,
                far: farPlane
            )
        }
    }

    // MARK: - Interaction

    func orbit(deltaX: Float, deltaY: Float) {
        azimuth -= deltaX * 0.01
        elevation += deltaY * 0.01
        elevation = min(max(elevation, minElevation), maxElevation)
    }

    func pan(deltaX: Float, deltaY: Float) {
        let right = normalize(cross(SIMD3(0, 1, 0), position - target))
        let up = normalize(cross(position - target, right))
        let panSpeed: Float = distance * 0.002

        target += right * deltaX * panSpeed
        target += up * deltaY * panSpeed
    }

    func zoom(delta: Float) {
        if isOrthographic {
            orthoScale *= (1.0 - delta * 0.01)
            orthoScale = max(1.0, min(200.0, orthoScale))
        } else {
            distance *= (1.0 - delta * 0.01)
            distance = min(max(distance, minDistance), maxDistance)
        }
    }

    func fitToBox(min minPoint: SIMD3<Float>, max maxPoint: SIMD3<Float>) {
        let center = (minPoint + maxPoint) * 0.5
        let size = maxPoint - minPoint
        let maxDim = max(size.x, max(size.y, size.z))

        target = center
        distance = maxDim * 2.0

        if isOrthographic {
            orthoScale = maxDim * 0.6
        }
    }

    /// Cast a ray from screen coordinates into world space
    func unprojectRay(screenPoint: SIMD2<Float>, viewportSize: SIMD2<Float>) -> (origin: SIMD3<Float>, direction: SIMD3<Float>) {
        // Normalized device coordinates
        let ndcX = (2.0 * screenPoint.x / viewportSize.x) - 1.0
        let ndcY = 1.0 - (2.0 * screenPoint.y / viewportSize.y)

        let invProj = projectionMatrix.inverse
        let invView = viewMatrix.inverse

        // Near/far points in clip space
        let nearClip = SIMD4<Float>(ndcX, ndcY, 0.0, 1.0)
        let farClip = SIMD4<Float>(ndcX, ndcY, 1.0, 1.0)

        // Unproject to view space
        var nearView = invProj * nearClip
        nearView /= nearView.w
        var farView = invProj * farClip
        farView /= farView.w

        // To world space
        let nearWorld = (invView * nearView).xyz
        let farWorld = (invView * farView).xyz

        let direction = normalize(farWorld - nearWorld)

        return (origin: nearWorld, direction: direction)
    }

    // MARK: - Preset Views

    func setFrontView() {
        azimuth = 0
        elevation = 0
    }

    func setTopView() {
        azimuth = 0
        elevation = Float.pi / 2 - 0.01
    }

    func setRightView() {
        azimuth = Float.pi / 2
        elevation = 0
    }

    func setIsometricView() {
        azimuth = Float.pi / 4
        elevation = Float.pi / 6
    }
}

// MARK: - SIMD4 Extension

extension SIMD4 where Scalar == Float {
    var xyz: SIMD3<Float> {
        SIMD3(x, y, z)
    }
}

// MARK: - Matrix Helpers

extension float4x4 {

    static func lookAt(eye: SIMD3<Float>, target: SIMD3<Float>, up: SIMD3<Float>) -> float4x4 {
        let z = normalize(eye - target)
        let x = normalize(cross(up, z))
        let y = cross(z, x)

        return float4x4(columns: (
            SIMD4(x.x, y.x, z.x, 0),
            SIMD4(x.y, y.y, z.y, 0),
            SIMD4(x.z, y.z, z.z, 0),
            SIMD4(-dot(x, eye), -dot(y, eye), -dot(z, eye), 1)
        ))
    }

    static func perspective(fovY: Float, aspect: Float, near: Float, far: Float) -> float4x4 {
        let yScale = 1.0 / tan(fovY * 0.5)
        let xScale = yScale / aspect
        let zRange = far - near

        return float4x4(columns: (
            SIMD4(xScale, 0, 0, 0),
            SIMD4(0, yScale, 0, 0),
            SIMD4(0, 0, -(far + near) / zRange, -1),
            SIMD4(0, 0, -2 * far * near / zRange, 0)
        ))
    }

    static func orthographic(left: Float, right: Float, bottom: Float, top: Float, near: Float, far: Float) -> float4x4 {
        let sx = 2.0 / (right - left)
        let sy = 2.0 / (top - bottom)
        let sz = -2.0 / (far - near)
        let tx = -(right + left) / (right - left)
        let ty = -(top + bottom) / (top - bottom)
        let tz = -(far + near) / (far - near)

        return float4x4(columns: (
            SIMD4(sx, 0, 0, 0),
            SIMD4(0, sy, 0, 0),
            SIMD4(0, 0, sz, 0),
            SIMD4(tx, ty, tz, 1)
        ))
    }

    static func translation(_ t: SIMD3<Float>) -> float4x4 {
        float4x4(columns: (
            SIMD4(1, 0, 0, 0),
            SIMD4(0, 1, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(t.x, t.y, t.z, 1)
        ))
    }

    static func scale(_ s: SIMD3<Float>) -> float4x4 {
        float4x4(columns: (
            SIMD4(s.x, 0, 0, 0),
            SIMD4(0, s.y, 0, 0),
            SIMD4(0, 0, s.z, 0),
            SIMD4(0, 0, 0, 1)
        ))
    }

    static func rotation(angle: Float, axis: SIMD3<Float>) -> float4x4 {
        let a = normalize(axis)
        let c = cos(angle)
        let s = sin(angle)
        let t = 1 - c

        return float4x4(columns: (
            SIMD4(t * a.x * a.x + c,       t * a.x * a.y + s * a.z, t * a.x * a.z - s * a.y, 0),
            SIMD4(t * a.x * a.y - s * a.z, t * a.y * a.y + c,       t * a.y * a.z + s * a.x, 0),
            SIMD4(t * a.x * a.z + s * a.y, t * a.y * a.z - s * a.x, t * a.z * a.z + c,       0),
            SIMD4(0, 0, 0, 1)
        ))
    }

    var inverse: float4x4 {
        simd_inverse(self)
    }

    static var identity: float4x4 {
        matrix_identity_float4x4
    }
}
