import Foundation

struct BLEFrameChunk {
    let messageID: UInt64
    let sequence: Int
    let total: Int
    let payload: Data
}

final class BLEFrameAssembler {
    private var buffers: [UInt64: (total: Int, chunks: [Int: Data], updatedAt: Date)] = [:]
    private let ttl: TimeInterval = 30
    // The transport is strictly sequential per direction, so more than one or two
    // partial messages at once means the peer is misbehaving.
    private let maxInFlightMessages = 4

    var inFlightMessageCount: Int { buffers.count }

    func reset() {
        buffers.removeAll()
    }

    func consume(_ data: Data) -> Data? {
        guard let chunk = BLEFramer.decode(data) else { return nil }

        if chunk.total == 1 {
            return chunk.payload
        }

        pruneExpired()

        if buffers[chunk.messageID] == nil, buffers.count >= maxInFlightMessages,
           let stalest = buffers.min(by: { $0.value.updatedAt < $1.value.updatedAt }) {
            buffers.removeValue(forKey: stalest.key)
        }

        var entry = buffers[chunk.messageID] ?? (total: chunk.total, chunks: [:], updatedAt: Date())
        guard entry.total == chunk.total else {
            buffers.removeValue(forKey: chunk.messageID)
            return nil
        }

        entry.chunks[chunk.sequence] = chunk.payload
        entry.updatedAt = Date()
        buffers[chunk.messageID] = entry

        guard entry.chunks.count == entry.total else { return nil }

        let ordered = (0..<entry.total).compactMap { entry.chunks[$0] }
        guard ordered.count == entry.total else { return nil }

        buffers.removeValue(forKey: chunk.messageID)
        return ordered.reduce(into: Data()) { $0.append($1) }
    }

    private func pruneExpired() {
        let cutoff = Date().addingTimeInterval(-ttl)
        buffers = buffers.filter { $0.value.updatedAt > cutoff }
    }
}

enum BLEFramer {
    private static let magic: [UInt8] = [0x57, 0x4F, 0x42, 0x31] // WOB1
    private static let headerSize = 16
    // The largest legitimate message (a ~20 KB base64 icon JSON) is ~5 000 frames
    // at the 4-byte payload floor; anything near the UInt16 ceiling is hostile.
    static let maxFramesPerMessage = 16_384

    static func isFrame(_ data: Data) -> Bool {
        guard data.count >= headerSize else { return false }
        return data.prefix(magic.count).elementsEqual(magic)
    }

    static func chunk(data: Data, preferredMTU: Int) -> [Data] {
        let payloadSize = max(1, preferredMTU - headerSize)
        let total = max(1, Int(ceil(Double(data.count) / Double(payloadSize))))
        guard total <= maxFramesPerMessage else { return [] }

        let identifier = messageIdentifier()
        var frames: [Data] = []
        frames.reserveCapacity(total)

        for sequence in 0..<total {
            let start = sequence * payloadSize
            let end = min(start + payloadSize, data.count)
            let payload = start < end ? data.subdata(in: start..<end) : Data()
            frames.append(encode(
                messageID: identifier,
                sequence: UInt16(sequence),
                total: UInt16(total),
                payload: payload
            ))
        }

        return frames
    }

    fileprivate static func decode(_ data: Data) -> BLEFrameChunk? {
        guard isFrame(data) else { return nil }

        let bytes = [UInt8](data)
        let messageID = bytes[4..<12].reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
        let sequence = Int(UInt16(bytes[12]) << 8 | UInt16(bytes[13]))
        let total = Int(UInt16(bytes[14]) << 8 | UInt16(bytes[15]))

        guard total > 0, total <= maxFramesPerMessage, sequence < total else { return nil }
        return BLEFrameChunk(
            messageID: messageID,
            sequence: sequence,
            total: total,
            payload: data.dropFirst(headerSize)
        )
    }

    private static func encode(
        messageID: UInt64,
        sequence: UInt16,
        total: UInt16,
        payload: Data
    ) -> Data {
        var frame = Data(magic)
        frame.reserveCapacity(headerSize + payload.count)

        for shift in stride(from: 56, through: 0, by: -8) {
            frame.append(UInt8((messageID >> UInt64(shift)) & 0xFF))
        }
        frame.append(UInt8((sequence >> 8) & 0xFF))
        frame.append(UInt8(sequence & 0xFF))
        frame.append(UInt8((total >> 8) & 0xFF))
        frame.append(UInt8(total & 0xFF))
        frame.append(payload)
        return frame
    }

    private static func messageIdentifier() -> UInt64 {
        withUnsafeBytes(of: UUID().uuid) { bytes in
            bytes.prefix(8).reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
        }
    }
}
