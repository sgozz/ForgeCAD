import Foundation

protocol CADCommand {
    var id: UUID { get }
    var commandDescription: String { get }

    func execute(on document: CADDocument) throws
    func undo(on document: CADDocument) throws
}

extension CADCommand {
    var id: UUID { UUID() }
}

struct AddFeatureCommand: CADCommand {
    let id = UUID()
    let feature: any Feature

    var commandDescription: String { "Add \(feature.name)" }

    func execute(on document: CADDocument) throws {
        document.appendFeature(feature)
        try document.rebuild(from: document.features.count - 1)
    }

    func undo(on document: CADDocument) throws {
        document.removeFeature(id: feature.id)
        try document.rebuild()
    }
}

struct RemoveFeatureCommand: CADCommand {
    let id = UUID()
    let featureID: UUID
    private(set) var removedFeature: (any Feature)?
    private(set) var removedIndex: Int?

    var commandDescription: String { "Remove feature" }

    mutating func captureState(from document: CADDocument) {
        if let index = document.features.firstIndex(where: { $0.id == featureID }) {
            removedFeature = document.features[index]
            removedIndex = index
        }
    }

    func execute(on document: CADDocument) throws {
        document.removeFeature(id: featureID)
        try document.rebuild()
    }

    func undo(on document: CADDocument) throws {
        guard let feature = removedFeature, let index = removedIndex else { return }
        document.insertFeature(feature, at: index)
        try document.rebuild(from: index)
    }
}

struct ModifyFeatureCommand: CADCommand {
    let id = UUID()
    let featureID: UUID
    let applyChange: (inout any Feature) -> Void
    let reverseChange: (inout any Feature) -> Void

    var commandDescription: String { "Modify feature" }

    func execute(on document: CADDocument) throws {
        document.modifyFeature(id: featureID, applyChange)
        if let index = document.features.firstIndex(where: { $0.id == featureID }) {
            try document.rebuild(from: index)
        }
    }

    func undo(on document: CADDocument) throws {
        document.modifyFeature(id: featureID, reverseChange)
        if let index = document.features.firstIndex(where: { $0.id == featureID }) {
            try document.rebuild(from: index)
        }
    }
}
