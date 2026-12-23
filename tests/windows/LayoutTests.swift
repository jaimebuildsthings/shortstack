import CoreGraphics
import Testing

@testable import Windows

private let area = CGRect(x: 0, y: 0, width: 1600, height: 1000)

@Test func measuresFromTheTopOfTheMainDisplay() {
  // A display of 800 high above a main display of 1000, with a menu bar of 25
  let above = CGRect(x: 0, y: 1000, width: 1200, height: 775)
  #expect(
    fromTop(above, mainHeight: 1000) == CGRect(x: 0, y: -775, width: 1200, height: 775))
}

// MARK: Cascade

@Test func oneWindowTakesTheWholeDisplay() {
  #expect(cascadeSteps(in: area, windows: 1) == 0)
  #expect(cascadeFrame(0, steps: 0, in: area) == area)
}

@Test func lastWindowOfTheCascadeEndsAtTheCornerOfTheDisplay() {
  let display = CGRect(x: 100, y: 50, width: 1600, height: 1000)
  #expect(cascadeSteps(in: display, windows: 3) == 2)
  #expect(
    cascadeFrame(0, steps: 2, in: display) == CGRect(x: 100, y: 50, width: 1536, height: 936))
  #expect(
    cascadeFrame(2, steps: 2, in: display) == CGRect(x: 164, y: 114, width: 1536, height: 936))
}

@Test func manyWindowsStartAgainAtTheTopLeft() {
  // 35% of 1000 leaves room for 10 steps of 32
  #expect(cascadeSteps(in: area, windows: 30) == 10)
  #expect(cascadeFrame(10, steps: 10, in: area).origin == CGPoint(x: 320, y: 320))
  #expect(cascadeFrame(11, steps: 10, in: area).origin == CGPoint(x: 0, y: 0))
}

@Test func displayWithoutWindowsHasNoSteps() {
  #expect(cascadeSteps(in: area, windows: 0) == 0)
}

@Test(arguments: [
  (CGPoint(x: 100, y: 50), 0),
  (CGPoint(x: 164, y: 114), 2),
  (CGPoint(x: 167, y: 111), 2),  // An app can be a few points off
  (CGPoint(x: 180, y: 130), nil),  // Between two places
  (CGPoint(x: 164, y: 50), nil),  // Moved sideways
  (CGPoint(x: 68, y: 18), nil),  // Before the first place
])
func findsThePlaceInTheCascade(origin: CGPoint, slot: Int?) {
  let display = CGRect(x: 100, y: 50, width: 1600, height: 1000)
  let frame = CGRect(origin: origin, size: CGSize(width: 800, height: 600))
  #expect(cascadeSlot(of: frame, in: display) == slot)
}

// MARK: Displays

@Test func windowBelongsToTheDisplayThatShowsMostOfIt() {
  let areas = [area, CGRect(x: 1600, y: 0, width: 1600, height: 1000)]
  #expect(displayIndex(of: CGRect(x: 1300, y: 0, width: 800, height: 600), in: areas) == 1)
  #expect(displayIndex(of: CGRect(x: 1100, y: 0, width: 800, height: 600), in: areas) == 0)
}

@Test func findsTheDisplayOnEachSide() {
  let areas = [
    area,
    CGRect(x: -1600, y: 0, width: 1600, height: 1000),
    CGRect(x: 1600, y: 0, width: 1600, height: 1000),
    CGRect(x: 0, y: -1000, width: 1600, height: 1000),
    CGRect(x: 0, y: 1000, width: 1600, height: 1000),
  ]
  #expect(display("left", of: 0, in: areas) == 1)
  #expect(display("right", of: 0, in: areas) == 2)
  #expect(display("up", of: 0, in: areas) == 3)
  #expect(display("down", of: 0, in: areas) == 4)
}

@Test func takesTheNearestOfTwoDisplaysOnASide() {
  let areas = [
    area,
    CGRect(x: 3200, y: 0, width: 1600, height: 1000),
    CGRect(x: 1600, y: 0, width: 1600, height: 1000),
  ]
  #expect(display("right", of: 0, in: areas) == 2)
}

@Test func displayBesideIsPreferredToANearerOneAtTheCorner() {
  let areas = [
    area,
    CGRect(x: 1000, y: 1000, width: 1600, height: 1000),
    CGRect(x: 1600, y: 0, width: 1600, height: 1000),
  ]
  #expect(display("right", of: 0, in: areas) == 2)
}

@Test func displayAtTheCornerCountsOnlyIfItIsClearlyOnThatSide() {
  let corner = CGRect(x: 1600, y: 1000, width: 1600, height: 1000)
  #expect(display("right", of: 0, in: [area, corner]) == 1)
  // Below, and a little to the right
  let below = CGRect(x: 200, y: 1000, width: 1600, height: 1000)
  #expect(display("right", of: 0, in: [area, below]) == nil)
}

@Test func nextDisplayStartsAgainAfterTheLast() {
  let areas = [area, CGRect(x: 1600, y: 0, width: 1600, height: 1000)]
  #expect(display("next", of: 0, in: areas) == 1)
  #expect(display("next", of: 1, in: areas) == 0)
  #expect(display("next", of: 0, in: [area]) == nil)
}

@Test func windowKeepsItsShareOfTheOtherDisplay() {
  let half = CGRect(x: 1600, y: 100, width: 800, height: 500)
  #expect(
    translate(CGRect(x: 400, y: 200, width: 800, height: 600), from: area, to: half)
      == CGRect(x: 1800, y: 200, width: 400, height: 300))
}

@Test func windowIsNeverLargerThanTheOtherDisplay() {
  let half = CGRect(x: 1600, y: 0, width: 800, height: 500)
  #expect(
    translate(CGRect(x: 0, y: 0, width: 2000, height: 1200), from: area, to: half).size
      == CGSize(width: 800, height: 500))
}
