import Foundation
import simd

final class RenderNode: Identifiable {
    let id: UUID
    var name: String
    var mesh: MetalMesh?

    var position: SIMD3<Float> = .zero
    var rotation: SIMD3<Float> = .zero  // Euler angles (radians)
    var scale: SIMD3<Float> = SIMD3(repeating: 1.0)

    var material = MaterialUniforms(
        baseColor: SIMD3(0.7, 0.7, 0.75),
        metallic: 0.3,
        emissive: .zero,
        roughness: 0.5,
        opacity: 1.0,
        _pad0: 0, _pad1: 0, _pad2: 0
    )

    var isVisible: Bool = true
    var featureID: UUID?

    var worldTransform: float4x4 {
        let t = float4x4.translation(position)
        let rx = float4x4.rotation(angle: rotation.x, axis: SIMD3(1, 0, 0))
        let ry = float4x4.rotation(angle: rotation.y, axis: SIMD3(0, 1, 0))
        let rz = float4x4.rotation(angle: rotation.z, axis: SIMD3(0, 0, 1))
        let s = float4x4.scale(scale)
        return t * rz * ry * rx * s
    }

    init(id: UUID = UUID(), name: String, mesh: MetalMesh? = nil) {
        self.id = id
        self.name = name
        self.mesh = mesh
    }
}
