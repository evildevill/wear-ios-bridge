import Foundation

let sizes = [0, 1, 4, 20, 65, 185, 1_024, 100_000]
let mtus = [20, 23, 64, 185, 512]

for size in sizes {
    for mtu in mtus {
        let payload = Data((0..<size).map { UInt8($0 % 251) })
        let frames = BLEFramer.chunk(data: payload, preferredMTU: mtu)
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

print("BLEFramer tests passed")
