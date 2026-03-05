import Foundation
import Metal
import simd

enum PrimitiveGenerator {

    static func box(width: Float, height: Float, depth: Float, device: MTLDevice) -> MetalMesh? {
        let w = width / 2, h = height / 2, d = depth / 2

        let faceData: [(normal: SIMD3<Float>, vertices: [SIMD3<Float>])] = [
            (SIMD3( 0,  0,  1), [SIMD3(-w,-h, d), SIMD3( w,-h, d), SIMD3( w, h, d), SIMD3(-w, h, d)]),
            (SIMD3( 0,  0, -1), [SIMD3( w,-h,-d), SIMD3(-w,-h,-d), SIMD3(-w, h,-d), SIMD3( w, h,-d)]),
            (SIMD3( 0,  1,  0), [SIMD3(-w, h, d), SIMD3( w, h, d), SIMD3( w, h,-d), SIMD3(-w, h,-d)]),
            (SIMD3( 0, -1,  0), [SIMD3(-w,-h,-d), SIMD3( w,-h,-d), SIMD3( w,-h, d), SIMD3(-w,-h, d)]),
            (SIMD3( 1,  0,  0), [SIMD3( w,-h, d), SIMD3( w,-h,-d), SIMD3( w, h,-d), SIMD3( w, h, d)]),
            (SIMD3(-1,  0,  0), [SIMD3(-w,-h,-d), SIMD3(-w,-h, d), SIMD3(-w, h, d), SIMD3(-w, h,-d)]),
        ]

        var vertices: [Vertex] = []
        var indices: [UInt32] = []

        for face in faceData {
            let baseIndex = UInt32(vertices.count)
            for (i, pos) in face.vertices.enumerated() {
                let uv: SIMD2<Float> = [
                    SIMD2(0, 1), SIMD2(1, 1), SIMD2(1, 0), SIMD2(0, 0)
                ][i]
                vertices.append(Vertex(position: pos, normal: face.normal, texCoord: uv))
            }
            indices.append(contentsOf: [
                baseIndex, baseIndex + 1, baseIndex + 2,
                baseIndex, baseIndex + 2, baseIndex + 3,
            ])
        }

        return MetalMesh(device: device, vertices: vertices, indices: indices)
    }

    static func sphere(radius: Float, segments: Int = 32, rings: Int = 16, device: MTLDevice) -> MetalMesh? {
        var vertices: [Vertex] = []
        var indices: [UInt32] = []

        for ring in 0...rings {
            let phi = Float(ring) / Float(rings) * .pi
            let sinPhi = sin(phi)
            let cosPhi = cos(phi)

            for seg in 0...segments {
                let theta = Float(seg) / Float(segments) * 2 * .pi
                let sinTheta = sin(theta)
                let cosTheta = cos(theta)

                let x = cosTheta * sinPhi
                let y = cosPhi
                let z = sinTheta * sinPhi

                let position = SIMD3(x, y, z) * radius
                let normal = SIMD3(x, y, z)
                let texCoord = SIMD2<Float>(Float(seg) / Float(segments), Float(ring) / Float(rings))

                vertices.append(Vertex(position: position, normal: normal, texCoord: texCoord))
            }
        }

        for ring in 0..<rings {
            for seg in 0..<segments {
                let current = UInt32(ring * (segments + 1) + seg)
                let next = current + UInt32(segments + 1)

                indices.append(contentsOf: [current, next, current + 1])
                indices.append(contentsOf: [current + 1, next, next + 1])
            }
        }

        return MetalMesh(device: device, vertices: vertices, indices: indices)
    }

    static func cylinder(radius: Float, height: Float, segments: Int = 32, device: MTLDevice) -> MetalMesh? {
        var vertices: [Vertex] = []
        var indices: [UInt32] = []
        let halfH = height / 2

        // Side
        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let x = cos(theta) * radius
            let z = sin(theta) * radius
            let normal = normalize(SIMD3(cos(theta), 0, sin(theta)))
            let u = Float(i) / Float(segments)

            vertices.append(Vertex(position: SIMD3(x, -halfH, z), normal: normal, texCoord: SIMD2(u, 0)))
            vertices.append(Vertex(position: SIMD3(x,  halfH, z), normal: normal, texCoord: SIMD2(u, 1)))
        }

