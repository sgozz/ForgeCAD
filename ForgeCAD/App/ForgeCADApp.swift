import SwiftUI
import MetalKit

@main
struct ForgeCADApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
        }
    }
}

@Observable
final class AppState {
    let document = CADDocument(name: "Untitled")
    var renderer: Renderer?
    let gestureManager = GestureManager()
    let exportManager = ExportManager()

    var selectedTool: Tool = .select
    var selectedNodeID: UUID?
    var selectedFeatureID: UUID?
    var showWireframe: Bool = true
    var isOrthographic: Bool = false

    init() {
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Metal is not supported on this device")
        }
        self.renderer = Renderer(device: device)
        gestureManager.renderer = renderer

        addDemoPrimitives(device: device)
    }

    func addPrimitive(_ type: Tool) {
        guard let device = renderer?.device else { return }
        let mesh: MetalMesh?
        let name: String

        switch type {
        case .box:
            mesh = PrimitiveGenerator.box(width: 5, height: 5, depth: 5, device: device)
            name = "Box"
        case .cylinder:
            mesh = PrimitiveGenerator.cylinder(radius: 2.5, height: 5, device: device)
            name = "Cylinder"
        case .sphere:
            mesh = PrimitiveGenerator.sphere(radius: 3, device: device)
            name = "Sphere"
        default:
            return
        }

        guard let mesh else { return }

        let node = RenderNode(name: name, mesh: mesh)
        renderer?.sceneNodes.append(node)
        selectedNodeID = node.id
        renderer?.selectedNodeID = node.id
    }

    func deleteSelected() {
        guard let id = selectedNodeID else { return }
        renderer?.sceneNodes.removeAll { $0.id == id }
        selectedNodeID = nil
        renderer?.selectedNodeID = nil
    }

    private func addDemoPrimitives(device: MTLDevice) {
        if let box = PrimitiveGenerator.box(width: 5, height: 5, depth: 5, device: device) {
            let node = RenderNode(name: "Demo Box", mesh: box)
            node.position = SIMD3(-4, 2.5, 0)
            node.material.baseColor = SIMD3(0.3, 0.5, 0.8)
            renderer?.sceneNodes.append(node)
        }

        if let cyl = PrimitiveGenerator.cylinder(radius: 2, height: 6, device: device) {
            let node = RenderNode(name: "Demo Cylinder", mesh: cyl)
            node.position = SIMD3(4, 3, 0)
            node.material.baseColor = SIMD3(0.8, 0.4, 0.3)
            node.material.metallic = 0.7
            renderer?.sceneNodes.append(node)
        }

        if let sphere = PrimitiveGenerator.sphere(radius: 2.5, device: device) {
            let node = RenderNode(name: "Demo Sphere", mesh: sphere)
            node.position = SIMD3(0, 2.5, 5)
            node.material.baseColor = SIMD3(0.4, 0.7, 0.4)
            node.material.roughness = 0.8
            renderer?.sceneNodes.append(node)
        }
    }
}
