import Foundation
import MochiLink

// Acts as the phone in the local network, for testing the Mac side without an iPhone:
//   mochi-link-probe "<pairing url>" ["message to the coordinator"] [seconds]
let arguments = CommandLine.arguments
guard arguments.count >= 2, let pairing = Pairing(text: arguments[1]) else {
    print("usage: mochi-link-probe <pairing url> [message] [seconds]"); exit(2)
}
let message = arguments.count > 2 ? arguments[2] : ""
let seconds = arguments.count > 3 ? Double(arguments[3]) ?? 20 : 20
let link = LinkChannel(pairing: pairing, side: .phone, useCloud: false)
link.onDirect = { up in print(up ? "connected directly" : "disconnected") }
link.onMessage = { frame in
    switch frame.message {
    case .welcome(let mac, let owner, _, _, _): print("welcome from \(mac) (\(owner))")
    case .history(let lines): print("history: \(lines.count) lines" + (lines.last.map { ", last: \($0.from): \($0.text.prefix(80))" } ?? ""))
    case .snapshot(let team): print("team \(team.project): " + team.members.map { "\($0.name)\($0.working ? " (working)" : "")" }.joined(separator: ", ") + "; routines: \(team.routines.count)")
    case .chat(let line): print("chat [\(line.kind.rawValue)] \(line.from): \(line.text.prefix(200))")
    case .unpair: print("unpaired by the Mac")
    default: print("other: \(frame.message)")
    }
}
link.start()
Task {
    for _ in 0..<100 where !link.linked { try? await Task.sleep(for: .milliseconds(100)) }
    _ = try? await link.send(.hello(device: "Probe iPhone", app: "probe"))
    if !message.isEmpty {
        try? await Task.sleep(for: .seconds(1))
        _ = try? await link.send(.chat(ChatLine(kind: .user, from: "", text: message)))
        print("sent: \(message)")
    }
}
RunLoop.main.run(until: Date().addingTimeInterval(seconds))
link.stop()
