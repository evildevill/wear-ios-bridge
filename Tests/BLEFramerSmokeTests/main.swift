import Foundation

let sizes = [0, 1, 4, 20, 65, 185, 1_024, 100_000]
let mtus = [20, 23, 64, 185, 512]

for size in sizes {
    for mtu in mtus {
        let payload = Data((0..<size).map { UInt8($0 % 251) })
        let frames = BLEFramer.chunk(data: payload, preferredMTU: mtu)
        let expectedFrames = max(1, Int(ceil(Double(size) / Double(mtu - 16))))
        if expectedFrames > BLEFramer.maxFramesPerMessage {
            precondition(frames.isEmpty, "Oversized message was chunked for size \(size), MTU \(mtu)")
            continue
        }
        precondition(!frames.isEmpty, "No frames for size \(size), MTU \(mtu)")
        precondition(frames.allSatisfy { $0.count <= mtu }, "Frame exceeded MTU")
        precondition(frames.allSatisfy(BLEFramer.isFrame), "Frame magic missing")

        let assembler = BLEFrameAssembler()
        var result: Data?
        for frame in frames.reversed() {
            if let complete = assembler.consume(frame) {
                result = complete
            }
        }
        precondition(result == payload, "Reassembly mismatch for size \(size), MTU \(mtu)")
    }
}

func hostileFrame(messageID: UInt8, sequence: UInt16, total: UInt16) -> Data {
    var frame = Data([0x57, 0x4F, 0x42, 0x31, 0, 0, 0, 0, 0, 0, 0, messageID])
    frame.append(contentsOf: [UInt8(sequence >> 8), UInt8(sequence & 0xFF)])
    frame.append(contentsOf: [UInt8(total >> 8), UInt8(total & 0xFF)])
    frame.append(0xAB)
    return frame
}

let bounded = BLEFrameAssembler()
precondition(bounded.consume(hostileFrame(messageID: 1, sequence: 0, total: 0xFFFF)) == nil, "Accepted total 0xFFFF")
let justOver = UInt16(BLEFramer.maxFramesPerMessage + 1)
precondition(bounded.consume(hostileFrame(messageID: 1, sequence: 0, total: justOver)) == nil, "Accepted total above cap")
precondition(bounded.inFlightMessageCount == 0, "Oversized frame was buffered")

let evicting = BLEFrameAssembler()
for id in 1...8 {
    precondition(evicting.consume(hostileFrame(messageID: UInt8(id), sequence: 0, total: 2)) == nil)
}
precondition(evicting.inFlightMessageCount == 4, "In-flight cap not enforced: \(evicting.inFlightMessageCount)")
precondition(
    evicting.consume(hostileFrame(messageID: 8, sequence: 1, total: 2)) == Data([0xAB, 0xAB]),
    "Newest in-flight message failed to complete"
)

print("BLEFramer tests passed")
