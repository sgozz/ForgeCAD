import Foundation
import Combine

@Observable
final class CommandStack {
    private(set) var undoStack: [any CADCommand] = []
    private(set) var redoStack: [any CADCommand] = []

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var undoDescription: String? { undoStack.last?.commandDescription }
    var redoDescription: String? { redoStack.last?.commandDescription }

    func execute(_ command: any CADCommand, on document: CADDocument) throws {
        try command.execute(on: document)
        undoStack.append(command)
        redoStack.removeAll()
    }

    func undo(on document: CADDocument) throws {
        guard let command = undoStack.popLast() else { return }
        try command.undo(on: document)
        redoStack.append(command)
    }

    func redo(on document: CADDocument) throws {
        guard let command = redoStack.popLast() else { return }
        try command.execute(on: document)
        undoStack.append(command)
    }

    func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
    }
}
