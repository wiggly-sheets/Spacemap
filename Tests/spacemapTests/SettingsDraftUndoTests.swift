import XCTest
@testable import spacemap

final class SettingsDraftUndoTests: XCTestCase {

    private final class Disk {
        var config: SpacemapConfig
        init(_ config: SpacemapConfig) { self.config = config }
    }

    private func makeDraft(manager: UndoManager, disk: Disk) -> SettingsDraft {
        SettingsDraft(
            config: disk.config,
            debounce: 60,
            load: { disk.config },
            save: { config in
                disk.config = config
                return true
            },
            undoManager: manager
        )
    }

    func testBurstOfEditsCoalescesIntoOneUndoStep() {
        let disk = Disk(.default)
        let manager = UndoManager()
        let draft = makeDraft(manager: manager, disk: disk)
        let originalCols = draft.config.cols

        draft.set(3, at: \.cols)
        draft.set(4, at: \.cols)
        draft.set(5, at: \.cols)
        XCTAssertFalse(manager.canUndo, "nothing registers before the debounced save")

        draft.flush()
        XCTAssertTrue(manager.canUndo)
        XCTAssertEqual(disk.config.cols, 5)

        manager.undo()
        XCTAssertEqual(draft.config.cols, originalCols)
        draft.flush()
        XCTAssertEqual(disk.config.cols, originalCols,
                       "undo saves through the normal debounced path")

        manager.redo()
        XCTAssertEqual(draft.config.cols, 5)
        draft.flush()
        XCTAssertEqual(disk.config.cols, 5)
    }

    func testUnchangedFlushRegistersNoUndo() {
        let disk = Disk(.default)
        let manager = UndoManager()
        let draft = makeDraft(manager: manager, disk: disk)

        draft.set(draft.config.cols, at: \.cols)
        draft.flush()
        XCTAssertFalse(manager.canUndo)
    }

    func testBulkReplacementUndoRestoresWholeConfigSnapshot() {
        let disk = Disk(.default)
        let manager = UndoManager()
        let draft = makeDraft(manager: manager, disk: disk)
        let previous = draft.config

        var replaced = SpacemapConfig.default
        replaced.cols = 2
        replaced.rows = 1
        disk.config = replaced
        draft.reload()
        draft.registerReplacementUndo(previous: previous)

        XCTAssertEqual(draft.config.cols, 2)
        XCTAssertTrue(manager.canUndo)

        manager.undo()
        XCTAssertEqual(draft.config.cols, previous.cols)
        XCTAssertEqual(draft.config.rows, previous.rows)
        draft.flush()
        XCTAssertEqual(disk.config.cols, previous.cols)

        manager.redo()
        XCTAssertEqual(draft.config.cols, 2)
        XCTAssertEqual(draft.config.rows, 1)
    }
}