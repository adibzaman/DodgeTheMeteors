import SpriteKit
import AudioToolbox

final class GameScene: SKScene, SKPhysicsContactDelegate {
    // MARK: - Physics Categories

    private struct PhysicsCategory {
        static let none: UInt32 = 0
        static let ship: UInt32 = 1 << 0
        static let meteor: UInt32 = 1 << 1
        static let worldBottom: UInt32 = 1 << 2
    }

    // MARK: - Game Nodes

    private let ship = SKShapeNode(rectOf: CGSize(width: 44, height: 24), cornerRadius: 6)
    private var shipTrailEmitter: SKEmitterNode?

    // MARK: - Game State

    private var gameIsOver = false
    private var score = 0
    private var scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    // Spawn + difficulty tuning
    private var spawnInterval: TimeInterval = 1.1
    private var minSpawnInterval: TimeInterval = 0.28
    private var meteorFallDuration: TimeInterval = 3.6
    private var minMeteorFallDuration: TimeInterval = 1.2

    private let spawnActionKey = "spawnMeteors"
    private let difficultyActionKey = "increaseDifficulty"

    // Overlay
    private let overlayName = "gameOverOverlay"
    private let restartButtonName = "restartButton"

    override func didMove(to view: SKView) {
        backgroundColor = .black
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self

        setupWorldBoundaries()
        setupHUD()
        setupShip()
        startGameLoops()
    }

    // MARK: - Setup

