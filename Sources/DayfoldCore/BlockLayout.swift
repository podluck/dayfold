import Foundation

/// One timed task's position within a group of overlapping blocks.
public struct BlockPlacement: Identifiable {
    public let entry: Entry
    public let start: Int
    public var id: UUID { entry.id }
    public var end: Int { start + entry.minutes }
    public fileprivate(set) var column = 0
    public fileprivate(set) var columnCount = 1
}

public extension Plan {
    /// Use the same positions while dragging as after dropping. Replacing the
    /// dragged entry in place also keeps ties in planner order.
    func blocks(on day: Day, preview: Entry? = nil) -> [BlockPlacement] {
        var blocks = entries.compactMap { original -> BlockPlacement? in
            let item: Entry
            if let preview, preview.scheduledDay == day, preview.id == original.id {
                item = preview
            } else {
                item = original
            }
            guard item.day == day, let start = item.start else { return nil }
            return BlockPlacement(entry: item, start: start)
        }
        blocks.sort {
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.end > $1.end
        }

        var first = 0
        while first < blocks.count {
            var groupEnd = blocks[first].end
            var columnEnds: [Int] = []
            var next = first
            repeat {
                let block = blocks[next]
                // A block ending exactly at the next start frees its column.
                if let available = columnEnds.firstIndex(where: { $0 <= block.start }) {
                    blocks[next].column = available
                    columnEnds[available] = block.end
                } else {
                    blocks[next].column = columnEnds.count
                    columnEnds.append(block.end)
                }
                groupEnd = max(groupEnd, block.end)
                next += 1
            } while next < blocks.count && blocks[next].start < groupEnd
            for index in first..<next { blocks[index].columnCount = columnEnds.count }
            first = next
        }
        return blocks
    }
}
