// Asks Shortstack Daemon.app what to do. This app may control other apps, so it does
// not take orders from its arguments, which any program could give it.

import Foundation
import MachO

/// Shortstack Daemon.app has the same protocol
@objc(ShortstackRequests) protocol Requests {
  func next(_ reply: @escaping ([String]) -> Void)
}

/// The code hash of the daemon that this app was installed with. The install script
/// puts it into the program itself, where it is part of what the permission is for.
func daemonHash() -> String? {
  var size: UInt = 0
  let header = #dsohandle.assumingMemoryBound(to: mach_header_64.self)
  guard let start = getsectiondata(header, "__TEXT", "__daemon", &size) else { return nil }
  return String(decoding: UnsafeBufferPointer(start: start, count: Int(size)), as: UTF8.self)
}

/// What the daemon wants done, or why there is nothing to do
func nextRequest() -> (request: [String], problem: String?) {
  guard let hash = daemonHash() else { return ([], "built without the hash of the daemon") }
  let connection = NSXPCConnection(machServiceName: "shortstack.daemon")
  connection.remoteObjectInterface = NSXPCInterface(with: Requests.self)
  // macOS refuses the answer of any other program, also of one that took the name
  connection.setCodeSigningRequirement("cdhash H\"\(hash)\"")
  connection.resume()
  defer { connection.invalidate() }

  var answer: (request: [String], problem: String?) = ([], "the daemon did not answer")
  let answered = DispatchSemaphore(value: 0)
  let daemon = connection.remoteObjectProxyWithErrorHandler {
    answer.problem = $0.localizedDescription
    answered.signal()
  }
  (daemon as? Requests)?.next {
    answer = ($0, $0.isEmpty ? "the daemon asked for nothing" : nil)
    answered.signal()
  }
  // Another program could have taken the name, and never answer
  guard answered.wait(timeout: .now() + 5) == .success else {
    return ([], "the daemon did not answer")
  }
  return answer
}
