import Foundation
import Testing

@testable import Daemon

private let start = Date(timeIntervalSince1970: 0)

@Test func givesEachRequestOnceTheOldestFirst() {
  var queue = RequestQueue()
  _ = queue.add(["fill"], at: start)
  _ = queue.add(["window", "2"], at: start)
  #expect(queue.next(at: start) == ["fill"])
  #expect(queue.next(at: start) == ["window", "2"])
  #expect(queue.next(at: start) == [])
}

@Test func dropsARequestThatNobodyCameFor() {
  var queue = RequestQueue()
  _ = queue.add(["fill"], at: start)
  _ = queue.add(["cascade"], at: start + 5)
  #expect(queue.next(at: start + 11) == ["cascade"])
}

@Test func forgetsARequestThatShortstackCouldNotStartFor() {
  var queue = RequestQueue()
  let failed = queue.add(["fill"], at: start)
  _ = queue.add(["cascade"], at: start)
  queue.remove(failed)
  #expect(queue.next(at: start) == ["cascade"])
}
