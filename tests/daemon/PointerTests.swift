import Testing

@testable import Daemon

@Test(arguments: [
  ("com.apple.Safari", true),
  ("org.mozilla.firefox", true),
  ("com.binarynights.ForkLift-3", true),
  ("com.google.Chrome", false),  // Would go back twice
  ("com.applesauce.App", false),
])
func swipesOnlyInAppsThatIgnoreTheSideButtons(app: String, swipe: Bool) {
  #expect(needsSwipe(app) == swipe)
}
