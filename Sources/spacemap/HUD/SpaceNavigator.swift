import Foundation

enum SpaceNavigationDirection {
    case left
    case right
    case up
    case down
}

enum SpaceNavigator {
    private static func clampedColumns(_ columns: Int) -> Int { max(columns, 1) }

    static func navigableSpaceIndices(activeSpaceIndices: [Int], maxSpaces: Int) -> [Int] {
        let limit = min(max(maxSpaces, 0), 16)
        return Array(Set(activeSpaceIndices))
            .filter { $0 >= 1 && $0 <= limit }
            .sorted()
    }

    /// One drawn row: the positions it covers and the empty cells centred
    /// before it, which is how SwiftUI draws a short final row.
    private struct Row {
        let start: Int
        let length: Int
        let leadingOffset: Int
    }

    private static func rows(count: Int, columns: Int) -> [Row] {
        let columnCount = clampedColumns(columns)
        return stride(from: 0, to: count, by: columnCount).map { start in
            let length = min(columnCount, count - start)
            return Row(start: start, length: length, leadingOffset: (columnCount - length) / 2)
        }
    }

    static func destination(
        from currentSpaceIndex: Int,
        visibleSpaceIndices: [Int],
        columns: Int,
        direction: SpaceNavigationDirection
    ) -> Int? {
        guard !visibleSpaceIndices.isEmpty else { return nil }
        guard let currentPosition = visibleSpaceIndices.firstIndex(of: currentSpaceIndex) else {
            return visibleSpaceIndices.first
        }

        let gridRows = rows(count: visibleSpaceIndices.count, columns: columns)
        guard let rowIndex = gridRows.firstIndex(where: {
            currentPosition >= $0.start && currentPosition < $0.start + $0.length
        }) else {
            return nil
        }
        let row = gridRows[rowIndex]

        switch direction {
        case .left:
            let targetPosition = currentPosition == row.start ? row.start + row.length - 1 : currentPosition - 1
            return visibleSpaceIndices[targetPosition]

        case .right:
            let targetPosition = currentPosition + 1 == row.start + row.length ? row.start : currentPosition + 1
            return visibleSpaceIndices[targetPosition]

        case .up, .down:
            // Rows are centred, so follow the column the cell is drawn in.
            let drawnColumn = row.leadingOffset + (currentPosition - row.start)
            let targetRowIndex = direction == .down
                ? (rowIndex + 1) % gridRows.count
                : (rowIndex - 1 + gridRows.count) % gridRows.count
            let targetRow = gridRows[targetRowIndex]
            let targetOffset = min(max(drawnColumn - targetRow.leadingOffset, 0), targetRow.length - 1)
            return visibleSpaceIndices[targetRow.start + targetOffset]
        }
    }

    static func destinationAcrossDisplays(
        from currentSpaceIndex: Int,
        displaySpaceIndices: [[Int]],
        maxSpaces: Int,
        columns: Int,
        direction: SpaceNavigationDirection
    ) -> Int? {
        let displays = displaySpaceIndices
            .map { navigableSpaceIndices(activeSpaceIndices: $0, maxSpaces: maxSpaces) }
            .filter { !$0.isEmpty }
        guard !displays.isEmpty else { return nil }
        guard let currentDisplayPosition = displays.firstIndex(where: { $0.contains(currentSpaceIndex) }) else {
            return displays.first?.first
        }

        let currentDisplay = displays[currentDisplayPosition]
        guard let localTarget = destination(
            from: currentSpaceIndex,
            visibleSpaceIndices: currentDisplay,
            columns: columns,
            direction: direction
        ) else {
            return nil
        }
        guard wrapsWithinGrid(
            from: currentSpaceIndex,
            visibleSpaceIndices: currentDisplay,
            columns: columns,
            direction: direction
        ), displays.count > 1 else {
            return localTarget
        }

        let step: Int
        switch direction {
        case .left, .up: step = -1
        case .right, .down: step = 1
        }
        let targetDisplayPosition = (currentDisplayPosition + step + displays.count) % displays.count
        let targetDisplay = displays[targetDisplayPosition]
        return step > 0 ? targetDisplay.first : targetDisplay.last
    }

    private static func wrapsWithinGrid(
        from currentSpaceIndex: Int,
        visibleSpaceIndices: [Int],
        columns: Int,
        direction: SpaceNavigationDirection
    ) -> Bool {
        guard let currentPosition = visibleSpaceIndices.firstIndex(of: currentSpaceIndex) else {
            return false
        }
        let gridRows = rows(count: visibleSpaceIndices.count, columns: columns)
        guard let rowIndex = gridRows.firstIndex(where: {
            currentPosition >= $0.start && currentPosition < $0.start + $0.length
        }) else {
            return false
        }
        let row = gridRows[rowIndex]

        switch direction {
        case .left:
            return currentPosition == row.start
        case .right:
            return currentPosition + 1 == row.start + row.length
        case .up:
            return rowIndex == 0
        case .down:
            return rowIndex == gridRows.count - 1
        }
    }
}
