import Foundation

@Observable
final class CADDocument {
    let id: UUID
    var name: String
    let featureTree = FeatureTree()
    let commandStack = CommandStack()

    private(set) var bodies: [UUID: BRepBody] = [:]
    private(set) var lastError: FeatureError?
    private(set) var isDirty: Bool = false

    var features: [any Feature] { featureTree.features }

    init(id: UUID = UUID(), name: String = "Untitled") {
        self.id = id
        self.name = name
    }

    func appendFeature(_ feature: any Feature) {
        featureTree.append(feature)
        isDirty = true
    }

    func insertFeature(_ feature: any Feature, at index: Int) {
        featureTree.insert(feature, at: index)
        isDirty = true
    }

    func removeFeature(id: UUID) {
        featureTree.remove(id: id)
        bodies.removeValue(forKey: id)
        isDirty = true
    }

    func modifyFeature(id: UUID, _ transform: (inout any Feature) -> Void) {
        featureTree.modify(id: id, transform)
        isDirty = true
    }

    func rebuild(from startIndex: Int = 0) throws {
        lastError = nil
        let active = featureTree.activeFeatures

        guard startIndex < active.count else { return }

        for i in startIndex..<active.count {
            let feature = active[i]
            guard !feature.isSuppressed else { continue }

            let previousBody = i > 0 ? bodies[active[i - 1].id] : nil
            let context = RebuildContext(bodies: bodies, previousBody: previousBody)

            do {
                let result = try feature.rebuild(context: context)
                bodies[feature.id] = result
            } catch let error as FeatureError {
                lastError = error
                throw error
            }
        }

        isDirty = true
    }

    func executeCommand(_ command: any CADCommand) throws {
        try commandStack.execute(command, on: self)
    }

    func undo() throws {
        try commandStack.undo(on: self)
    }

    func redo() throws {
        try commandStack.redo(on: self)
    }

    func markClean() {
        isDirty = false
    }
}
