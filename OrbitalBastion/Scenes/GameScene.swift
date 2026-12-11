import SpriteKit

final class GameScene: SKScene {
    private var orbitalRing: OrbitalRingNode!
    private var keeper: KeeperNode!

    // Game State
    private var coreHP: Int = 100
    private let maxCoreHP: Int = 100
    private var currentWave: Int = 1
    private let totalWaves: Int = 5
    private var playerLevel: Int = 1
    private var currentEXP: Int = 0
    private var expToNextLevel: Int = 100
    private var pulseCharge: CGFloat = 100.0 // 0..100

    // HUD Nodes
    private var hpLabel: SKLabelNode!
    private var waveLabel: SKLabelNode!
    private var levelLabel: SKLabelNode!
    private var expFillBar: SKShapeNode!
    private var pulseButton: SKShapeNode!
    private var pulseLabel: SKLabelNode!

    // One-Thumb Polar Touch Tracking
    private var arenaCenter: CGPoint = .zero
    private var isDraggingRing: Bool = false
    private var previousTouchAngle: CGFloat = 0.0
    private var lastTouchTimestamp: TimeInterval = 0.0

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian
        arenaCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.52)

        buildArenaBackdrop()
        buildCoreAndRing()
        buildHUD()
        buildBottomGestureGuide()
    }

    private func buildArenaBackdrop() {
        // Concentric Radar Rings & 8-Direction Enemy Approach Lanes
        let radii: [CGFloat] = [112, 185, 260, 340]
        for r in radii {
            let circle = SKShapeNode(circleOfRadius: r)
            circle.position = arenaCenter
            circle.strokeColor = GamePalette.radarLine
            circle.lineWidth = (r == 112) ? 1.5 : 1.0
            circle.fillColor = .clear
            addChild(circle)
        }

        for i in 0..<8 {
            let angle = CGFloat(i) * (.pi / 4.0)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: arenaCenter.x + cos(angle) * 115, y: arenaCenter.y + sin(angle) * 115))
            path.addLine(to: CGPoint(x: arenaCenter.x + cos(angle) * 380, y: arenaCenter.y + sin(angle) * 380))
            let lane = SKShapeNode(path: path)
            lane.strokeColor = GamePalette.radarLine.withAlphaComponent(0.32)
            lane.lineWidth = 1.0
            addChild(lane)
        }
    }

    private func buildCoreAndRing() {
        keeper = KeeperNode()
        keeper.position = arenaCenter
        keeper.zPosition = 10
        addChild(keeper)

        orbitalRing = OrbitalRingNode(radius: 112.0)
        orbitalRing.position = arenaCenter
        orbitalRing.zPosition = 12
        addChild(orbitalRing)
    }

    private func buildHUD() {
        let safeTop = view?.safeAreaInsets.top ?? 48.0
        let hudY = size.height - safeTop - 28.0

        let hudBg = SKShapeNode(rectOf: CGSize(width: size.width - 28, height: 48), cornerRadius: 12)
        hudBg.position = CGPoint(x: size.width * 0.5, y: hudY)
        hudBg.fillColor = SKColor.black.withAlphaComponent(0.55)
        hudBg.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.35)
        hudBg.lineWidth = 1.2
        hudBg.zPosition = 50
        addChild(hudBg)

        hpLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        hpLabel.text = "♥ 100%"
        hpLabel.fontSize = 14
        hpLabel.fontColor = GamePalette.crimsonAlert
        hpLabel.horizontalAlignmentMode = .left
        hpLabel.position = CGPoint(x: 28, y: hudY - 5)
        hpLabel.zPosition = 55
        addChild(hpLabel)

        waveLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        waveLabel.text = "WAVE 01 / 05"
        waveLabel.fontSize = 14
        waveLabel.fontColor = .white
        waveLabel.position = CGPoint(x: size.width * 0.5, y: hudY - 5)
        waveLabel.zPosition = 55
        addChild(waveLabel)

        levelLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        levelLabel.text = "LVL 1"
        levelLabel.fontSize = 13
        levelLabel.fontColor = GamePalette.cyanElectric
        levelLabel.horizontalAlignmentMode = .right
        levelLabel.position = CGPoint(x: size.width - 28, y: hudY + 4)
        levelLabel.zPosition = 55
        addChild(levelLabel)

        // EXP Progress Bar
        let barBg = SKShapeNode(rectOf: CGSize(width: 74, height: 6), cornerRadius: 3)
        barBg.position = CGPoint(x: size.width - 65, y: hudY - 8)
        barBg.fillColor = GamePalette.ringMetal
        barBg.strokeColor = .clear
        barBg.zPosition = 55
        addChild(barBg)

        expFillBar = SKShapeNode(rectOf: CGSize(width: 74, height: 6), cornerRadius: 3)
        expFillBar.position = barBg.position
        expFillBar.fillColor = GamePalette.cyanElectric
        expFillBar.strokeColor = .clear
        expFillBar.xScale = 0.15
        expFillBar.zPosition = 56
        addChild(expFillBar)
    }

    private func buildBottomGestureGuide() {
        let bottomY: CGFloat = 95.0

        let guideText = SKLabelNode(fontNamed: "AvenirNext-Medium")
        guideText.text = "◄  SWIPE ANYWHERE TO ROTATE RING  ►"
        guideText.fontSize = 12
        guideText.fontColor = SKColor.lightGray.withAlphaComponent(0.75)
        guideText.position = CGPoint(x: size.width * 0.5, y: bottomY + 46)
        guideText.zPosition = 40
        addChild(guideText)

        // Single Center Overdrive Pulse Button
        pulseButton = SKShapeNode(rectOf: CGSize(width: 210, height: 42), cornerRadius: 21)
        pulseButton.name = "pulse_button"
        pulseButton.position = CGPoint(x: size.width * 0.5, y: bottomY)
        pulseButton.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.18)
        pulseButton.strokeColor = GamePalette.cyanElectric
        pulseButton.lineWidth = 1.8
        pulseButton.zPosition = 50
        addChild(pulseButton)

        pulseLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        pulseLabel.name = "pulse_button"
        pulseLabel.text = "OVERDRIVE PULSE READY"
        pulseLabel.fontSize = 12
        pulseLabel.fontColor = GamePalette.cyanElectric
        pulseLabel.position = CGPoint(x: size.width * 0.5, y: bottomY - 5)
        pulseLabel.zPosition = 51
        addChild(pulseLabel)
    }

    // MARK: - One-Thumb Polar Touch Controls
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        // Check Overdrive Pulse Tap
        if pulseButton.contains(location) && pulseCharge >= 100.0 {
            triggerOverdrivePulse()
            return
        }

        // Start Polar Ring Rotation
        isDraggingRing = true
        orbitalRing.angularVelocity = 0.0
        previousTouchAngle = atan2(location.y - arenaCenter.y, location.x - arenaCenter.x)
        lastTouchTimestamp = touch.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isDraggingRing, let touch = touches.first else { return }
        let location = touch.location(in: self)
        let currentAngle = atan2(location.y - arenaCenter.y, location.x - arenaCenter.x)

        var delta = currentAngle - previousTouchAngle
        if delta > .pi { delta -= 2 * .pi }
        if delta < -.pi { delta += 2 * .pi }

        orbitalRing.zRotation += delta

        let dt = max(0.008, touch.timestamp - lastTouchTimestamp)
        orbitalRing.angularVelocity = delta / CGFloat(dt)

        previousTouchAngle = currentAngle
        lastTouchTimestamp = touch.timestamp
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        isDraggingRing = false
    }

    private func triggerOverdrivePulse() {
        pulseCharge = 0.0
        keeper.triggerPulseVFX()
        pulseButton.strokeColor = GamePalette.ringMetal
        pulseLabel.text = "CHARGING PULSE..."
        pulseLabel.fontColor = .gray

        // Demo preview: mount next turret type on each pulse during Sesi 1 testing
        let demoPool: [RingAttachmentType] = [.goldenLaser, .cyanFrost, .rapidGatling, .deflectorShield]
        if let pick = demoPool.randomElement() {
            orbitalRing.mountOrUpgrade(pick)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = 1.0 / 60.0
        if !isDraggingRing {
            orbitalRing.updateInertia(dt: dt)
        }

        if pulseCharge < 100.0 {
            pulseCharge = min(100.0, pulseCharge + 18.0 * CGFloat(dt))
            if pulseCharge >= 100.0 {
                pulseButton.strokeColor = GamePalette.cyanElectric
                pulseLabel.text = "OVERDRIVE PULSE READY"
                pulseLabel.fontColor = GamePalette.cyanElectric
            }
        }
    }
}