        for i in 0..<segments {
            let base = UInt32(i * 2)
            indices.append(contentsOf: [base, base + 2, base + 1])
            indices.append(contentsOf: [base + 1, base + 2, base + 3])
        }

        // Top cap
        let topCenterIdx = UInt32(vertices.count)
        vertices.append(Vertex(position: SIMD3(0, halfH, 0), normal: SIMD3(0, 1, 0), texCoord: SIMD2(0.5, 0.5)))

        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let x = cos(theta) * radius
            let z = sin(theta) * radius
            vertices.append(Vertex(position: SIMD3(x, halfH, z), normal: SIMD3(0, 1, 0), texCoord: SIMD2(cos(theta) * 0.5 + 0.5, sin(theta) * 0.5 + 0.5)))
        }

        for i in 0..<UInt32(segments) {
            indices.append(contentsOf: [topCenterIdx, topCenterIdx + 1 + i, topCenterIdx + 2 + i])
        }

        // Bottom cap
        let botCenterIdx = UInt32(vertices.count)
        vertices.append(Vertex(position: SIMD3(0, -halfH, 0), normal: SIMD3(0, -1, 0), texCoord: SIMD2(0.5, 0.5)))

        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let x = cos(theta) * radius
            let z = sin(theta) * radius
            vertices.append(Vertex(position: SIMD3(x, -halfH, z), normal: SIMD3(0, -1, 0), texCoord: SIMD2(cos(theta) * 0.5 + 0.5, sin(theta) * 0.5 + 0.5)))
        }

        for i in 0..<UInt32(segments) {
            indices.append(contentsOf: [botCenterIdx, botCenterIdx + 2 + i, botCenterIdx + 1 + i])
        }

        return MetalMesh(device: device, vertices: vertices, indices: indices)
    }

    static func cone(radius: Float, height: Float, segments: Int = 32, device: MTLDevice) -> MetalMesh? {
        var vertices: [Vertex] = []
        var indices: [UInt32] = []
        let halfH = height / 2
        let slopeAngle = atan2(radius, height)
        let cosSlope = cos(slopeAngle)
        let sinSlope = sin(slopeAngle)

        // Apex
        let apexIdx = UInt32(vertices.count)
        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let nx = cos(theta) * cosSlope
            let nz = sin(theta) * cosSlope
            vertices.append(Vertex(position: SIMD3(0, halfH, 0), normal: SIMD3(nx, sinSlope, nz), texCoord: SIMD2(Float(i) / Float(segments), 1)))
        }

        // Base ring
        let baseIdx = UInt32(vertices.count)
        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            let x = cos(theta) * radius
            let z = sin(theta) * radius
            let nx = cos(theta) * cosSlope
            let nz = sin(theta) * cosSlope
            vertices.append(Vertex(position: SIMD3(x, -halfH, z), normal: SIMD3(nx, sinSlope, nz), texCoord: SIMD2(Float(i) / Float(segments), 0)))
        }

        for i in 0..<UInt32(segments) {
            indices.append(contentsOf: [apexIdx + i, baseIdx + i, baseIdx + i + 1])
        }

        // Bottom cap
        let botCenterIdx = UInt32(vertices.count)
        vertices.append(Vertex(position: SIMD3(0, -halfH, 0), normal: SIMD3(0, -1, 0), texCoord: SIMD2(0.5, 0.5)))

        for i in 0...segments {
            let theta = Float(i) / Float(segments) * 2 * .pi
            vertices.append(Vertex(position: SIMD3(cos(theta) * radius, -halfH, sin(theta) * radius), normal: SIMD3(0, -1, 0), texCoord: SIMD2(cos(theta) * 0.5 + 0.5, sin(theta) * 0.5 + 0.5)))
        }

        for i in 0..<UInt32(segments) {
            indices.append(contentsOf: [botCenterIdx, botCenterIdx + 2 + i, botCenterIdx + 1 + i])
        }

        return MetalMesh(device: device, vertices: vertices, indices: indices)
    }
}
