import MetalKit
import simd

final class Renderer: NSObject {

    let device: MTLDevice
    let commandQueue: MTLCommandQueue

    private var solidPipeline: MTLRenderPipelineState!
    private var wireframePipeline: MTLRenderPipelineState!
    private var gridPipeline: MTLRenderPipelineState!
    private var depthState: MTLDepthStencilState!
    private var wireframeDepthState: MTLDepthStencilState!

    let camera = Camera()
    var sceneNodes: [RenderNode] = []
    var selectedNodeID: UUID?
    var showWireframe: Bool = true
    var showGrid: Bool = true

    private var viewportSize: SIMD2<Float> = SIMD2(1, 1)
    private var gridMesh: MetalMesh?

    private var lights: [Light] = [
        Light(
            position: SIMD3(20, 30, 20),
            intensity: 1.0,
            color: SIMD3(1, 1, 1),
            _pad0: 0
        ),
        Light(
            position: SIMD3(-15, 10, -10),
            intensity: 0.4,
            color: SIMD3(0.8, 0.85, 1.0),
            _pad0: 0
        ),
        Light(position: .zero, intensity: 0, color: .zero, _pad0: 0),
        Light(position: .zero, intensity: 0, color: .zero, _pad0: 0),
    ]

    init?(device: MTLDevice) {
        self.device = device
        guard let queue = device.makeCommandQueue() else { return nil }
        self.commandQueue = queue
        super.init()
        buildPipelines()
        buildDepthStates()
        buildGrid()
    }

    private func buildPipelines() {
        guard let library = device.makeDefaultLibrary() else {
            fatalError("Metal library not found")
        }

        let vertexDescriptor = MTLVertexDescriptor()
        vertexDescriptor.attributes[0].format = .float3
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        vertexDescriptor.attributes[1].format = .float3
        vertexDescriptor.attributes[1].offset = MemoryLayout<SIMD3<Float>>.stride
        vertexDescriptor.attributes[1].bufferIndex = 0
        vertexDescriptor.attributes[2].format = .float2
        vertexDescriptor.attributes[2].offset = MemoryLayout<SIMD3<Float>>.stride * 2
        vertexDescriptor.attributes[2].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = MemoryLayout<Vertex>.stride

        // Solid PBR pipeline
        let solidDesc = MTLRenderPipelineDescriptor()
        solidDesc.vertexFunction = library.makeFunction(name: "vertex_main")
        solidDesc.fragmentFunction = library.makeFunction(name: "fragment_pbr")
        solidDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        solidDesc.depthAttachmentPixelFormat = .depth32Float
        solidPipeline = try! device.makeRenderPipelineState(descriptor: solidDesc)

        // Wireframe pipeline
        let wireDesc = MTLRenderPipelineDescriptor()
        wireDesc.vertexFunction = library.makeFunction(name: "vertex_main")
        wireDesc.fragmentFunction = library.makeFunction(name: "fragment_flat")
        wireDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        wireDesc.colorAttachments[0].isBlendingEnabled = true
        wireDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        wireDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        wireDesc.depthAttachmentPixelFormat = .depth32Float
        wireframePipeline = try! device.makeRenderPipelineState(descriptor: wireDesc)

        // Grid pipeline
        let gridDesc = MTLRenderPipelineDescriptor()
        gridDesc.vertexFunction = library.makeFunction(name: "vertex_grid")
        gridDesc.fragmentFunction = library.makeFunction(name: "fragment_grid")
        gridDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        gridDesc.colorAttachments[0].isBlendingEnabled = true
        gridDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        gridDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        gridDesc.depthAttachmentPixelFormat = .depth32Float
        gridPipeline = try! device.makeRenderPipelineState(descriptor: gridDesc)
    }

    private func buildDepthStates() {
        let solidDepthDesc = MTLDepthStencilDescriptor()
        solidDepthDesc.depthCompareFunction = .less
        solidDepthDesc.isDepthWriteEnabled = true
        depthState = device.makeDepthStencilState(descriptor: solidDepthDesc)

        let wireDepthDesc = MTLDepthStencilDescriptor()
        wireDepthDesc.depthCompareFunction = .lessEqual
        wireDepthDesc.isDepthWriteEnabled = false
        wireframeDepthState = device.makeDepthStencilState(descriptor: wireDepthDesc)
    }

