import Carbon.HIToolbox
import CoreGraphics
import Testing

@testable import Windows

@Test func pressesTheModifiersOfTheShortcut() {
  #expect(eventFlags(cmdKey | shiftKey) == [.maskCommand, .maskShift])
  #expect(eventFlags(controlKey | optionKey) == [.maskControl, .maskAlternate])
  #expect(eventFlags(0) == [])
}
