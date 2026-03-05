import Foundation
import UniformTypeIdentifiers

enum ExportFormat: String, CaseIterable {
    case stlBinary = "STL (Binary)"
    case stlASCII = "STL (ASCII)"
    case obj = "OBJ"

    var fileExtension: String {
        switch self {
        case .stlBinary, .stlASCII: return "stl"
        case .obj: return "obj"
        }
    }

    var contentType: UTType {
        switch self {
        case .stlBinary, .stlASCII: return UTType(filenameExtension: "stl") ?? .data
        case .obj: return UTType(filenameExtension: "obj") ?? .data
        }
    }
}

final class ExportManager {

    enum ExportError: LocalizedError {
        case noGeometry
        case exportFailed(String)

        var errorDescription: String? {
            switch self {
            case .noGeometry: return "No geometry to export"
            case .exportFailed(let msg): return "Export failed: \(msg)"
            }
        }
    }

    func export(
        nodes: [RenderNode],
        format: ExportFormat,
        fileName: String
    ) throws -> Data {
        let allTriangles = collectTriangles(from: nodes)
        guard !allTriangles.isEmpty else { throw ExportError.noGeometry }

        switch format {
        case .stlBinary:
            return STLExporter.exportBinary(triangles: allTriangles, name: fileName)
        case .stlASCII:
            let ascii = STLExporter.exportASCII(triangles: allTriangles, name: fileName)
            guard let data = ascii.data(using: .utf8) else {
                throw ExportError.exportFailed("UTF-8 encoding failed")
            }
            return data
        case .obj:
            return exportOBJ(triangles: allTriangles, name: fileName)
        }
    }

    private func collectTriangles(from nodes: [RenderNode]) -> [STLExporter.Triangle] {
        var allTriangles: [STLExporter.Triangle] = []

        for node in nodes where node.isVisible {
            guard let mesh = node.mesh else { continue }

            let transform = node.worldTransform

            if let indexBuffer = mesh.indexBuffer {
                let indexPtr = indexBuffer.contents().bindMemory(to: UInt32.self, capacity: mesh.indexCount)
                let vertexPtr = mesh.vertexBuffer.contents().bindMemory(to: Vertex.self, capacity: mesh.vertexCount)

                for i in stride(from: 0, to: mesh.indexCount, by: 3) {
                    let i0 = Int(indexPtr[i])
                    let i1 = Int(indexPtr[i + 1])
                    let i2 = Int(indexPtr[i + 2])

                    let v0 = transformPoint(vertexPtr[i0].position, by: transform)
                    let v1 = transformPoint(vertexPtr[i1].position, by: transform)
                    let v2 = transformPoint(vertexPtr[i2].position, by: transform)

                    let normal = normalize(cross(v1 - v0, v2 - v0))
                    allTriangles.append(STLExporter.Triangle(normal: normal, v0: v0, v1: v1, v2: v2))
                }
            }
        }

        return allTriangles
    }

    private func exportOBJ(triangles: [STLExporter.Triangle], name: String) -> Data {
        var output = "# ForgeCAD OBJ Export\no \(name)\n"

        for tri in triangles {
            output += "v \(tri.v0.x) \(tri.v0.y) \(tri.v0.z)\n"
            output += "v \(tri.v1.x) \(tri.v1.y) \(tri.v1.z)\n"
            output += "v \(tri.v2.x) \(tri.v2.y) \(tri.v2.z)\n"
        }

        for i in stride(from: 1, through: triangles.count * 3, by: 3) {
            output += "f \(i) \(i+1) \(i+2)\n"
        }

        return output.data(using: .utf8) ?? Data()
    }

    private func transformPoint(_ point: SIMD3<Float>, by matrix: float4x4) -> SIMD3<Float> {
        let p4 = matrix * SIMD4(point, 1.0)
        return SIMD3(p4.x, p4.y, p4.z) / p4.w
    }
}