    private func buildGrid() {
        let gridExtent: Float = 100.0
        let vertices: [Vertex] = [
            Vertex(position: SIMD3(-gridExtent, 0, -gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
            Vertex(position: SIMD3( gridExtent, 0, -gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
            Vertex(position: SIMD3(-gridExtent, 0,  gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
            Vertex(position: SIMD3( gridExtent, 0, -gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
            Vertex(position: SIMD3( gridExtent, 0,  gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
            Vertex(position: SIMD3(-gridExtent, 0,  gridExtent), normal: SIMD3(0, 1, 0), texCoord: .zero),
        ]
        gridMesh = MetalMesh(device: device, vertices: vertices)
    }
}

// MARK: - MTKViewDelegate

extension Renderer: MTKViewDelegate {

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        viewportSize = SIMD2(Float(size.width), Float(size.height))
        camera.aspectRatio = Float(size.width / size.height)
    }

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let renderPassDescriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)
        else { return }

        renderPassDescriptor.colorAttachments[0].clearColor = MTLClearColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1.0)

        var uniforms = makeUniforms(modelMatrix: .identity)

        // Grid
        if showGrid, let grid = gridMesh {
            encoder.setRenderPipelineState(gridPipeline)
            encoder.setDepthStencilState(depthState)
            encoder.setVertexBuffer(grid.vertexBuffer, offset: 0, index: Int(BufferIndexVertices.rawValue))
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: Int(BufferIndexUniforms.rawValue))
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: grid.vertexCount)
        }

        // Scene nodes — solid pass
        encoder.setRenderPipelineState(solidPipeline)
        encoder.setDepthStencilState(depthState)

        var lightsBuffer = lights
        encoder.setFragmentBytes(&lightsBuffer, length: MemoryLayout<Light>.stride * 4, index: Int(BufferIndexLights.rawValue))

        for node in sceneNodes {
            guard let mesh = node.mesh else { continue }

            uniforms = makeUniforms(modelMatrix: node.worldTransform)
            encoder.setVertexBuffer(mesh.vertexBuffer, offset: 0, index: Int(BufferIndexVertices.rawValue))
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: Int(BufferIndexUniforms.rawValue))

            var material = node.material
            if node.id == selectedNodeID {
                material.baseColor = SIMD3(0.3, 0.6, 1.0)
            }
            encoder.setFragmentBytes(&material, length: MemoryLayout<MaterialUniforms>.stride, index: Int(BufferIndexMaterial.rawValue))

            if let indexBuffer = mesh.indexBuffer {
                encoder.drawIndexedPrimitives(
                    type: .triangle,
                    indexCount: mesh.indexCount,
                    indexType: .uint32,
                    indexBuffer: indexBuffer,
                    indexBufferOffset: 0
                )
            } else {
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: mesh.vertexCount)
            }
        }

        // Wireframe overlay pass
        if showWireframe {
            encoder.setRenderPipelineState(wireframePipeline)
            encoder.setDepthStencilState(wireframeDepthState)
            encoder.setTriangleFillMode(.lines)

            var wireMaterial = MaterialUniforms(
                baseColor: SIMD3(0.2, 0.2, 0.2),
                metallic: 0,
                emissive: .zero,
                roughness: 1,
                opacity: 0.3,
                _pad0: 0, _pad1: 0, _pad2: 0
            )
            encoder.setFragmentBytes(&wireMaterial, length: MemoryLayout<MaterialUniforms>.stride, index: Int(BufferIndexMaterial.rawValue))

            for node in sceneNodes {
                guard let mesh = node.mesh else { continue }

                uniforms = makeUniforms(modelMatrix: node.worldTransform)
                encoder.setVertexBuffer(mesh.vertexBuffer, offset: 0, index: Int(BufferIndexVertices.rawValue))
                encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: Int(BufferIndexUniforms.rawValue))

                if let indexBuffer = mesh.indexBuffer {
                    encoder.drawIndexedPrimitives(
                        type: .triangle,
                        indexCount: mesh.indexCount,
                        indexType: .uint32,
                        indexBuffer: indexBuffer,
                        indexBufferOffset: 0
                    )
                } else {
                    encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: mesh.vertexCount)
                }
            }

            encoder.setTriangleFillMode(.fill)
        }

        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    private func makeUniforms(modelMatrix: float4x4) -> Uniforms {
        let viewMatrix = camera.viewMatrix
        let modelView = viewMatrix * modelMatrix
        let normalMatrix = modelView.inverse.transpose

        return Uniforms(
            modelMatrix: modelMatrix,
            viewMatrix: viewMatrix,
            projectionMatrix: camera.projectionMatrix,
            normalMatrix: normalMatrix,
            cameraPosition: camera.position,
            _pad0: 0
        )
    }
}
