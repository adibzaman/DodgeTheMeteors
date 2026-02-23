# Dodge the Meteors (iOS 17+)

A complete SpriteKit arcade mini-game wrapped in SwiftUI.

## Requirements

- macOS with **Xcode 15+** installed
- iOS 17 simulator runtime (e.g. iPhone 17 Simulator)

No external dependencies are required.

## Open and Run

1. Clone or download this repository.
2. Open `DodgeTheMeteors.xcodeproj` in Xcode.
3. In the top toolbar, choose the **DodgeTheMeteors** scheme.
4. Select an iOS Simulator device (for example **iPhone 17**).
5. Press **⌘R** to build and run.

## Gameplay

- Tap the **left half** of the screen to move the ship left.
- Tap the **right half** of the screen to move the ship right.
- Meteors fall from the top at random positions.
- Score increases when meteors pass below the screen.
- Difficulty ramps over time by:
  - increasing spawn frequency
  - increasing meteor fall speed
- If a meteor collides with the ship:
  - an explosion effect appears
  - game over overlay is shown
  - final score is displayed
  - tap **Restart** to play again

## Project Structure

```text
DodgeTheMeteors.xcodeproj/
DodgeTheMeteors/
  Assets.xcassets/
  ContentView.swift
  DodgeTheMeteorsApp.swift
  GameScene.swift
```

## Notes

- The project uses SwiftUI's `SpriteView(scene:)` as the app entry point.
- Collision detection uses `SKPhysicsContactDelegate`.
- Sound effects use built-in iOS system sounds via `AudioToolbox` (no bundled audio files needed).
