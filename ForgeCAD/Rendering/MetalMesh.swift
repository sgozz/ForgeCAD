import Metal
import simd

struct MetalMesh {
    let vertexBuffer: MTLBuffer
    let indexBuffer: MTLBuffer?
    let vertexCount: Int
    let indexCount: Int

    init?(device: MTLDevice, vertices: [Vertex], indices: [UInt32]? = nil) {
        guard !vertices.isEmpty else { return nil }

        guard let vBuf = device.makeBuffer(
            bytes: vertices,
            length: MemoryLayout<Vertex>.stride * vertices.count,
            options: .storageModeShared
        ) else { return nil }

        self.vertexBuffer = vBuf
        self.vertexCount = vertices.count

        if let indices = indices, !indices.isEmpty {
            guard let iBuf = device.makeBuffer(
                bytes: indices,
                length: MemoryLayout<UInt32>.stride * indices.count,
                options: .storageModeShared
            ) else { return nil }
            self.indexBuffer = iBuf
            self.indexCount = indices.count
        } else {
            self.indexBuffer = nil
            self.indexCount = 0
        }
    }
}
