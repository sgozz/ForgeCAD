import Foundation
import simd

enum STLExporter {

    struct Triangle {
        let normal: SIMD3<Float>
        let v0: SIMD3<Float>
        let v1: SIMD3<Float>
        let v2: SIMD3<Float>
    }

    static func exportBinary(triangles: [Triangle], name: String = "ForgeCAD Export") -> Data {
        var data = Data()

        var header = [UInt8](repeating: 0, count: 80)
        let headerString = Array(name.utf8)
        for i in 0..<min(headerString.count, 79) {
            header[i] = headerString[i]
        }
        data.append(contentsOf: header)

        var triangleCount = UInt32(triangles.count)
        data.append(Data(bytes: &triangleCount, count: 4))

        for tri in triangles {
            appendVector(&data, tri.normal)
            appendVector(&data, tri.v0)
            appendVector(&data, tri.v1)
            appendVector(&data, tri.v2)

            var attributeByteCount: UInt16 = 0
            data.append(Data(bytes: &attributeByteCount, count: 2))
        }

        return data
    }

    static func exportASCII(triangles: [Triangle], name: String = "ForgeCAD_Export") -> String {
        var output = "solid \(name)\n"

        for tri in triangles {
            output += "  facet normal \(tri.normal.x) \(tri.normal.y) \(tri.normal.z)\n"
            output += "    outer loop\n"
            output += "      vertex \(tri.v0.x) \(tri.v0.y) \(tri.v0.z)\n"
            output += "      vertex \(tri.v1.x) \(tri.v1.y) \(tri.v1.z)\n"
            output += "      vertex \(tri.v2.x) \(tri.v2.y) \(tri.v2.z)\n"
            output += "    endloop\n"
            output += "  endfacet\n"
        }

        output += "endsolid \(name)\n"
        return output
    }

    static func meshToTriangles(vertices: [Vertex], indices: [UInt32]) -> [Triangle] {
        var triangles: [Triangle] = []
        let triCount = indices.count / 3

        for i in 0..<triCount {
            let i0 = Int(indices[i * 3])
            let i1 = Int(indices[i * 3 + 1])
            let i2 = Int(indices[i * 3 + 2])

            guard i0 < vertices.count, i1 < vertices.count, i2 < vertices.count else { continue }

            let v0 = vertices[i0].position
            let v1 = vertices[i1].position
            let v2 = vertices[i2].position

            let edge1 = v1 - v0
            let edge2 = v2 - v0
            let normal = normalize(cross(edge1, edge2))

            triangles.append(Triangle(normal: normal, v0: v0, v1: v1, v2: v2))
        }

        return triangles
    }

    private static func appendVector(_ data: inout Data, _ v: SIMD3<Float>) {
        var x = v.x, y = v.y, z = v.z
        data.append(Data(bytes: &x, count: 4))
        data.append(Data(bytes: &y, count: 4))
        data.append(Data(bytes: &z, count: 4))
    }
}
