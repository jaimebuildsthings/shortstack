// Tells Shortstack.app what to do. That app may control other apps, so it takes no
// arguments, which any program could give it: it asks this one, and checks that the
// answer comes from the build it was installed with.

import Foundation

/// Shortstack.app has the same protocol
@objc(ShortstackRequests) protocol Requests {
  func next(_ reply: @escaping ([String]) -> Void)
}

/// What is still to be done, the oldest first
struct RequestQueue {
  private var waiting: [(id: UUID, request: [String], time: Date)] = []

  mutating func add(_ request: [String], at time: Date) -> UUID {
    let id = UUID()
    waiting.append((id, request, time))
    return id
  }

  mutating func remove(_ id: UUID) { waiting.removeAll { $0.id == id } }

  /// Takes out the next request, or an empty one. One that has waited for long is
  /// dropped: Shortstack did not start for it, and it would now come as a surprise.
  mutating func next(at time: Date) -> [String] {
    waiting.removeAll { time.timeIntervalSince($0.time) > 10 }
    return waiting.isEmpty ? [] : waiting.removeFirst().request
  }
}

final class RequestServer: NSObject, NSXPCListenerDelegate, Requests {
  // Only used on the main thread
  private var queue = RequestQueue()
  // launchd knows this app by the name, from the agent that the install script writes
  private let listener = NSXPCListener(machServiceName: "shortstack.daemon")

  func start() {
    listener.delegate = self
    listener.resume()
  }

  func add(_ request: [String]) -> UUID { queue.add(request, at: Date()) }

  func remove(_ id: UUID) { queue.remove(id) }

  func next(_ reply: @escaping ([String]) -> Void) {
    DispatchQueue.main.async { reply(self.queue.next(at: Date())) }
  }

  func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection)
    -> Bool
  {
    connection.exportedInterface = NSXPCInterface(with: Requests.self)
    connection.exportedObject = self
    connection.resume()
    return true
  }
}