    private func setupWorldBoundaries() {
        // A thin invisible body below the visible area to detect meteors that pass the player.
        let bottomBody = SKNode()
        bottomBody.position = CGPoint(x: size.width / 2, y: -40)
        bottomBody.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 2, height: 20))
        bottomBody.physicsBody?.isDynamic = false
        bottomBody.physicsBody?.categoryBitMask = PhysicsCategory.worldBottom
        bottomBody.physicsBody?.contactTestBitMask = PhysicsCategory.meteor
        bottomBody.physicsBody?.collisionBitMask = PhysicsCategory.none
        addChild(bottomBody)
    }

    private func setupHUD() {
        scoreLabel.fontSize = 32
        scoreLabel.fontColor = .white
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .top
        scoreLabel.position = CGPoint(x: 20, y: size.height - 20)
        scoreLabel.text = "Score: 0"
        scoreLabel.zPosition = 50
        addChild(scoreLabel)
    }

    private func setupShip() {
        ship.fillColor = .systemCyan
        ship.strokeColor = .white
        ship.lineWidth = 2
        ship.position = CGPoint(x: size.width / 2, y: 90)
        ship.zPosition = 10

        ship.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 44, height: 24))
        ship.physicsBody?.isDynamic = false
        ship.physicsBody?.categoryBitMask = PhysicsCategory.ship
        ship.physicsBody?.contactTestBitMask = PhysicsCategory.meteor
        ship.physicsBody?.collisionBitMask = PhysicsCategory.none

        addChild(ship)
        addShipTrail()
    }

    private func addShipTrail() {
        let emitter = SKEmitterNode()
        emitter.particleBirthRate = 60
        emitter.particleLifetime = 0.55
        emitter.particleLifetimeRange = 0.2
        emitter.particleSpeed = 30
        emitter.particleSpeedRange = 15
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi / 6
        emitter.particleAlpha = 0.65
        emitter.particleAlphaRange = 0.2
        emitter.particleAlphaSpeed = -1.2
        emitter.particleScale = 0.12
        emitter.particleScaleRange = 0.05
        emitter.particleScaleSpeed = -0.2
        emitter.particleColor = .systemTeal
        emitter.particleColorBlendFactor = 1.0
        emitter.position = CGPoint(x: 0, y: -16)
        emitter.zPosition = -1

        ship.addChild(emitter)
        shipTrailEmitter = emitter
    }

    // MARK: - Game Loops

    private func startGameLoops() {
        runSpawnLoop()
        runDifficultyLoop()
    }

    private func runSpawnLoop() {
        removeAction(forKey: spawnActionKey)

        let spawn = SKAction.run { [weak self] in
            self?.spawnMeteor()
        }
        let wait = SKAction.wait(forDuration: spawnInterval)
        let sequence = SKAction.sequence([spawn, wait])
        run(.repeatForever(sequence), withKey: spawnActionKey)
    }

    private func runDifficultyLoop() {
        removeAction(forKey: difficultyActionKey)

        let increase = SKAction.run { [weak self] in
            self?.increaseDifficulty()
        }
        let wait = SKAction.wait(forDuration: 3.0)
        run(.repeatForever(.sequence([wait, increase])), withKey: difficultyActionKey)
    }

    private func increaseDifficulty() {
        guard !gameIsOver else { return }

        let newInterval = max(minSpawnInterval, spawnInterval * 0.93)
        let changed = newInterval != spawnInterval
        spawnInterval = newInterval

        meteorFallDuration = max(minMeteorFallDuration, meteorFallDuration * 0.95)

        // If spawn interval changed, restart spawn action so wait duration is updated.
        if changed {
            runSpawnLoop()
        }
    }

    private func spawnMeteor() {
        guard !gameIsOver else { return }

        let radius = CGFloat.random(in: 12...24)
        let meteor = SKShapeNode(circleOfRadius: radius)
        meteor.name = "meteor"
        meteor.fillColor = .systemOrange
        meteor.strokeColor = .systemRed
        meteor.lineWidth = 2
        meteor.zPosition = 8

        let minX = radius + 8
        let maxX = size.width - radius - 8
        meteor.position = CGPoint(x: CGFloat.random(in: minX...maxX), y: size.height + radius + 30)

        meteor.physicsBody = SKPhysicsBody(circleOfRadius: radius)
        meteor.physicsBody?.isDynamic = true
        meteor.physicsBody?.affectedByGravity = false
        meteor.physicsBody?.allowsRotation = true
        meteor.physicsBody?.categoryBitMask = PhysicsCategory.meteor
        meteor.physicsBody?.contactTestBitMask = PhysicsCategory.ship | PhysicsCategory.worldBottom
        meteor.physicsBody?.collisionBitMask = PhysicsCategory.none

        addChild(meteor)

        let targetY = -80.0
        let moveDown = SKAction.moveTo(y: targetY, duration: meteorFallDuration)
        let spin = SKAction.rotate(byAngle: .pi * 2, duration: 0.65)
        let cleanup = SKAction.removeFromParent()

        meteor.run(.group([moveDown, .repeatForever(spin)]))
        meteor.run(.sequence([moveDown, cleanup]))
    }

    // MARK: - Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if gameIsOver {
            handleOverlayTap(at: location)
            return
        }

        let moveDistance: CGFloat = 56
        let targetX: CGFloat

        if location.x < size.width / 2 {
            targetX = max(30, ship.position.x - moveDistance)
        } else {
            targetX = min(size.width - 30, ship.position.x + moveDistance)
        }

        ship.removeAction(forKey: "shipMove")
        ship.run(.moveTo(x: targetX, duration: 0.12), withKey: "shipMove")

        AudioServicesPlaySystemSound(1104) // subtle click/tock
    }

    private func handleOverlayTap(at location: CGPoint) {
        guard let overlay = childNode(withName: overlayName),
              let restartButton = overlay.childNode(withName: restartButtonName) else {
            return
        }

        let buttonLocation = convert(location, to: overlay)
        if restartButton.contains(buttonLocation) {
            restartGame()
        }
    }

    // MARK: - Contacts

    func didBegin(_ contact: SKPhysicsContact) {
        let bodyA = contact.bodyA.categoryBitMask
        let bodyB = contact.bodyB.categoryBitMask

        let pair = bodyA | bodyB

        if pair == (PhysicsCategory.meteor | PhysicsCategory.ship) {
            if let meteorNode = (contact.bodyA.categoryBitMask == PhysicsCategory.meteor ? contact.bodyA.node : contact.bodyB.node) {
                meteorNode.removeFromParent()
            }
            handleShipHit()
            return
        }

        if pair == (PhysicsCategory.meteor | PhysicsCategory.worldBottom) {
            if let meteorNode = (contact.bodyA.categoryBitMask == PhysicsCategory.meteor ? contact.bodyA.node : contact.bodyB.node) {
                meteorNode.removeFromParent()
            }
            incrementScore()
        }
    }

    private func incrementScore() {
        guard !gameIsOver else { return }
        score += 1
        scoreLabel.text = "Score: \(score)"
    }

    private func handleShipHit() {
        guard !gameIsOver else { return }
        gameIsOver = true

        removeAction(forKey: spawnActionKey)
        removeAction(forKey: difficultyActionKey)

        shipTrailEmitter?.particleBirthRate = 0
        spawnExplosion(at: ship.position)
        ship.alpha = 0.25

        AudioServicesPlaySystemSound(1005) // failure beep

        showGameOverOverlay()
    }

    private func spawnExplosion(at point: CGPoint) {
        let emitter = SKEmitterNode()
        emitter.position = point
        emitter.zPosition = 100
        emitter.particleBirthRate = 500
        emitter.numParticlesToEmit = 45
        emitter.particleLifetime = 0.7
        emitter.particleLifetimeRange = 0.2
        emitter.particleSpeed = 190
        emitter.particleSpeedRange = 90
        emitter.emissionAngleRange = .pi * 2
        emitter.particleAlpha = 0.95
        emitter.particleAlphaSpeed = -1.2
        emitter.particleScale = 0.14
        emitter.particleScaleRange = 0.08
        emitter.particleScaleSpeed = -0.22
        emitter.particleColor = .systemOrange
        emitter.particleColorBlendFactor = 1.0

        addChild(emitter)

        let remove = SKAction.sequence([
            .wait(forDuration: 1.0),
            .removeFromParent()
        ])
        emitter.run(remove)
    }

    // MARK: - Overlay

    private func showGameOverOverlay() {
        let overlay = SKNode()
        overlay.name = overlayName
        overlay.zPosition = 500

        let backdrop = SKShapeNode(rectOf: CGSize(width: size.width * 0.8, height: 220), cornerRadius: 18)
        backdrop.fillColor = .init(white: 0.1, alpha: 0.9)
        backdrop.strokeColor = .white
        backdrop.lineWidth = 2
        backdrop.position = CGPoint(x: size.width / 2, y: size.height / 2)
        overlay.addChild(backdrop)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "Game Over"
        title.fontSize = 38
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: 65)
        backdrop.addChild(title)

        let finalScore = SKLabelNode(fontNamed: "AvenirNext-Bold")
        finalScore.text = "Final Score: \(score)"
        finalScore.fontSize = 28
        finalScore.fontColor = .systemYellow
        finalScore.position = CGPoint(x: 0, y: 16)
        backdrop.addChild(finalScore)

        let restartButton = SKShapeNode(rectOf: CGSize(width: 170, height: 54), cornerRadius: 12)
        restartButton.name = restartButtonName
        restartButton.fillColor = .systemBlue
        restartButton.strokeColor = .white
        restartButton.lineWidth = 2
        restartButton.position = CGPoint(x: 0, y: -56)
        backdrop.addChild(restartButton)

        let restartLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        restartLabel.text = "Restart"
        restartLabel.fontSize = 24
        restartLabel.verticalAlignmentMode = .center
        restartLabel.position = .zero
        restartButton.addChild(restartLabel)

        addChild(overlay)
    }

    // MARK: - Restart

    private func restartGame() {
        removeAllChildren()
        removeAllActions()

        gameIsOver = false
        score = 0
        spawnInterval = 1.1
        meteorFallDuration = 3.6
        shipTrailEmitter = nil

        setupWorldBoundaries()
        setupHUD()
        setupShip()
        startGameLoops()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        // Keep HUD pinned when screen size changes (e.g., rotation in simulator).
        scoreLabel.position = CGPoint(x: 20, y: size.height - 20)
    }
}
