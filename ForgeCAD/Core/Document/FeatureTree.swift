import Foundation

@Observable
final class FeatureTree {
    private(set) var features: [any Feature] = []
    var rollbackIndex: Int?

    var activeFeatures: [any Feature] {
        guard let idx = rollbackIndex else { return features }
        return Array(features.prefix(idx))
    }

    var isRolledBack: Bool { rollbackIndex != nil }

    func append(_ feature: any Feature) {
        if let idx = rollbackIndex {
            features.removeSubrange(idx...)
            rollbackIndex = nil
        }
        features.append(feature)
    }

    func insert(_ feature: any Feature, at index: Int) {
        features.insert(feature, at: min(index, features.count))
    }

    func remove(id: UUID) {
        features.removeAll { $0.id == id }
    }

    func feature(withID id: UUID) -> (any Feature)? {
        features.first { $0.id == id }
    }

    func index(of featureID: UUID) -> Int? {
        features.firstIndex { $0.id == featureID }
    }

    func modify(id: UUID, _ transform: (inout any Feature) -> Void) {
        guard let index = features.firstIndex(where: { $0.id == id }) else { return }
        transform(&features[index])
    }

    func rollback(to index: Int) {
        rollbackIndex = max(0, min(index, features.count))
    }

    func rollForward() {
        rollbackIndex = nil
    }

    func reorder(from source: IndexSet, to destination: Int) {
        features.move(fromOffsets: source, toOffset: destination)
    }

    func suppress(id: UUID) {
        modify(id: id) { $0.isSuppressed = true }
    }

    func unsuppress(id: UUID) {
        modify(id: id) { $0.isSuppressed = false }
    }
}
