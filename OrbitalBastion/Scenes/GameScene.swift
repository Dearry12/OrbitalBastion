import SpriteKit
import UIKit

private struct OverdriveDropOrb {
    let node: SKNode
    let chargeAmount: CGFloat
    let isMajor: Bool
    var lifeTimer: TimeInterval
}

final class GameScene: SKScene {
    var selectedStage: StageInfo = StageCatalog.stages[0]

    private let worldLayer = SKNode()
    private let worldZoomScale: CGFloat = 0.76
    private var damageVignette: SKShapeNode!

    private var orbitalRing: OrbitalRingNode!
    private var keeper: KeeperNode!

    private var enemies: [EnemyNode] = []
    private var projectiles: [ProjectileNode] = []
    private var overdriveOrbs: [OverdriveDropOrb] = []
    private var supplyDroneNode: SKNode?
    private var supplyDroneHP: CGFloat = 0
    private var supplyDroneVelocity: CGVector = .zero

    private var bossRelicChestNode: SKNode?
    private var bossRelicAutoCollectTimer: TimeInterval = 0.0

    private var coreHP: Int = 120 + SaveManager.shared.bonusCoreHP
    private let maxCoreHP: Int = 120 + SaveManager.shared.bonusCoreHP
    private var currentWave: Int = 1
    private let totalWaves: Int = 15
    private var waveTotalEnemies: Int = 8
    private var waveDefeatedEnemies: Int = 0

    private var playerLevel: Int = 1
    private var currentEXP: Int = 0
    private var expToNextLevel: Int = 50
    private var pulseCharge: CGFloat = 0.0
    private var overdriveGainMultiplier: CGFloat = 1.0
    private var score: Int = 0
    private var defeatCount: Int = 0
    private var isGameOver: Bool = false

    private var keeperShotCount: Int = 1
    private var keeperRicochetCount: Int = 0
    private var keeperPierceCount: Int = 0
    private var keeperDamage: CGFloat = 15.0 * SaveManager.shared.bonusKeeperDamageMultiplier
    private var keeperCooldownInterval: TimeInterval = 0.48
    private var vampiricHealPerLevel: Int = 0
    private var acquiredUpgrades: [AcquiredUpgradeEntry] = []

    private var levelUpOverlay: LevelUpOverlayNode?
    private var pauseOverlay: PauseOverlayNode?
    private var endSummaryOverlay: SKNode?
    private var pendingLevelUps: Int = 0
    private var pendingBossRelicDrafts: Int = 0
    private var rerollsRemaining: Int = 2 + SaveManager.shared.bonusRerolls
    private var isPausedByModal: Bool {
        levelUpOverlay != nil || pauseOverlay != nil || endSummaryOverlay != nil
    }

    private var keeperFireTimer: TimeInterval = 0.0
    private var waveSpawnTimer: TimeInterval = 0.0
    private var enemiesRemainingToSpawn: Int = 8
    private var waveClearDelayTimer: TimeInterval = 0.0
    private var bossVolleyTimer: TimeInterval = 4.0
    private var globalEnemyShotLockout: TimeInterval = 0.0
    private var supplyDroneSpawnTimer: TimeInterval = 16.0
    private var radarPulseTimer: TimeInterval = 0.0
    private var bladeTrailTimer: TimeInterval = 0.0

    // HUD Nodes
    private var hpLabel: SKLabelNode!
    private var starMissionHUDLabel: SKLabelNode!
    private var waveLabel: SKLabelNode!
    private var waveProgressFill: SKShapeNode!
    private var levelLabel: SKLabelNode!
    private var expFillBar: SKShapeNode!
    private var synergyStatusLabel: SKLabelNode!
    private var pauseButton: SKShapeNode!
    private var pulseButton: SKShapeNode!
    private var pulseFillBar: SKShapeNode!
    private var pulseLabel: SKLabelNode!

    private var arenaCenter: CGPoint = .zero
    private var isDraggingRing: Bool = false
    private var previousTouchAngle: CGFloat = 0.0
    private var lastTouchTimestamp: TimeInterval = 0.0
    private var lastFrameTime: TimeInterval = 0.0

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian
        arenaCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.50)

        worldLayer.setScale(worldZoomScale)
        worldLayer.position = CGPoint(
            x: arenaCenter.x * (1.0 - worldZoomScale),
            y: arenaCenter.y * (1.0 - worldZoomScale)
        )
        addChild(worldLayer)

        buildArenaBackdrop()
        buildCoreAndRing()
        buildHUD()
        buildBottomGestureGuide()
        buildDamageVignette()
        setupWave(1)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleAppWillResignActive() {
        presentPauseMenu()
    }

    private func buildArenaBackdrop() {
        let gridStep: CGFloat = 64.0
        let gridPath = CGMutablePath()
        for idx in -6...6 {
            let offset = CGFloat(idx) * gridStep
            gridPath.move(to: CGPoint(x: arenaCenter.x + offset, y: arenaCenter.y - 520))
            gridPath.addLine(to: CGPoint(x: arenaCenter.x + offset, y: arenaCenter.y + 520))
            gridPath.move(to: CGPoint(x: arenaCenter.x - 420, y: arenaCenter.y + offset))
            gridPath.addLine(to: CGPoint(x: arenaCenter.x + 420, y: arenaCenter.y + offset))
        }
        let gridNode = SKShapeNode(path: gridPath)
        gridNode.strokeColor = GamePalette.radarLine.withAlphaComponent(0.18)
        gridNode.lineWidth = 0.9
        worldLayer.addChild(gridNode)

        let radii: [CGFloat] = [112, 200, 290, 385, 480]
        for r in radii {
            let circle = SKShapeNode(circleOfRadius: r)
            circle.position = arenaCenter
            circle.strokeColor = (r == 290) ? selectedStage.accentColor.withAlphaComponent(0.32) : GamePalette.radarLine
            circle.lineWidth = (r == 112 || r == 290) ? 1.6 : 1.0
            circle.fillColor = .clear
            worldLayer.addChild(circle)
        }

        let perimTicks = CGMutablePath()
        for t in 0..<36 {
            let a = CGFloat(t) * (.pi / 18.0)
            let innerR: CGFloat = (t % 3 == 0) ? 282.0 : 286.0
            let outerR: CGFloat = 294.0
            perimTicks.move(to: CGPoint(x: arenaCenter.x + cos(a) * innerR, y: arenaCenter.y + sin(a) * innerR))
            perimTicks.addLine(to: CGPoint(x: arenaCenter.x + cos(a) * outerR, y: arenaCenter.y + sin(a) * outerR))
        }
        let tickNode = SKShapeNode(path: perimTicks)
        tickNode.strokeColor = selectedStage.accentColor.withAlphaComponent(0.36)
        tickNode.lineWidth = 1.1
        worldLayer.addChild(tickNode)

        let cardinals = ["E // 090°", "NE", "N // 000°", "NW", "W // 270°", "SW", "S // 180°", "SE"]
        for i in 0..<8 {
            let angle = CGFloat(i) * (.pi / 4.0)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: arenaCenter.x + cos(angle) * 118, y: arenaCenter.y + sin(angle) * 118))
            path.addLine(to: CGPoint(x: arenaCenter.x + cos(angle) * 520, y: arenaCenter.y + sin(angle) * 520))
            let lane = SKShapeNode(path: path)
            lane.strokeColor = GamePalette.radarLine.withAlphaComponent(0.28)
            lane.lineWidth = 1.0
            worldLayer.addChild(lane)

            if i % 2 == 0 {
                let bearing = SKLabelNode(fontNamed: "Menlo-Bold")
                bearing.text = cardinals[i]
                bearing.fontSize = 9.0
                bearing.fontColor = GamePalette.cyanElectric.withAlphaComponent(0.38)
                bearing.position = CGPoint(
                    x: arenaCenter.x + cos(angle) * 265.0,
                    y: arenaCenter.y + sin(angle) * 265.0
                )
                worldLayer.addChild(bearing)
            }
        }
    }

    private func buildCoreAndRing() {
        keeper = KeeperNode()
        keeper.position = arenaCenter
        keeper.zPosition = 10
        worldLayer.addChild(keeper)

        orbitalRing = OrbitalRingNode(radius: 112.0)
        orbitalRing.position = arenaCenter
        orbitalRing.zPosition = 12
        worldLayer.addChild(orbitalRing)
    }

    private func buildDamageVignette() {
        damageVignette = SKShapeNode(rectOf: size)
        damageVignette.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        damageVignette.fillColor = .clear
        damageVignette.strokeColor = GamePalette.crimsonAlert
        damageVignette.lineWidth = 18.0
        damageVignette.alpha = 0.0
        damageVignette.zPosition = 90
        addChild(damageVignette)
    }

    private func buildHUD() {
        let safeTop = max(view?.safeAreaInsets.top ?? 58.0, 58.0)
        let hudY = size.height - safeTop - 26.0

        let pauseBtnSize: CGFloat = 46.0
        let capsuleWidth = size.width - 36.0 - pauseBtnSize
        let capsuleCenterX = 14.0 + capsuleWidth * 0.5

        let hudBg = SKShapeNode(rectOf: CGSize(width: capsuleWidth, height: 52), cornerRadius: 10)
        hudBg.position = CGPoint(x: capsuleCenterX, y: hudY)
        hudBg.fillColor = GamePalette.panelElevated
        hudBg.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.50)
        hudBg.lineWidth = 1.4
        hudBg.zPosition = 50
        addChild(hudBg)

        // Vector Core Crystal Icon instead of Heart Emoji
        let coreIcon = TacticalIconFactory.make(.coreCrystal, size: 12, color: GamePalette.crimsonAlert)
        coreIcon.position = CGPoint(x: 28, y: hudY + 9)
        coreIcon.zPosition = 55
        addChild(coreIcon)

        hpLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        hpLabel.text = "\(coreHP)/\(maxCoreHP)"
        hpLabel.fontSize = 12.0
        hpLabel.fontColor = GamePalette.crimsonAlert
        hpLabel.horizontalAlignmentMode = .left
        hpLabel.position = CGPoint(x: 38, y: hudY + 4)
        hpLabel.zPosition = 55
        addChild(hpLabel)

        starMissionHUDLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        starMissionHUDLabel.text = "3-STAR: 100% HP"
        starMissionHUDLabel.fontSize = 8.4
        starMissionHUDLabel.fontColor = GamePalette.solarGold
        starMissionHUDLabel.horizontalAlignmentMode = .left
        starMissionHUDLabel.position = CGPoint(x: 22, y: hudY - 11)
        starMissionHUDLabel.zPosition = 55
        addChild(starMissionHUDLabel)

        waveLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        waveLabel.text = "WAVE 01 / 15"
        waveLabel.fontSize = 12.5
        waveLabel.fontColor = .white
        waveLabel.position = CGPoint(x: capsuleCenterX + 12, y: hudY + 4)
        waveLabel.zPosition = 55
        addChild(waveLabel)

        let waveBarWidth: CGFloat = 82.0
        let waveBarBg = SKShapeNode(rectOf: CGSize(width: waveBarWidth, height: 5.5), cornerRadius: 2.0)
        waveBarBg.position = CGPoint(x: capsuleCenterX + 12, y: hudY - 9)
        waveBarBg.fillColor = GamePalette.ringMetal
        waveBarBg.strokeColor = .clear
        waveBarBg.zPosition = 55
        addChild(waveBarBg)

        waveProgressFill = SKShapeNode(rectOf: CGSize(width: waveBarWidth, height: 5.5), cornerRadius: 2.0)
        waveProgressFill.position = waveBarBg.position
        waveProgressFill.fillColor = GamePalette.solarGold
        waveProgressFill.strokeColor = .clear
        waveProgressFill.xScale = 0.04
        waveProgressFill.zPosition = 56
        addChild(waveProgressFill)

        let rightEdge = 14.0 + capsuleWidth - 12.0
        levelLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        levelLabel.text = "LVL 1"
        levelLabel.fontSize = 12
        levelLabel.fontColor = GamePalette.cyanElectric
        levelLabel.horizontalAlignmentMode = .right
        levelLabel.position = CGPoint(x: rightEdge, y: hudY + 4)
        levelLabel.zPosition = 55
        addChild(levelLabel)

        let barBg = SKShapeNode(rectOf: CGSize(width: 54, height: 5.5), cornerRadius: 2.0)
        barBg.position = CGPoint(x: rightEdge - 27, y: hudY - 9)
        barBg.fillColor = GamePalette.ringMetal
        barBg.strokeColor = .clear
        barBg.zPosition = 55
        addChild(barBg)

        expFillBar = SKShapeNode(rectOf: CGSize(width: 54, height: 5.5), cornerRadius: 2.0)
        expFillBar.position = barBg.position
        expFillBar.fillColor = GamePalette.cyanElectric
        expFillBar.strokeColor = .clear
        expFillBar.xScale = 0.05
        expFillBar.zPosition = 56
        addChild(expFillBar)

        synergyStatusLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        synergyStatusLabel.text = ""
        synergyStatusLabel.fontSize = 9.8
        synergyStatusLabel.fontColor = GamePalette.solarGold
        synergyStatusLabel.position = CGPoint(x: size.width * 0.5, y: hudY - 40)
        synergyStatusLabel.zPosition = 55
        addChild(synergyStatusLabel)

        pauseButton = SKShapeNode(rectOf: CGSize(width: pauseBtnSize, height: 52), cornerRadius: 10)
        pauseButton.position = CGPoint(x: size.width - 14.0 - pauseBtnSize * 0.5, y: hudY)
        pauseButton.fillColor = GamePalette.panelElevated
        pauseButton.strokeColor = GamePalette.solarGold.withAlphaComponent(0.75)
        pauseButton.lineWidth = 1.4
        pauseButton.zPosition = 50
        addChild(pauseButton)

        for offset in [-4.5, 4.5] {
            let bar = SKShapeNode(rectOf: CGSize(width: 3.5, height: 15), cornerRadius: 1.0)
            bar.position = CGPoint(x: offset, y: 0)
            bar.fillColor = GamePalette.solarGold
            bar.strokeColor = .clear
            pauseButton.addChild(bar)
        }
    }

    private func updateStarMissionHUD() {
        let hpPct = Int((Double(coreHP) / Double(maxCoreHP)) * 100.0)
        if hpPct >= 80 {
            starMissionHUDLabel.text = "3-STAR PACE: \(hpPct)%"
            starMissionHUDLabel.fontColor = GamePalette.solarGold
        } else if hpPct >= 45 {
            starMissionHUDLabel.text = "2-STAR PACE: \(hpPct)%"
            starMissionHUDLabel.fontColor = GamePalette.cyanElectric
        } else {
            starMissionHUDLabel.text = "1-STAR PACE: \(hpPct)%"
            starMissionHUDLabel.fontColor = GamePalette.crimsonAlert
        }
    }

    private func updateSynergyStatusBanner() {
        var activeFusions: [String] = []
        if orbitalRing.hasPrismaticAnnihilator {
            activeFusions.append("[FUSED] PRISMATIC ANNIHILATOR")
        }
        if orbitalRing.hasBastionAegisCannon {
            activeFusions.append("[FUSED] BASTION AEGIS CANNON")
        }
        synergyStatusLabel.text = activeFusions.joined(separator: "  |  ")
    }

    private func buildBottomGestureGuide() {
        let bottomY: CGFloat = 92.0
        let btnWidth: CGFloat = 252.0
        let btnHeight: CGFloat = 46.0

        let guideText = SKLabelNode(fontNamed: "Menlo-Bold")
        guideText.text = "SWIPE RING TO ROTATE  |  TAP ORBS TO INTERCEPT"
        guideText.fontSize = 9.2
        guideText.fontColor = SKColor.lightGray.withAlphaComponent(0.80)
        guideText.position = CGPoint(x: size.width * 0.5, y: bottomY + 42)
        guideText.zPosition = 40
        addChild(guideText)

        pulseButton = SKShapeNode(rectOf: CGSize(width: btnWidth, height: btnHeight), cornerRadius: 10)
        pulseButton.name = "pulse_button"
        pulseButton.position = CGPoint(x: size.width * 0.5, y: bottomY)
        pulseButton.fillColor = GamePalette.panelElevated
        pulseButton.strokeColor = GamePalette.ringMetal
        pulseButton.lineWidth = 1.6
        pulseButton.zPosition = 50
        addChild(pulseButton)

        let innerWidth = btnWidth - 8.0
        let innerHeight = btnHeight - 8.0
        let fillRect = CGRect(x: 0, y: -innerHeight * 0.5, width: innerWidth, height: innerHeight)
        pulseFillBar = SKShapeNode(rect: fillRect, cornerRadius: 6)
        pulseFillBar.name = "pulse_button"
        pulseFillBar.position = CGPoint(x: (size.width * 0.5) - innerWidth * 0.5, y: bottomY)
        pulseFillBar.fillColor = GamePalette.solarGold.withAlphaComponent(0.28)
        pulseFillBar.strokeColor = .clear
        pulseFillBar.xScale = 0.02
        pulseFillBar.zPosition = 51
        addChild(pulseFillBar)

        pulseLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        pulseLabel.name = "pulse_button"
        pulseLabel.text = "OVERDRIVE CHARGE • 0%"
        pulseLabel.fontSize = 11.0
        pulseLabel.fontColor = SKColor(white: 0.85, alpha: 1.0)
        pulseLabel.verticalAlignmentMode = .center
        pulseLabel.position = pulseButton.position
        pulseLabel.zPosition = 52
        addChild(pulseLabel)
    }

    private func addOverdriveCharge(_ rawAmount: CGFloat) {
        guard rawAmount > 0 else { return }
        let boosted = rawAmount * overdriveGainMultiplier
        let wasFull = pulseCharge >= 100.0
        pulseCharge = min(100.0, pulseCharge + boosted)
        updateOverdriveBarUI()

        if !wasFull && pulseCharge >= 100.0 {
            SoundEngine.shared.play(.levelUp)
            lightHaptic.impactOccurred()
            spawnFloatingTag("OVERDRIVE READY!", at: CGPoint(x: size.width * 0.5, y: 132.0), color: GamePalette.cyanElectric)
        }
    }

    private func updateOverdriveBarUI() {
        let ratio = min(1.0, max(0.02, pulseCharge / 100.0))
        pulseFillBar.xScale = ratio

        let pct = Int(pulseCharge)
        if pulseCharge >= 100.0 {
            pulseButton.strokeColor = GamePalette.cyanElectric
            pulseButton.glowWidth = 2.0
            pulseFillBar.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.36)
            pulseLabel.text = "OVERDRIVE PULSE [100%]"
            pulseLabel.fontColor = .white
        } else {
            pulseButton.strokeColor = GamePalette.ringMetal
            pulseButton.glowWidth = 0.0
            pulseFillBar.fillColor = GamePalette.solarGold.withAlphaComponent(0.30)
            pulseLabel.text = "OVERDRIVE CHARGE • \(pct)%"
            pulseLabel.fontColor = SKColor(white: 0.85, alpha: 1.0)
        }
    }

    private func trySpawnOverdriveEnergyOrb(at pos: CGPoint, enemyType: EnemyType) {
        let roll = Int.random(in: 1...100)
        let isMajor: Bool
        if enemyType == .boss {
            isMajor = true
        } else if roll <= 4 {
            isMajor = true
        } else if roll <= 18 {
            isMajor = false
        } else {
            return
        }

        let chargeAmount: CGFloat = isMajor ? CGFloat.random(in: 18.0...25.0) : CGFloat.random(in: 5.0...8.0)
        let orbColor: SKColor = isMajor ? GamePalette.solarGold : GamePalette.cyanElectric
        let radius: CGFloat = isMajor ? 11.0 : 7.5

        let orbContainer = SKNode()
        orbContainer.position = pos
        orbContainer.zPosition = 24

        let halo = SKShapeNode(circleOfRadius: radius + 4.5)
        halo.fillColor = orbColor.withAlphaComponent(0.24)
        halo.strokeColor = orbColor
        halo.lineWidth = isMajor ? 1.8 : 1.2
        halo.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.25, duration: 0.35),
            SKAction.scale(to: 0.88, duration: 0.35)
        ])))
        orbContainer.addChild(halo)

        let coreDot = SKShapeNode(circleOfRadius: radius * 0.55)
        coreDot.fillColor = .white
        coreDot.strokeColor = .clear
        orbContainer.addChild(coreDot)

        worldLayer.addChild(orbContainer)
        overdriveOrbs.append(OverdriveDropOrb(
            node: orbContainer,
            chargeAmount: chargeAmount,
            isMajor: isMajor,
            lifeTimer: 9.0
        ))
    }

    private func updateOverdriveOrbs(dt: TimeInterval) {
        guard !overdriveOrbs.isEmpty else { return }

        for i in stride(from: overdriveOrbs.count - 1, through: 0, by: -1) {
            overdriveOrbs[i].lifeTimer -= dt
            let orbNode = overdriveOrbs[i].node
            let dx = arenaCenter.x - orbNode.position.x
            let dy = arenaCenter.y - orbNode.position.y
            let dist = hypot(dx, dy)

            let pullSpeed: CGFloat = dist < 210.0 ? 155.0 : 62.0
            if dist > 1.0 {
                orbNode.position.x += (dx / dist) * pullSpeed * CGFloat(dt)
                orbNode.position.y += (dy / dist) * pullSpeed * CGFloat(dt)
            }

            if dist <= orbitalRing.ringRadius + 14.0 {
                collectOverdriveOrb(atIndex: i)
            } else if overdriveOrbs[i].lifeTimer <= 0 {
                orbNode.removeFromParent()
                overdriveOrbs.remove(at: i)
            }
        }
    }

    private func collectOverdriveOrb(atIndex idx: Int) {
        let orb = overdriveOrbs[idx]
        let worldPos = orb.node.position
        orb.node.removeFromParent()
        overdriveOrbs.remove(at: idx)

        let gainedPct = Int(orb.chargeAmount * overdriveGainMultiplier)
        addOverdriveCharge(orb.chargeAmount)
        lightHaptic.impactOccurred()

        let tagColor = orb.isMajor ? GamePalette.solarGold : GamePalette.cyanElectric
        let label = orb.isMajor ? "SURGE CORE +\(gainedPct)%!" : "+\(gainedPct)% OVERDRIVE"
        spawnImpactSparks(at: worldPos, color: tagColor, count: orb.isMajor ? 10 : 5)
        spawnFloatingTag(label, at: convert(worldPos, from: worldLayer), color: tagColor)
    }

    private func setupWave(_ wave: Int) {
        currentWave = wave
        waveLabel.text = String(format: "WAVE %02d / %02d", currentWave, totalWaves)

        let isBossWave = (wave % 5 == 0)
        let regularCount = isBossWave ? (5 + wave / 2) : (6 + wave * 2)
        enemiesRemainingToSpawn = regularCount
        waveTotalEnemies = regularCount + (isBossWave ? 1 : 0)
        waveDefeatedEnemies = 0
        updateWaveProgressBar()

        waveSpawnTimer = 0.75

        if isBossWave {
            let bossTier = wave / 5
            let bossTitle: String
            switch bossTier {
            case 1:  bossTitle = "WAVE 5 BOSS: VANGUARD WARDEN"
            case 2:  bossTitle = "WAVE 10 ELITE: ASTRAL DREADNOUGHT"
            default: bossTitle = "FINAL APEX: ECLIPSE HARBINGER"
            }

            triggerScreenShake(intensity: 6.5, duration: 0.35)
            spawnFloatingTag(bossTitle, at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 155), color: GamePalette.crimsonAlert)
            spawnEnemy(type: .boss, bossTier: bossTier)
        }
    }

    private func updateWaveProgressBar() {
        let ratio = min(1.0, max(0.04, CGFloat(waveDefeatedEnemies) / CGFloat(max(1, waveTotalEnemies))))
        waveProgressFill.run(SKAction.scaleX(to: ratio, duration: 0.14))
    }

    private func spawnEnemy(type: EnemyType, bossTier: Int = 1) {
        let angle = CGFloat.random(in: 0..<(2 * .pi))
        let spawnRadius = (max(size.width, size.height) * 0.58) / worldZoomScale
        let progressionScale = 1.0 + CGFloat(currentWave - 1) * 0.16 + CGFloat(max(0, currentWave - 8)) * 0.08
        let waveScale = selectedStage.enemyScale * progressionScale

        let enemy = EnemyNode(type: type, waveScale: waveScale, bossTier: bossTier)
        enemy.position = CGPoint(
            x: arenaCenter.x + cos(angle) * spawnRadius,
            y: arenaCenter.y + sin(angle) * spawnRadius
        )
        enemy.zPosition = 15
        enemies.append(enemy)
        worldLayer.addChild(enemy)
    }

    private func spawnBossRelicChest(at pos: CGPoint) {
        bossRelicChestNode?.removeFromParent()

        let chest = SKNode()
        chest.position = pos
        chest.zPosition = 30

        let aura = SKShapeNode(circleOfRadius: 28)
        aura.fillColor = GamePalette.epicAmethyst.withAlphaComponent(0.28)
        aura.strokeColor = GamePalette.solarGold
        aura.lineWidth = 2.0
        aura.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.25, duration: 0.4),
            SKAction.scale(to: 0.92, duration: 0.4)
        ])))
        chest.addChild(aura)

        let box = SKShapeNode(rectOf: CGSize(width: 26, height: 22), cornerRadius: 5)
        box.fillColor = GamePalette.solarGold
        box.strokeColor = .white
        box.lineWidth = 2.0
        chest.addChild(box)

        let tag = SKLabelNode(fontNamed: "Menlo-Bold")
        tag.text = "BOSS RELIC!"
        tag.fontSize = 9.5
        tag.fontColor = GamePalette.solarGold
        tag.position = CGPoint(x: 0, y: 24)
        chest.addChild(tag)

        worldLayer.addChild(chest)
        bossRelicChestNode = chest
        bossRelicAutoCollectTimer = 2.4

        spawnFloatingTag("BOSS RELIC DROPPED! (TAP OR WAIT)", at: convert(pos, from: worldLayer), color: GamePalette.solarGold)
    }

    private func collectBossRelicChest() {
        guard let chest = bossRelicChestNode else { return }
        let pos = chest.position
        chest.removeFromParent()
        bossRelicChestNode = nil

        coreHP = min(maxCoreHP, coreHP + 30)
        hpLabel.text = "\(coreHP)/\(maxCoreHP)"
        updateStarMissionHUD()
        rerollsRemaining += 1
        score += 500

        SoundEngine.shared.play(.levelUp)
        heavyHaptic.impactOccurred()
        spawnImpactSparks(at: pos, color: GamePalette.epicAmethyst, count: 22)
        spawnFloatingTag("RELIC OPENED! +30 HP & +1 REROLL", at: convert(pos, from: worldLayer), color: GamePalette.epicAmethyst)

        pendingBossRelicDrafts += 1
        presentNextAvailableDraft()
    }

    private func spawnSupplyDrone() {
        guard supplyDroneNode == nil else { return }
        let side: CGFloat = Bool.random() ? -1.0 : 1.0
        let yOffset = CGFloat.random(in: -170...170)
        let startX = arenaCenter.x + side * (290.0 / worldZoomScale)
        let startPos = CGPoint(x: startX, y: arenaCenter.y + yOffset)

        let drone = SKNode()
        drone.position = startPos
        drone.zPosition = 19

        let hull = SKShapeNode(rectOf: CGSize(width: 28, height: 18), cornerRadius: 5)
        hull.fillColor = GamePalette.solarGold
        hull.strokeColor = .white
        hull.lineWidth = 1.6
        drone.addChild(hull)

        let beacon = SKShapeNode(circleOfRadius: 5)
        beacon.fillColor = GamePalette.emeraldPassive
        beacon.strokeColor = .clear
        beacon.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.25, duration: 0.25),
            SKAction.fadeAlpha(to: 1.0, duration: 0.25)
        ])))
        drone.addChild(beacon)

        worldLayer.addChild(drone)
        supplyDroneNode = drone
        supplyDroneHP = 45.0 * selectedStage.enemyScale
        supplyDroneVelocity = CGVector(dx: -side * 78.0, dy: CGFloat.random(in: -16...16))
        spawnFloatingTag("SUPPLY DRONE DETECTED!", at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 145), color: GamePalette.solarGold)
    }

    private func updateSupplyDrone(dt: TimeInterval) {
        if supplyDroneNode == nil && currentWave >= 2 {
            supplyDroneSpawnTimer -= dt
            if supplyDroneSpawnTimer <= 0 {
                supplyDroneSpawnTimer = 24.0
                spawnSupplyDrone()
            }
        }

        guard let drone = supplyDroneNode else { return }
        drone.position.x += supplyDroneVelocity.dx * CGFloat(dt)
        drone.position.y += supplyDroneVelocity.dy * CGFloat(dt)

        if abs(drone.position.x - arenaCenter.x) > (330.0 / worldZoomScale) {
            drone.removeFromParent()
            supplyDroneNode = nil
        }
    }

    private func destroySupplyDrone(at pos: CGPoint) {
        supplyDroneNode?.removeFromParent()
        supplyDroneNode = nil

        coreHP = min(maxCoreHP, coreHP + 25)
        hpLabel.text = "\(coreHP)/\(maxCoreHP)"
        updateStarMissionHUD()
        addOverdriveCharge(15.0)
        score += 120

        SoundEngine.shared.play(.levelUp)
        spawnImpactSparks(at: pos, color: GamePalette.solarGold, count: 16)
        spawnFloatingTag("+25 HP  •  +55 EXP  •  +15% OVERDRIVE!", at: convert(pos, from: worldLayer), color: GamePalette.emeraldPassive)
        gainEXP(55)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let sceneLocation = touch.location(in: self)

        if endSummaryOverlay != nil {
            let menu = MainMenuScene(size: size)
            menu.scaleMode = .aspectFill
            view?.presentScene(menu, transition: SKTransition.fade(withDuration: 0.35))
            return
        }

        if let pause = pauseOverlay {
            if pause.handleTap(at: sceneLocation) {
                lightHaptic.impactOccurred()
            }
            return
        }

        if let overlay = levelUpOverlay {
            if overlay.handleTap(at: sceneLocation) {
                lightHaptic.impactOccurred()
            }
            return
        }

        if pauseButton.contains(sceneLocation) {
            presentPauseMenu()
            return
        }

        if pulseButton.contains(sceneLocation) && pulseCharge >= 100.0 {
            triggerOverdrivePulse()
            return
        }

        let worldLocation = convert(sceneLocation, to: worldLayer)

        if let chest = bossRelicChestNode,
           hypot(chest.position.x - worldLocation.x, chest.position.y - worldLocation.y) <= 48.0 {
            collectBossRelicChest()
            return
        }

        if let orbIndex = overdriveOrbs.firstIndex(where: {
            hypot($0.node.position.x - worldLocation.x, $0.node.position.y - worldLocation.y) <= 38.0
        }) {
            collectOverdriveOrb(atIndex: orbIndex)
            return
        }

        if let tappedEnemyProj = projectiles.first(where: {
            !$0.fromPlayer && $0.lifeTimer > 0 && hypot($0.position.x - worldLocation.x, $0.position.y - worldLocation.y) <= 42.0
        }) {
            firePointDefenseIntercept(at: tappedEnemyProj)
            return
        }

        isDraggingRing = true
        orbitalRing.angularVelocity = 0.0
        previousTouchAngle = atan2(worldLocation.y - arenaCenter.y, worldLocation.x - arenaCenter.x)
        lastTouchTimestamp = touch.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isPausedByModal, isDraggingRing, let touch = touches.first else { return }
        let worldLocation = touch.location(in: worldLayer)
        let currentAngle = atan2(worldLocation.y - arenaCenter.y, worldLocation.x - arenaCenter.x)

        var delta = currentAngle - previousTouchAngle
        if delta > .pi { delta -= 2 * .pi }
        if delta < -.pi { delta += 2 * .pi }

        if orbitalRing.applyRotationDelta(delta) {
            triggerFrostNovaRing()
        }

        let dt = max(0.008, touch.timestamp - lastTouchTimestamp)
        orbitalRing.angularVelocity = delta / CGFloat(dt)

        previousTouchAngle = currentAngle
        lastTouchTimestamp = touch.timestamp
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        isDraggingRing = false
    }

    private func firePointDefenseIntercept(at targetProj: ProjectileNode) {
        let origin = keeper.keeperWorldPosition()
        keeper.aimToward(targetProj.position)
        SoundEngine.shared.play(.keeperShot)
        lightHaptic.impactOccurred()

        let path = CGMutablePath()
        path.move(to: origin)
        path.addLine(to: targetProj.position)
        let ray = SKShapeNode(path: path)
        ray.strokeColor = GamePalette.cyanElectric
        ray.lineWidth = 3.2
        ray.zPosition = 26
        worldLayer.addChild(ray)
        ray.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.12), SKAction.removeFromParent()]))

        spawnImpactSparks(at: targetProj.position, color: GamePalette.cyanElectric, count: 6)
        spawnFloatingTag("INTERCEPT!", at: convert(targetProj.position, from: worldLayer), color: GamePalette.cyanElectric)
        targetProj.lifeTimer = 0
        score += 15
    }

    private func presentPauseMenu() {
        guard pauseOverlay == nil, levelUpOverlay == nil, !isGameOver else { return }
        isDraggingRing = false
        lightHaptic.impactOccurred()

        let statsText = String(
            format: "KEEPER DMG: %.0f  •  TURRET SPD: %.0f%%  •  MULTI-SHOT: %d",
            keeperDamage,
            orbitalRing.fireRateMultiplier * 100,
            keeperShotCount
        )

        let pause = PauseOverlayNode(
            sceneSize: size,
            stageTitle: selectedStage.title,
            waveText: waveLabel.text ?? "WAVE 01 / 15",
            statsSummary: statsText,
            acquiredUpgrades: acquiredUpgrades
        )

        pause.onResume = { [weak self] in
            self?.pauseOverlay?.removeFromParent()
            self?.pauseOverlay = nil
            self?.lastFrameTime = 0
        }

        pause.onRestart = { [weak self] in
            guard let self = self else { return }
            let freshGame = GameScene(size: self.size)
            freshGame.scaleMode = .aspectFill
            freshGame.selectedStage = self.selectedStage
            self.view?.presentScene(freshGame, transition: SKTransition.fade(withDuration: 0.3))
        }

        pause.onMainMenu = { [weak self] in
            guard let self = self else { return }
            let menu = MainMenuScene(size: self.size)
            menu.scaleMode = .aspectFill
            self.view?.presentScene(menu, transition: SKTransition.fade(withDuration: 0.3))
        }

        pauseOverlay = pause
        addChild(pause)
    }

    private func triggerOverdrivePulse() {
        pulseCharge = 0.0
        updateOverdriveBarUI()
        keeper.triggerPulseVFX()
        SoundEngine.shared.play(.overdrivePulse)
        triggerScreenShake(intensity: 7.5, duration: 0.30)
        heavyHaptic.impactOccurred()

        for proj in projectiles where !proj.fromPlayer && proj.lifeTimer > 0 {
            if hypot(proj.position.x - arenaCenter.x, proj.position.y - arenaCenter.y) < 320.0 {
                spawnImpactSparks(at: proj.position, color: GamePalette.cyanElectric, count: 4)
                proj.lifeTimer = 0
            }
        }

        for enemy in enemies where !enemy.isDead {
            let dx = enemy.position.x - arenaCenter.x
            let dy = enemy.position.y - arenaCenter.y
            let dist = hypot(dx, dy)
            if dist < 290.0 && dist > 1.0 {
                let pushDist: CGFloat = (enemy.type == .boss) ? 24.0 : 88.0
                enemy.position.x += (dx / dist) * pushDist
                enemy.position.y += (dy / dist) * pushDist
                enemy.applyChill(duration: 2.2)
                _ = enemy.takeDamage(38, allowShatter: true)
            }
        }
    }

    private func triggerBastionCounterVolley(fromWorldAngle angle: CGFloat) {
        let origin = CGPoint(
            x: arenaCenter.x + cos(angle) * (orbitalRing.ringRadius + 14.0),
            y: arenaCenter.y + sin(angle) * (orbitalRing.ringRadius + 14.0)
        )
        let speed: CGFloat = 660.0
        for s in 0..<5 {
            let offset = (CGFloat(s) - 2.0) * 0.11
            let shotAngle = angle + offset
            let proj = ProjectileNode(
                position: origin,
                velocity: CGVector(dx: cos(shotAngle) * speed, dy: sin(shotAngle) * speed),
                damage: 28.0 * orbitalRing.turretDamageMultiplier,
                fromPlayer: true,
                color: GamePalette.solarGold,
                radius: 4.8,
                pierceCount: 1,
                ricochetCount: 1
            )
            proj.zPosition = 20
            projectiles.append(proj)
            worldLayer.addChild(proj)
        }
        spawnFloatingTag("BASTION COUNTER-VOLLEY!", at: convert(origin, from: worldLayer), color: GamePalette.solarGold)
    }

    private func triggerFrostNovaRing() {
        SoundEngine.shared.play(.shatterCrit)
        let nova = SKShapeNode(circleOfRadius: orbitalRing.ringRadius)
        nova.position = arenaCenter
        nova.strokeColor = GamePalette.frostIce
        nova.lineWidth = 4.0
        nova.fillColor = GamePalette.frostIce.withAlphaComponent(0.12)
        nova.zPosition = 18
        worldLayer.addChild(nova)

        nova.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 2.4, duration: 0.30), SKAction.fadeOut(withDuration: 0.30)]),
            SKAction.removeFromParent()
        ]))

        for proj in projectiles where !proj.fromPlayer && proj.lifeTimer > 0 {
            if hypot(proj.position.x - arenaCenter.x, proj.position.y - arenaCenter.y) <= 270.0 {
                proj.lifeTimer = 0
            }
        }

        for enemy in enemies where !enemy.isDead {
            let dist = hypot(enemy.position.x - arenaCenter.x, enemy.position.y - arenaCenter.y)
            if dist <= 275.0 {
                enemy.applyChill(duration: 2.6)
                _ = enemy.takeDamage(18, allowShatter: false)
            }
        }
        spawnFloatingTag("FROST NOVA!", at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 135), color: GamePalette.frostIce)
    }

    // MARK: - Roguelike Draft Presentation (Zero Emoji)
    private func buildEligibleCardPool() -> [UpgradeCard] {
        return UpgradeCatalog.allCards.filter { card in
            if (card.id == "turret_overclock" || card.id == "turret_caliber" || card.id == "turret_multishot") && !orbitalRing.hasAnyTurret {
                return false
            }
            if card.id == "wide_shield" && !orbitalRing.hasAnyShield {
                return false
            }
            if card.id == "orbit_blades" && orbitalRing.hasOrbitBlades { return false }
            if card.id == "frost_nova_spin" && orbitalRing.hasFrostNovaSpin { return false }
            return true
        }
    }

    private func makeDraftPresentations(from cards: [UpgradeCard]) -> [DraftCardPresentation] {
        return cards.map { card in
            let ownedStacks = acquiredUpgrades.first(where: { $0.card.id == card.id })?.count ?? 0

            switch card.id {
            case "mount_gatling":
                let t = orbitalRing.currentTier(for: .rapidGatling)
                let partnerMax = orbitalRing.maxTier(for: .deflectorShield)
                let willFuseNow = (t == 2 && partnerMax >= 3)
                let tag = willFuseNow ? "FUSION MERGE!" : (t == 0 ? "NEW MODULE" : (t < 3 ? "TIER \(t) -> \(t + 1)" : "EXTRA MOUNT"))
                let color = willFuseNow ? GamePalette.fusionPrismatic : (t == 0 ? GamePalette.emeraldPassive : GamePalette.cyanElectric)
                let effect: String
                if t == 0 {
                    effect = "T1: Rapid kinetic rounds (20 DMG • High Fire Rate)"
                } else if t == 1 {
                    effect = "T2 EVOLUTION: Fires 2 parallel Armor-Piercing rounds (+45% DMG)"
                } else if t == 2 {
                    effect = "T3 EVOLUTION: Fires 3-Way Ricochet Volley (bounces 1x + 38 DMG)"
                } else {
                    effect = "Mounts an additional Tier 1 Gatling Turret to an open socket"
                }
                let hint: String
                let hintColor: SKColor
                if orbitalRing.hasBastionAegisCannon {
                    hint = "[ACTIVE] BASTION AEGIS CANNON DEPLOYED ON RING"
                    hintColor = GamePalette.emeraldPassive
                } else if willFuseNow {
                    hint = "MERGES T3 GATLING + T3 SHIELD -> BASTION AEGIS CANNON (FREES 1 SLOT)"
                    hintColor = GamePalette.fusionPrismatic
                } else {
                    hint = "FUSION RECIPE: T3 Gatling + T3 Shield -> Merges into Bastion Cannon"
                    hintColor = GamePalette.solarGold
                }
                return DraftCardPresentation(card: card, currentTier: t, maxTier: 3, actionTag: tag, actionColor: color, headlineBonus: "", effectDetail: effect, synergyHint: hint, synergyColor: hintColor)

            case "mount_laser":
                let t = orbitalRing.currentTier(for: .goldenLaser)
                let partnerMax = orbitalRing.maxTier(for: .cyanFrost)
                let willFuseNow = (t == 2 && partnerMax >= 3)
                let tag = willFuseNow ? "FUSION MERGE!" : (t == 0 ? "NEW MODULE" : (t < 3 ? "TIER \(t) -> \(t + 1)" : "EXTRA MOUNT"))
                let color = willFuseNow ? GamePalette.fusionPrismatic : (t == 0 ? GamePalette.emeraldPassive : GamePalette.cyanElectric)
                let effect: String
                if t == 0 {
                    effect = "T1: Piercing solar beam (58 DMG • Vaporizes Enemy Orbs)"
                } else if t == 1 {
                    effect = "T2 EVOLUTION: Refraction Ricochet (Beam bounces 1x + 84 DMG)"
                } else if t == 2 {
                    effect = "T3 EVOLUTION: Dual-Bounce Prism (Bounces 2x + Solar Burn 110 DMG)"
                } else {
                    effect = "Mounts an additional Tier 1 Solar Laser to an open socket"
                }
                let hint: String
                let hintColor: SKColor
                if orbitalRing.hasPrismaticAnnihilator {
                    hint = "[ACTIVE] PRISMATIC ANNIHILATOR DEPLOYED ON RING"
                    hintColor = GamePalette.emeraldPassive
                } else if willFuseNow {
                    hint = "MERGES T3 LASER + T3 FROST -> PRISMATIC ANNIHILATOR (FREES 1 SLOT)"
                    hintColor = GamePalette.fusionPrismatic
                } else {
                    hint = "FUSION RECIPE: T3 Laser + T3 Frost -> Merges into Prismatic Annihilator"
                    hintColor = GamePalette.solarGold
                }
                return DraftCardPresentation(card: card, currentTier: t, maxTier: 3, actionTag: tag, actionColor: color, headlineBonus: "", effectDetail: effect, synergyHint: hint, synergyColor: hintColor)

            case "mount_frost":
                let t = orbitalRing.currentTier(for: .cyanFrost)
                let partnerMax = orbitalRing.maxTier(for: .goldenLaser)
                let willFuseNow = (t == 2 && partnerMax >= 3)
                let tag = willFuseNow ? "FUSION MERGE!" : (t == 0 ? "NEW MODULE" : (t < 3 ? "TIER \(t) -> \(t + 1)" : "EXTRA MOUNT"))
                let color = willFuseNow ? GamePalette.fusionPrismatic : (t == 0 ? GamePalette.emeraldPassive : GamePalette.cyanElectric)
                let effect: String
                if t == 0 {
                    effect = "T1: Sub-zero cryo cone (21 DMG • Chills & Slows Enemies)"
                } else if t == 1 {
                    effect = "T2 EVOLUTION: +30% Cone Range & Launches 3 Piercing Ice Shards"
                } else if t == 2 {
                    effect = "T3 EVOLUTION: Absolute Zero Shatter (Triggers AoE Frost Explosion)"
                } else {
                    effect = "Mounts an additional Tier 1 Cryo Emitter to an open socket"
                }
                let hint: String
                let hintColor: SKColor
                if orbitalRing.hasPrismaticAnnihilator {
                    hint = "[ACTIVE] PRISMATIC ANNIHILATOR DEPLOYED ON RING"
                    hintColor = GamePalette.emeraldPassive
                } else if willFuseNow {
                    hint = "MERGES T3 FROST + T3 LASER -> PRISMATIC ANNIHILATOR (FREES 1 SLOT)"
                    hintColor = GamePalette.fusionPrismatic
                } else {
                    hint = "FUSION RECIPE: T3 Frost + T3 Laser -> Merges into Prismatic Annihilator"
                    hintColor = GamePalette.solarGold
                }
                return DraftCardPresentation(card: card, currentTier: t, maxTier: 3, actionTag: tag, actionColor: color, headlineBonus: "", effectDetail: effect, synergyHint: hint, synergyColor: hintColor)

            case "mount_shield":
                let t = orbitalRing.currentTier(for: .deflectorShield)
                let partnerMax = orbitalRing.maxTier(for: .rapidGatling)
                let willFuseNow = (t == 2 && partnerMax >= 3)
                let tag = willFuseNow ? "FUSION MERGE!" : (t == 0 ? "NEW MODULE" : (t < 3 ? "TIER \(t) -> \(t + 1)" : "EXTRA MOUNT"))
                let color = willFuseNow ? GamePalette.fusionPrismatic : (t == 0 ? GamePalette.emeraldPassive : GamePalette.cyanElectric)
                let effect: String
                if t == 0 {
                    effect = "T1: Curved barrier that deflects shots (+7% Overdrive on Parry)"
                } else if t == 1 {
                    effect = "T2 EVOLUTION: +35% Wider Barrier Arc & Heavy Knockback"
                } else if t == 2 {
                    effect = "T3 EVOLUTION: Golden Aegis (+70% Arc Width • Ready for Fusion)"
                } else {
                    effect = "Mounts an additional Tier 1 Aegis Shield to another sector"
                }
                let hint: String
                let hintColor: SKColor
                if orbitalRing.hasBastionAegisCannon {
                    hint = "[ACTIVE] BASTION AEGIS CANNON DEPLOYED ON RING"
                    hintColor = GamePalette.emeraldPassive
                } else if willFuseNow {
                    hint = "MERGES T3 SHIELD + T3 GATLING -> BASTION AEGIS CANNON (FREES 1 SLOT)"
                    hintColor = GamePalette.fusionPrismatic
                } else {
                    hint = "FUSION RECIPE: T3 Shield + T3 Gatling -> Merges into Bastion Cannon"
                    hintColor = GamePalette.solarGold
                }
                return DraftCardPresentation(card: card, currentTier: t, maxTier: 3, actionTag: tag, actionColor: color, headlineBonus: "", effectDetail: effect, synergyHint: hint, synergyColor: hintColor)

            case "orbit_blades":
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "ORBITAL EQUIP",
                    actionColor: GamePalette.crimsonAlert,
                    headlineBonus: "2x SAWBLADES",
                    effectDetail: "Deploys 2 autonomous spinning blades that slice foes & delete orbs",
                    synergyHint: "Independent perimeter orbit (rotates automatically around ring)",
                    synergyColor: GamePalette.solarGold
                )

            case "turret_overclock":
                let curPct = Int(orbitalRing.fireRateMultiplier * 100)
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "RANK \(ownedStacks + 1)",
                    actionColor: GamePalette.cyanElectric,
                    headlineBonus: "+34% SPD",
                    effectDetail: "All Ring Turrets Fire Rate: \(curPct)% -> \(curPct + 34)%",
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )

            case "turret_caliber":
                let curPct = Int(orbitalRing.turretDamageMultiplier * 100)
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "RANK \(ownedStacks + 1)",
                    actionColor: GamePalette.cyanElectric,
                    headlineBonus: "+40% DMG",
                    effectDetail: "All Ring Turrets Damage: \(curPct)% -> \(curPct + 40)%",
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )

            case "turret_multishot":
                let curProj = 1 + orbitalRing.turretExtraProjectiles
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "RANK \(ownedStacks + 1)",
                    actionColor: GamePalette.epicAmethyst,
                    headlineBonus: "+1 SHOT",
                    effectDetail: "Ring Turret Projectiles / Beams per Shot: \(curProj) -> \(curProj + 1)",
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )

            case "keeper_power":
                let nextDmg = Int(keeperDamage * 1.32)
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "RANK \(ownedStacks + 1)",
                    actionColor: GamePalette.crimsonAlert,
                    headlineBonus: "+32% DMG",
                    effectDetail: "Core Keeper Bolt Damage: \(Int(keeperDamage)) -> \(nextDmg) DMG",
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )

            case "keeper_triple":
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: "RANK \(ownedStacks + 1)",
                    actionColor: GamePalette.crimsonAlert,
                    headlineBonus: "+2 BOLTS",
                    effectDetail: "Core Keeper Spread Shots: \(keeperShotCount) -> \(min(5, keeperShotCount + 2)) Bolts",
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )

            default:
                let tag = ownedStacks == 0 ? "ACTIVATE" : "RANK \(ownedStacks) -> \(ownedStacks + 1)"
                return DraftCardPresentation(
                    card: card,
                    currentTier: 0,
                    maxTier: 0,
                    actionTag: tag,
                    actionColor: GamePalette.emeraldPassive,
                    headlineBonus: "",
                    effectDetail: card.description,
                    synergyHint: nil,
                    synergyColor: GamePalette.solarGold
                )
            }
        }
    }

    private func presentNextAvailableDraft() {
        guard levelUpOverlay == nil else { return }

        let isBossRelic: Bool
        if pendingBossRelicDrafts > 0 {
            pendingBossRelicDrafts -= 1
            isBossRelic = true
        } else if pendingLevelUps > 0 {
            pendingLevelUps -= 1
            isBossRelic = false
        } else {
            return
        }

        isDraggingRing = false
        SoundEngine.shared.play(.levelUp)

        let pool = buildEligibleCardPool()
        let choices = UpgradeCatalog.drawDraft(
            from: pool,
            count: 3,
            playerLevel: playerLevel,
            bossRewardOnly: isBossRelic
        )
        let presentations = makeDraftPresentations(from: choices)

        let overlay = LevelUpOverlayNode(
            sceneSize: size,
            level: playerLevel,
            presentations: presentations,
            remainingRerolls: rerollsRemaining
        )
        overlay.onRequestReroll = { [weak self] in
            guard let self = self, self.rerollsRemaining > 0 else { return [] }
            self.rerollsRemaining -= 1
            let rerolled = UpgradeCatalog.drawDraft(
                from: self.buildEligibleCardPool(),
                count: 3,
                playerLevel: self.playerLevel,
                bossRewardOnly: isBossRelic
            )
            return self.makeDraftPresentations(from: rerolled)
        }
        overlay.onSelectCard = { [weak self] chosen in
            self?.applyUpgradeCard(chosen)
            self?.levelUpOverlay?.removeFromParent()
            self?.levelUpOverlay = nil
            self?.lastFrameTime = 0
            self?.presentNextAvailableDraft()
        }
        levelUpOverlay = overlay
        addChild(overlay)
    }

    private func applyUpgradeCard(_ card: UpgradeCard) {
        if let idx = acquiredUpgrades.firstIndex(where: { $0.card.id == card.id }) {
            acquiredUpgrades[idx].count += 1
        } else {
            acquiredUpgrades.append(AcquiredUpgradeEntry(card: card, count: 1))
        }

        var newlyFusedWeapon: SocketAttachmentType?

        switch card.id {
        case "mount_gatling":    newlyFusedWeapon = orbitalRing.mountOrUpgrade(.rapidGatling)
        case "mount_laser":      newlyFusedWeapon = orbitalRing.mountOrUpgrade(.goldenLaser)
        case "mount_frost":      newlyFusedWeapon = orbitalRing.mountOrUpgrade(.cyanFrost)
        case "mount_shield":     newlyFusedWeapon = orbitalRing.mountOrUpgrade(.deflectorShield)
        case "turret_overclock": orbitalRing.fireRateMultiplier += 0.34
        case "turret_caliber":   orbitalRing.turretDamageMultiplier += 0.40
        case "turret_multishot": orbitalRing.turretExtraProjectiles = min(3, orbitalRing.turretExtraProjectiles + 1)
        case "wide_shield":      orbitalRing.expandShieldArc(multiplier: 1.45)
        case "keeper_triple":    keeperShotCount = min(5, keeperShotCount + 2)
        case "keeper_haste":     keeperCooldownInterval = max(0.20, keeperCooldownInterval * 0.74)
        case "keeper_power":     keeperDamage *= 1.32
        case "keeper_ricochet":  keeperRicochetCount += 1
        case "orbit_blades":     orbitalRing.enableOrbitBlades()
        case "frost_nova_spin":  orbitalRing.hasFrostNovaSpin = true
        case "vampiric_core":
            vampiricHealPerLevel += 8
            coreHP = min(maxCoreHP, coreHP + 30)
            hpLabel.text = "\(coreHP)/\(maxCoreHP)"
            updateStarMissionHUD()
        case "overdrive_amp":    overdriveGainMultiplier += 0.45
        default: break
        }

        updateSynergyStatusBanner()

        if let fused = newlyFusedWeapon {
            SoundEngine.shared.play(.levelUp)
            heavyHaptic.impactOccurred()
            triggerScreenShake(intensity: 7.5, duration: 0.30)
            spawnImpactSparks(at: arenaCenter, color: fused.accentColor, count: 24)
            spawnFloatingTag("WEAPON FUSED: \(fused.displayName.uppercased()) (+1 FREE SLOT)!", at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 120), color: GamePalette.fusionPrismatic)
        } else {
            spawnFloatingTag(card.title, at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 70), color: card.category.badgeColor)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        if isPausedByModal || isGameOver {
            lastFrameTime = currentTime
            return
        }

        let dt = lastFrameTime == 0 ? (1.0 / 60.0) : min(0.05, currentTime - lastFrameTime)
        lastFrameTime = currentTime

        if bossRelicChestNode != nil {
            bossRelicAutoCollectTimer -= dt
            if bossRelicAutoCollectTimer <= 0 {
                collectBossRelicChest()
                return
            }
        }

        if globalEnemyShotLockout > 0 {
            globalEnemyShotLockout = max(0, globalEnemyShotLockout - dt)
        }

        if !isDraggingRing {
            if orbitalRing.updateRingInertia(dt: dt) {
                triggerFrostNovaRing()
            }
        }

        orbitalRing.updateOrbitBlades(dt: dt)
        updateOverdriveOrbs(dt: dt)

        radarPulseTimer += dt
        if radarPulseTimer >= 2.8 {
            radarPulseTimer = 0.0
            spawnAmbientRadarPulse()
        }

        updateWaveSpawner(dt: dt)
        updateSupplyDrone(dt: dt)
        updateKeeperCombat(dt: dt)
        updateRingTurretsCombat(dt: dt)
        updateOrbitBladesCombat(dt: dt)
        updateProjectiles(dt: dt)
        updateEnemies(dt: dt)
        cleanupDeadEntities()
    }

    private func spawnAmbientRadarPulse() {
        let sweep = SKShapeNode(circleOfRadius: 112.0)
        sweep.position = arenaCenter
        sweep.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.20)
        sweep.lineWidth = 1.5
        sweep.fillColor = .clear
        sweep.zPosition = 2
        worldLayer.addChild(sweep)

        sweep.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 3.8, duration: 1.8),
                SKAction.fadeOut(withDuration: 1.8)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func updateWaveSpawner(dt: TimeInterval) {
        if enemiesRemainingToSpawn > 0 {
            waveSpawnTimer -= dt
            if waveSpawnTimer <= 0 {
                enemiesRemainingToSpawn -= 1
                waveSpawnTimer = max(0.68, 1.58 - Double(currentWave) * 0.06)

                let roll = Int.random(in: 1...100)
                if currentWave >= 4 && roll <= 22 {
                    spawnEnemy(type: .golem)
                } else if currentWave >= 2 && roll <= 42 {
                    spawnEnemy(type: .sniper)
                } else {
                    spawnEnemy(type: .swarmer)
                }
            }
        } else if enemies.isEmpty && bossRelicChestNode == nil {
            waveClearDelayTimer += dt
            if waveClearDelayTimer >= 1.2 {
                waveClearDelayTimer = 0.0
                if currentWave < totalWaves {
                    setupWave(currentWave + 1)
                } else {
                    showStageSummary(victory: true)
                }
            }
        }
    }

    private func updateKeeperCombat(dt: TimeInterval) {
        keeperFireTimer -= dt

        let incomingDangerOrb = projectiles
            .filter { !$0.fromPlayer && $0.lifeTimer > 0 && hypot($0.position.x - arenaCenter.x, $0.position.y - arenaCenter.y) < 210.0 }
            .min { hypot($0.position.x - arenaCenter.x, $0.position.y - arenaCenter.y) < hypot($1.position.x - arenaCenter.x, $1.position.y - arenaCenter.y) }

        let targetPoint: CGPoint?
        if let orb = incomingDangerOrb {
            targetPoint = orb.position
        } else if let drone = supplyDroneNode {
            targetPoint = drone.position
        } else if let nearestEnemy = enemies.min(by: {
            hypot($0.position.x - arenaCenter.x, $0.position.y - arenaCenter.y) <
            hypot($1.position.x - arenaCenter.x, $1.position.y - arenaCenter.y)
        }) {
            targetPoint = nearestEnemy.position
        } else {
            targetPoint = nil
        }

        guard let aimTarget = targetPoint else { return }
        keeper.aimToward(aimTarget)

        if keeperFireTimer <= 0 {
            keeperFireTimer = keeperCooldownInterval
            SoundEngine.shared.play(.keeperShot)
            let origin = keeper.keeperWorldPosition()
            spawnMuzzleFlash(at: origin, color: GamePalette.cyanElectric, radius: 6.0)

            let baseAngle = atan2(aimTarget.y - origin.y, aimTarget.x - origin.x)
            let speed: CGFloat = 520.0
            let spreadStep: CGFloat = 0.16

            for i in 0..<keeperShotCount {
                let offsetIndex = CGFloat(i) - CGFloat(keeperShotCount - 1) * 0.5
                let angle = baseAngle + offsetIndex * spreadStep
                let bolt = ProjectileNode(
                    position: origin,
                    velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                    damage: keeperDamage,
                    fromPlayer: true,
                    color: GamePalette.cyanElectric,
                    radius: 4.5,
                    pierceCount: keeperPierceCount,
                    ricochetCount: keeperRicochetCount
                )
                bolt.zPosition = 20
                projectiles.append(bolt)
                worldLayer.addChild(bolt)
            }
        }
    }

    private func updateRingTurretsCombat(dt: TimeInterval) {
        for i in orbitalRing.sockets.indices {
            guard let type = orbitalRing.sockets[i].attachment, type.isTurretCapable else { continue }
            guard orbitalRing.tickSocketCooldown(at: i, dt: dt) else { continue }

            let muzzlePos = orbitalRing.socketWorldPosition(i)
            let baseAngle = orbitalRing.worldAngleForSocket(i)
            let tier = orbitalRing.sockets[i].tier
            let tierMultiplier = (1.0 + CGFloat(tier - 1) * 0.45) * orbitalRing.turretDamageMultiplier
            orbitalRing.triggerTurretRecoil(at: i)

            switch type {
            case .rapidGatling, .bastionAegisCannon:
                let isBastion = (type == .bastionAegisCannon)
                let bulletColor: SKColor = (tier >= 3 || isBastion) ? GamePalette.solarGold : .orange
                spawnMuzzleFlash(at: muzzlePos, color: bulletColor, radius: 6.5)

                let baseVolley = isBastion ? 3 : tier
                let totalShots = baseVolley + orbitalRing.turretExtraProjectiles
                let pierce = (tier >= 2 || isBastion) ? 1 : 0
                let ricochet = (tier >= 3 || isBastion) ? 1 : 0
                let spread: CGFloat = 0.12
                let speed: CGFloat = 610.0

                for s in 0..<totalShots {
                    let offset = (CGFloat(s) - CGFloat(totalShots - 1) * 0.5) * spread
                    let angle = baseAngle + offset
                    let proj = ProjectileNode(
                        position: muzzlePos,
                        velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                        damage: (isBastion ? 26.0 : 20.0) * tierMultiplier,
                        fromPlayer: true,
                        color: bulletColor,
                        radius: (tier >= 3 || isBastion) ? 4.6 : 4.2,
                        pierceCount: pierce,
                        ricochetCount: ricochet
                    )
                    proj.zPosition = 20
                    projectiles.append(proj)
                    worldLayer.addChild(proj)
                }

            case .goldenLaser:
                SoundEngine.shared.play(.laserBeam)
                triggerScreenShake(intensity: 2.5, duration: 0.12)
                let bounces = max(0, tier - 1)
                let beamCount = 1 + orbitalRing.turretExtraProjectiles
                for s in 0..<beamCount {
                    let offset = (CGFloat(s) - CGFloat(beamCount - 1) * 0.5) * 0.12
                    fireRefractingLaserBeam(
                        from: muzzlePos,
                        angle: baseAngle + offset,
                        damage: 58 * tierMultiplier,
                        tier: tier,
                        ricochetBounces: bounces,
                        isPrismaticFusion: false
                    )
                }

            case .prismaticAnnihilator:
                SoundEngine.shared.play(.laserBeam)
                triggerScreenShake(intensity: 3.5, duration: 0.15)
                let beamCount = 1 + orbitalRing.turretExtraProjectiles
                for s in 0..<beamCount {
                    let offset = (CGFloat(s) - CGFloat(beamCount - 1) * 0.14)
                    fireRefractingLaserBeam(
                        from: muzzlePos,
                        angle: baseAngle + offset,
                        damage: 82 * tierMultiplier,
                        tier: 3,
                        ricochetBounces: 3,
                        isPrismaticFusion: true
                    )
                }

            case .cyanFrost:
                let coneCount = 1 + orbitalRing.turretExtraProjectiles
                for s in 0..<coneCount {
                    let offset = (CGFloat(s) - CGFloat(coneCount - 1) * 0.5) * 0.22
                    fireFrostConePulse(from: muzzlePos, angle: baseAngle + offset, damage: 21 * tierMultiplier, tier: tier)
                }

            case .deflectorShield:
                break
            }
        }
    }

    private func updateOrbitBladesCombat(dt: TimeInterval) {
        let bladePositions = orbitalRing.orbitBladeWorldPositions()
        guard !bladePositions.isEmpty else { return }

        bladeTrailTimer += dt
        let shouldSpawnTrail = bladeTrailTimer >= 0.045
        if shouldSpawnTrail { bladeTrailTimer = 0.0 }

        for bladePos in bladePositions {
            if shouldSpawnTrail {
                let ghost = SKShapeNode(circleOfRadius: 5.5)
                ghost.position = bladePos
                ghost.fillColor = GamePalette.crimsonAlert.withAlphaComponent(0.45)
                ghost.strokeColor = .clear
                ghost.zPosition = 14
                worldLayer.addChild(ghost)
                ghost.run(SKAction.sequence([
                    SKAction.group([SKAction.scale(to: 0.2, duration: 0.18), SKAction.fadeOut(withDuration: 0.18)]),
                    SKAction.removeFromParent()
                ]))
            }

            for enemyProj in projectiles where !enemyProj.fromPlayer && enemyProj.lifeTimer > 0 {
                if hypot(bladePos.x - enemyProj.position.x, bladePos.y - enemyProj.position.y) <= enemyProj.collisionRadius + 18.0 {
                    spawnImpactSparks(at: enemyProj.position, color: GamePalette.crimsonAlert, count: 5)
                    enemyProj.lifeTimer = 0
                }
            }

            for enemy in enemies where !enemy.isDead {
                if hypot(bladePos.x - enemy.position.x, bladePos.y - enemy.position.y) <= enemy.collisionRadius + 16.0 {
                    _ = enemy.takeDamage(85.0 * CGFloat(dt), allowShatter: true)
                }
            }
        }
    }

    private func fireRefractingLaserBeam(
        from origin: CGPoint,
        angle: CGFloat,
        damage: CGFloat,
        tier: Int,
        ricochetBounces: Int,
        isPrismaticFusion: Bool
    ) {
        let range: CGFloat = isPrismaticFusion ? 430.0 : (370.0 + CGFloat(tier - 1) * 35.0)
        let endPoint = CGPoint(x: origin.x + cos(angle) * range, y: origin.y + sin(angle) * range)
        let beamColor: SKColor = isPrismaticFusion ? GamePalette.frostIce : GamePalette.solarGold

        renderLaserSegment(
            from: origin,
            to: endPoint,
            color: beamColor,
            width: (isPrismaticFusion ? 9.0 : 5.5) + CGFloat(tier - 1) * 1.4
        )

        let dirX = cos(angle)
        let dirY = sin(angle)

        for enemyProj in projectiles where !enemyProj.fromPlayer && enemyProj.lifeTimer > 0 {
            let toProjX = enemyProj.position.x - origin.x
            let toProjY = enemyProj.position.y - origin.y
            let along = toProjX * dirX + toProjY * dirY
            if along >= 0 && along <= range {
                let perp = abs(toProjX * (-dirY) + toProjY * dirX)
                if perp <= enemyProj.collisionRadius + 12.0 {
                    spawnImpactSparks(at: enemyProj.position, color: beamColor, count: 5)
                    enemyProj.lifeTimer = 0
                }
            }
        }

        if let drone = supplyDroneNode {
            let toDroneX = drone.position.x - origin.x
            let toDroneY = drone.position.y - origin.y
            let along = toDroneX * dirX + toDroneY * dirY
            if along >= 0 && along <= range {
                let perp = abs(toDroneX * (-dirY) + toDroneY * dirX)
                if perp <= 20.0 {
                    supplyDroneHP -= damage
                    if supplyDroneHP <= 0 {
                        destroySupplyDrone(at: drone.position)
                    }
                }
            }
        }

        var hitEnemies: [EnemyNode] = []
        for enemy in enemies where !enemy.isDead {
            let toEnemyX = enemy.position.x - origin.x
            let toEnemyY = enemy.position.y - origin.y
            let along = toEnemyX * dirX + toEnemyY * dirY
            if along >= 0 && along <= range {
                let perp = abs(toEnemyX * (-dirY) + toEnemyY * dirX)
                if perp <= enemy.collisionRadius + 10.0 {
                    hitEnemies.append(enemy)
                    if isPrismaticFusion {
                        enemy.applyChill(duration: 3.0)
                    }
                    let effectiveDmg = (tier >= 3 || isPrismaticFusion) ? (damage * 1.25) : damage
                    let result = enemy.takeDamage(effectiveDmg, allowShatter: true)
                    spawnImpactSparks(at: enemy.position, color: beamColor, count: 5)
                    if result.shattered {
                        SoundEngine.shared.play(.shatterCrit)
                        spawnFloatingTag(isPrismaticFusion ? "PRISMATIC SHATTER!" : "SHATTER CRIT!", at: convert(enemy.position, from: worldLayer), color: beamColor)
                    }
                }
            }
        }

        if ricochetBounces > 0, let primaryHit = hitEnemies.first {
            var currentSource = primaryHit
            var bounceDmg = damage * 0.72

            for _ in 0..<ricochetBounces {
                guard let nextTarget = enemies.first(where: { candidate in
                    !candidate.isDead &&
                    !hitEnemies.contains(where: { $0 === candidate }) &&
                    hypot(candidate.position.x - currentSource.position.x, candidate.position.y - currentSource.position.y) <= 230.0
                }) else { break }

                hitEnemies.append(nextTarget)
                renderLaserSegment(
                    from: currentSource.position,
                    to: nextTarget.position,
                    color: isPrismaticFusion ? GamePalette.solarGold : GamePalette.cyanElectric,
                    width: 4.2
                )

                if isPrismaticFusion {
                    nextTarget.applyChill(duration: 2.6)
                }
                let bounceResult = nextTarget.takeDamage(bounceDmg, allowShatter: true)
                spawnImpactSparks(at: nextTarget.position, color: beamColor, count: 6)
                if bounceResult.shattered {
                    SoundEngine.shared.play(.shatterCrit)
                }

                currentSource = nextTarget
                bounceDmg *= 0.85
            }
        }
    }

    private func renderLaserSegment(from start: CGPoint, to end: CGPoint, color: SKColor, width: CGFloat) {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)

        let beam = SKShapeNode(path: path)
        beam.strokeColor = color
        beam.lineWidth = width
        beam.zPosition = 25
        worldLayer.addChild(beam)

        let coreBeam = SKShapeNode(path: path)
        coreBeam.strokeColor = .white
        coreBeam.lineWidth = max(1.6, width * 0.32)
        coreBeam.zPosition = 26
        worldLayer.addChild(coreBeam)

        let fade = SKAction.sequence([SKAction.fadeOut(withDuration: 0.16), SKAction.removeFromParent()])
        beam.run(fade)
        coreBeam.run(fade)
    }

    private func fireFrostConePulse(from origin: CGPoint, angle: CGFloat, damage: CGFloat, tier: Int) {
        let coneRange: CGFloat = 215.0 + CGFloat(tier - 1) * 32.0
        let halfConeAngle: CGFloat = 0.44 + CGFloat(tier - 1) * 0.04

        let wedgePath = CGMutablePath()
        wedgePath.move(to: .zero)
        wedgePath.addArc(center: .zero, radius: coneRange, startAngle: -halfConeAngle, endAngle: halfConeAngle, clockwise: false)
        wedgePath.closeSubpath()

        let coneFlash = SKShapeNode(path: wedgePath)
        coneFlash.position = origin
        coneFlash.zRotation = angle
        coneFlash.fillColor = GamePalette.frostIce.withAlphaComponent(0.24)
        coneFlash.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.65)
        coneFlash.lineWidth = 1.4
        coneFlash.setScale(0.18)
        coneFlash.zPosition = 22
        worldLayer.addChild(coneFlash)

        coneFlash.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.18),
                SKAction.fadeOut(withDuration: 0.22)
            ]),
            SKAction.removeFromParent()
        ]))

        if tier >= 2 {
            for s in -1...1 {
                let shardAngle = angle + CGFloat(s) * 0.16
                let shard = ProjectileNode(
                    position: origin,
                    velocity: CGVector(dx: cos(shardAngle) * 480.0, dy: sin(shardAngle) * 480.0),
                    damage: damage * 0.65,
                    fromPlayer: true,
                    color: GamePalette.frostIce,
                    radius: 4.0,
                    pierceCount: 1
                )
                shard.zPosition = 21
                projectiles.append(shard)
                worldLayer.addChild(shard)
            }
        }

        let particleCount = 12 + tier * 3
        for _ in 0..<particleCount {
            let spreadAngle = angle + CGFloat.random(in: -halfConeAngle...halfConeAngle)
            let travelDist = CGFloat.random(in: (coneRange * 0.45)...coneRange)
            let pRadius = CGFloat.random(in: 2.5...5.5)

            let flake = SKShapeNode(circleOfRadius: pRadius)
            flake.position = origin
            flake.fillColor = Bool.random() ? GamePalette.frostIce : .white
            flake.strokeColor = GamePalette.cyanElectric
            flake.lineWidth = 0.8
            flake.alpha = 0.92
            flake.zPosition = 23
            worldLayer.addChild(flake)

            let duration = TimeInterval.random(in: 0.16...0.26)
            let move = SKAction.moveBy(x: cos(spreadAngle) * travelDist, y: sin(spreadAngle) * travelDist, duration: duration)
            move.timingMode = .easeOut
            flake.run(SKAction.sequence([
                SKAction.group([
                    move,
                    SKAction.scale(to: 1.7, duration: duration),
                    SKAction.fadeOut(withDuration: duration)
                ]),
                SKAction.removeFromParent()
            ]))
        }

        let chillDuration = 2.6 + Double(tier - 1) * 0.7
        for enemy in enemies where !enemy.isDead {
            let dx = enemy.position.x - origin.x
            let dy = enemy.position.y - origin.y
            let dist = hypot(dx, dy)
            if dist <= coneRange + enemy.collisionRadius {
                let enemyAngle = atan2(dy, dx)
                let diff = atan2(sin(enemyAngle - angle), cos(enemyAngle - angle))
                if abs(diff) <= halfConeAngle {
                    enemy.applyChill(duration: chillDuration)
                    _ = enemy.takeDamage(damage, allowShatter: tier >= 3)
                    spawnImpactSparks(at: enemy.position, color: GamePalette.frostIce, count: 3)

                    if tier >= 3 {
                        for nearby in enemies where !nearby.isDead && nearby !== enemy {
                            if hypot(nearby.position.x - enemy.position.x, nearby.position.y - enemy.position.y) <= 85.0 {
                                nearby.applyChill(duration: 2.2)
                                _ = nearby.takeDamage(damage * 0.45, allowShatter: false)
                            }
                        }
                    }
                }
            }
        }
    }

    private func updateProjectiles(dt: TimeInterval) {
        for proj in projectiles where proj.lifeTimer > 0 {
            proj.update(dt: dt)

            if proj.fromPlayer {
                if let drone = supplyDroneNode,
                   hypot(proj.position.x - drone.position.x, proj.position.y - drone.position.y) <= 20.0 {
                    supplyDroneHP -= proj.damage
                    spawnImpactSparks(at: proj.position, color: GamePalette.solarGold, count: 5)
                    proj.lifeTimer = 0
                    if supplyDroneHP <= 0 {
                        destroySupplyDrone(at: drone.position)
                    }
                    continue
                }

                var hitEnemyOrb = false
                for enemyProj in projectiles where !enemyProj.fromPlayer && enemyProj.lifeTimer > 0 {
                    if hypot(proj.position.x - enemyProj.position.x, proj.position.y - enemyProj.position.y) <= enemyProj.collisionRadius + proj.collisionRadius + 6.0 {
                        enemyProj.projectileHP -= proj.damage
                        spawnImpactSparks(at: enemyProj.position, color: GamePalette.cyanElectric, count: 4)
                        if enemyProj.projectileHP <= 0 {
                            enemyProj.lifeTimer = 0
                            score += 10
                        }
                        if proj.remainingPierces > 0 {
                            proj.remainingPierces -= 1
                        } else {
                            proj.lifeTimer = 0
                        }
                        hitEnemyOrb = true
                        break
                    }
                }
                if hitEnemyOrb { continue }

                for enemy in enemies where !enemy.isDead {
                    if hypot(proj.position.x - enemy.position.x, proj.position.y - enemy.position.y) <= enemy.collisionRadius + 6.0 {
                        let result = enemy.takeDamage(proj.damage, allowShatter: true)
                        spawnImpactSparks(at: proj.position, color: GamePalette.cyanElectric, count: 4)
                        if result.shattered {
                            SoundEngine.shared.play(.shatterCrit)
                            spawnFloatingTag("SHATTER!", at: convert(enemy.position, from: worldLayer), color: GamePalette.frostIce)
                        }
                        if proj.remainingRicochets > 0,
                           let nextTarget = enemies.first(where: { !$0.isDead && $0 !== enemy && hypot($0.position.x - enemy.position.x, $0.position.y - enemy.position.y) < 210.0 }) {
                            proj.remainingRicochets -= 1
                            proj.bounceToward(nextTarget.position)
                        } else if proj.remainingPierces > 0 {
                            proj.remainingPierces -= 1
                        } else {
                            proj.lifeTimer = 0
                        }
                        break
                    }
                }
            } else {
                let distFromCenter = hypot(proj.position.x - arenaCenter.x, proj.position.y - arenaCenter.y)
                if distFromCenter <= orbitalRing.ringRadius + 26.0 && distFromCenter >= orbitalRing.ringRadius - 14.0 {
                    let incomingAngle = atan2(proj.position.y - arenaCenter.y, proj.position.x - arenaCenter.x)
                    let shieldInfo = orbitalRing.shieldProtectionInfo(for: incomingAngle)
                    if shieldInfo.protected {
                        let targetPos = enemies.first(where: { !$0.isDead })?.position ?? CGPoint(
                            x: arenaCenter.x + cos(incomingAngle) * 450,
                            y: arenaCenter.y + sin(incomingAngle) * 450
                        )
                        proj.deflectToward(targetPos)
                        addOverdriveCharge(7.0)
                        score += 30
                        orbitalRing.triggerShieldImpactFlash()
                        spawnImpactSparks(at: proj.position, color: GamePalette.cyanElectric, count: 8)
                        triggerScreenShake(intensity: 3.5, duration: 0.14)
                        SoundEngine.shared.play(.shieldParry)
                        lightHaptic.impactOccurred()
                        spawnFloatingTag("PARRY! +7%", at: convert(proj.position, from: worldLayer), color: GamePalette.cyanElectric)

                        if shieldInfo.isBastionCannon {
                            triggerBastionCounterVolley(fromWorldAngle: incomingAngle)
                        }
                    }
                } else if distFromCenter <= 34.0 {
                    applyCoreDamage(Int(proj.damage))
                    proj.lifeTimer = 0
                }
            }
        }
    }

    private func updateEnemies(dt: TimeInterval) {
        for enemy in enemies where !enemy.isDead {
            enemy.updateMovement(dt: dt, targetCenter: arenaCenter)

            if enemy.type == .sniper {
                enemy.shootCooldown -= dt
                if enemy.shootCooldown <= 0 && globalEnemyShotLockout <= 0 {
                    enemy.shootCooldown = max(2.6, 3.8 - Double(currentWave) * 0.06)
                    globalEnemyShotLockout = 1.4
                    spawnAimTelegraph(from: enemy.position, to: arenaCenter, color: GamePalette.crimsonAlert) { [weak self, weak enemy] in
                        guard let self = self, let enemy = enemy, !enemy.isDead, !self.isGameOver else { return }
                        self.spawnMuzzleFlash(at: enemy.position, color: GamePalette.crimsonAlert, radius: 9.0)
                        let angle = atan2(self.arenaCenter.y - enemy.position.y, self.arenaCenter.x - enemy.position.x)
                        let shot = ProjectileNode(
                            position: enemy.position,
                            velocity: CGVector(dx: cos(angle) * 145.0, dy: sin(angle) * 145.0),
                            damage: 8,
                            fromPlayer: false,
                            color: GamePalette.crimsonAlert,
                            radius: 7.5
                        )
                        shot.lifeTimer = 4.6
                        shot.zPosition = 20
                        self.projectiles.append(shot)
                        self.worldLayer.addChild(shot)
                    }
                }
            } else if enemy.type == .boss {
                bossVolleyTimer -= dt
                if bossVolleyTimer <= 0 && globalEnemyShotLockout <= 0 {
                    let tier = enemy.bossTier
                    bossVolleyTimer = max(2.8, 4.6 - Double(tier) * 0.55)
                    globalEnemyShotLockout = 1.6

                    spawnAimTelegraph(from: enemy.position, to: arenaCenter, color: GamePalette.voidPurple) { [weak self, weak enemy] in
                        guard let self = self, let enemy = enemy, !enemy.isDead, !self.isGameOver else { return }
                        self.spawnMuzzleFlash(at: enemy.position, color: GamePalette.voidPurple, radius: 12.0)
                        let baseAngle = atan2(self.arenaCenter.y - enemy.position.y, self.arenaCenter.x - enemy.position.x)

                        let shotCount = tier + 1
                        let spread: CGFloat = 0.15
                        let speed: CGFloat = 130.0 + CGFloat(tier) * 12.0

                        for s in 0..<shotCount {
                            let offset = (CGFloat(s) - CGFloat(shotCount - 1) * 0.5) * spread
                            let angle = baseAngle + offset
                            let shot = ProjectileNode(
                                position: enemy.position,
                                velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                                damage: CGFloat(8 + tier * 2),
                                fromPlayer: false,
                                color: tier >= 3 ? GamePalette.crimsonAlert : GamePalette.voidPurple,
                                radius: 8.0
                            )
                            shot.lifeTimer = 4.8
                            shot.zPosition = 20
                            self.projectiles.append(shot)
                            self.worldLayer.addChild(shot)
                        }
                    }
                }
            }

            let distFromCenter = hypot(enemy.position.x - arenaCenter.x, enemy.position.y - arenaCenter.y)
            if distFromCenter <= orbitalRing.ringRadius + enemy.collisionRadius {
                let approachAngle = atan2(enemy.position.y - arenaCenter.y, enemy.position.x - arenaCenter.x)
                let shieldInfo = orbitalRing.shieldProtectionInfo(for: approachAngle)
                if shieldInfo.protected && enemy.type != .boss {
                    enemy.position.x += cos(approachAngle) * 65.0
                    enemy.position.y += sin(approachAngle) * 65.0
                    _ = enemy.takeDamage(16, allowShatter: true)
                    orbitalRing.triggerShieldImpactFlash()
                    spawnImpactSparks(at: enemy.position, color: GamePalette.cyanElectric, count: 6)
                    SoundEngine.shared.play(.shieldParry)
                    lightHaptic.impactOccurred()
                    spawnFloatingTag("BLOCKED", at: convert(enemy.position, from: worldLayer), color: GamePalette.cyanElectric)
                } else if distFromCenter <= 42.0 {
                    applyCoreDamage(enemy.coreDamage)
                    enemy.currentHP = 0
                }
            }
        }
    }

    private func spawnAimTelegraph(from origin: CGPoint, to target: CGPoint, color: SKColor, onFire: @escaping () -> Void) {
        let path = CGMutablePath()
        path.move(to: origin)
        path.addLine(to: target)

        let line = SKShapeNode(path: path)
        line.strokeColor = color.withAlphaComponent(0.45)
        line.lineWidth = 1.5
        line.zPosition = 8
        worldLayer.addChild(line)

        line.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.95, duration: 0.35),
            SKAction.fadeAlpha(to: 0.25, duration: 0.35),
            SKAction.removeFromParent(),
            SKAction.run(onFire)
        ]))
    }

    private func cleanupDeadEntities() {
        for enemy in enemies where enemy.isDead {
            if enemy.parent != nil {
                let burstColor: SKColor
                let burstCount: Int
                let killOverdriveGain: CGFloat

                switch enemy.type {
                case .swarmer:
                    burstColor = GamePalette.voidPurple
                    burstCount = 8
                    killOverdriveGain = 1.5
                case .golem:
                    burstColor = GamePalette.crimsonAlert
                    burstCount = 14
                    killOverdriveGain = 5.0
                case .sniper:
                    burstColor = GamePalette.cyanElectric
                    burstCount = 10
                    killOverdriveGain = 3.0
                case .boss:
                    burstColor = GamePalette.solarGold
                    burstCount = 26
                    killOverdriveGain = 18.0
                }

                spawnImpactSparks(at: enemy.position, color: burstColor, count: burstCount)
                if enemy.type == .boss || enemy.type == .golem {
                    triggerScreenShake(intensity: enemy.type == .boss ? 10.0 : 4.0, duration: 0.25)
                }

                if enemy.type == .boss {
                    spawnBossRelicChest(at: enemy.position)
                }

                addOverdriveCharge(killOverdriveGain)
                trySpawnOverdriveEnergyOrb(at: enemy.position, enemyType: enemy.type)

                defeatCount += 1
                waveDefeatedEnemies += 1
                updateWaveProgressBar()

                let waveEXPBonus = Int(Double(enemy.expReward) * (1.0 + Double(currentWave - 1) * 0.08))
                score += waveEXPBonus * 5
                gainEXP(waveEXPBonus)
                enemy.removeFromParent()
            }
        }
        enemies.removeAll { $0.isDead }

        for proj in projectiles where proj.lifeTimer <= 0 {
            proj.removeFromParent()
        }
        projectiles.removeAll { $0.lifeTimer <= 0 }
    }

    private func gainEXP(_ amount: Int) {
        let boosted = Int(Double(amount) * SaveManager.shared.bonusEXPMultiplier)
        currentEXP += boosted
        var leveledUp = false
        while currentEXP >= expToNextLevel {
            currentEXP -= expToNextLevel
            playerLevel += 1
            pendingLevelUps += 1
            leveledUp = true

            expToNextLevel = Int(Double(expToNextLevel) * 1.22) + (playerLevel * 8)
            levelLabel.text = "LVL \(playerLevel)"

            if vampiricHealPerLevel > 0 {
                coreHP = min(maxCoreHP, coreHP + vampiricHealPerLevel)
                hpLabel.text = "\(coreHP)/\(maxCoreHP)"
                updateStarMissionHUD()
            }
        }
        expFillBar.xScale = max(0.05, CGFloat(currentEXP) / CGFloat(expToNextLevel))

        if leveledUp {
            presentNextAvailableDraft()
        }
    }

    private func applyCoreDamage(_ dmg: Int) {
        coreHP = max(0, coreHP - dmg)
        hpLabel.text = "\(coreHP)/\(maxCoreHP)"
        updateStarMissionHUD()
        SoundEngine.shared.play(.coreHit)
        triggerScreenShake(intensity: 6.5, duration: 0.22)
        heavyHaptic.impactOccurred()

        damageVignette.removeAllActions()
        damageVignette.alpha = 0.75
        damageVignette.run(SKAction.fadeOut(withDuration: 0.32))

        if coreHP <= 0 && !isGameOver {
            showStageSummary(victory: false)
        }
    }

    private func triggerScreenShake(intensity: CGFloat, duration: TimeInterval) {
        let basePos = CGPoint(
            x: arenaCenter.x * (1.0 - worldZoomScale),
            y: arenaCenter.y * (1.0 - worldZoomScale)
        )
        worldLayer.removeAction(forKey: "shake")
        worldLayer.position = basePos
        let steps = max(2, Int(duration / 0.03))
        var actions: [SKAction] = []
        for i in 0..<steps {
            let decay = 1.0 - (CGFloat(i) / CGFloat(steps))
            let dx = CGFloat.random(in: -intensity...intensity) * decay
            let dy = CGFloat.random(in: -intensity...intensity) * decay
            actions.append(SKAction.move(to: CGPoint(x: basePos.x + dx, y: basePos.y + dy), duration: 0.03))
        }
        actions.append(SKAction.move(to: basePos, duration: 0.03))
        worldLayer.run(SKAction.sequence(actions), withKey: "shake")
    }

    private func spawnMuzzleFlash(at pos: CGPoint, color: SKColor, radius: CGFloat) {
        let flash = SKShapeNode(circleOfRadius: radius)
        flash.position = pos
        flash.fillColor = .white
        flash.strokeColor = color
        flash.lineWidth = 2.0
        flash.zPosition = 24
        worldLayer.addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.6, duration: 0.07), SKAction.fadeOut(withDuration: 0.07)]),
            SKAction.removeFromParent()
        ]))
    }

    private func spawnImpactSparks(at pos: CGPoint, color: SKColor, count: Int) {
        if count >= 8 {
            let shockwave = SKShapeNode(circleOfRadius: 8.0)
            shockwave.position = pos
            shockwave.strokeColor = color
            shockwave.lineWidth = 2.5
            shockwave.fillColor = color.withAlphaComponent(0.15)
            shockwave.zPosition = 27
            worldLayer.addChild(shockwave)

            let expand = SKAction.scale(to: count >= 20 ? 5.5 : 3.2, duration: 0.28)
            expand.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.28)
            shockwave.run(SKAction.sequence([SKAction.group([expand, fade]), SKAction.removeFromParent()]))
        }

        for _ in 0..<count {
            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.0...4.0))
            spark.position = pos
            spark.fillColor = color
            spark.strokeColor = .white
            spark.lineWidth = 0.8
            spark.zPosition = 28
            worldLayer.addChild(spark)

            let angle = CGFloat.random(in: 0..<(2 * .pi))
            let dist = CGFloat.random(in: 20.0...54.0)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.26)
            move.timingMode = .easeOut
            spark.run(SKAction.sequence([
                SKAction.group([move, SKAction.fadeOut(withDuration: 0.26), SKAction.scale(to: 0.1, duration: 0.26)]),
                SKAction.removeFromParent()
            ]))
        }
    }

    // MARK: - Stage Victory / Defeat Summary (100% Vector Badges, Zero Emoji)
    private func showStageSummary(victory: Bool) {
        isGameOver = true
        let hpPercent = Int((Double(coreHP) / Double(maxCoreHP)) * 100.0)
        let earnedShards: Int
        if victory {
            SoundEngine.shared.play(.stageClear)
            earnedShards = SaveManager.shared.recordStageClear(stageId: selectedStage.id, remainingHPPercent: hpPercent, score: score, kills: defeatCount)
        } else {
            earnedShards = SaveManager.shared.recordRunStats(score: score, kills: defeatCount)
        }

        let container = SKNode()
        container.zPosition = 250

        let dim = SKShapeNode(rectOf: size)
        dim.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.88)
        dim.strokeColor = .clear
        container.addChild(dim)

        let card = SKShapeNode(rectOf: CGSize(width: size.width - 44, height: 356), cornerRadius: 12)
        card.position = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
        card.fillColor = GamePalette.panelElevated
        card.strokeColor = victory ? GamePalette.solarGold : GamePalette.crimsonAlert
        card.lineWidth = 2.0
        container.addChild(card)

        let missionSub = SKLabelNode(fontNamed: "Menlo-Bold")
        missionSub.text = "SECTOR TELEMETRY // \(selectedStage.title.uppercased())"
        missionSub.fontSize = 10
        missionSub.fontColor = GamePalette.cyanElectric
        missionSub.position = CGPoint(x: 0, y: 144)
        card.addChild(missionSub)

        let header = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        header.text = victory ? "BASTION SECURED" : "PRISMA CORE SHATTERED"
        header.fontSize = 21
        header.fontColor = victory ? GamePalette.solarGold : GamePalette.crimsonAlert
        header.position = CGPoint(x: 0, y: 116)
        card.addChild(header)

        let stars = victory ? (hpPercent >= 80 ? 3 : (hpPercent >= 45 ? 2 : 1)) : 0
        if victory {
            for s in 0..<3 {
                let isFilled = s < stars
                let starBadge = TacticalIconFactory.make(.starBadge(filled: isFilled), size: 24, color: GamePalette.solarGold)
                starBadge.position = CGPoint(x: CGFloat(s - 1) * 34.0, y: 82)
                card.addChild(starBadge)
            }
        } else {
            let sub = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            sub.text = "REACHED WAVE \(currentWave) / \(totalWaves)"
            sub.fontSize = 18
            sub.fontColor = GamePalette.cyanElectric
            sub.position = CGPoint(x: 0, y: 78)
            card.addChild(sub)
        }

        let criteriaLines: [(text: String, met: Bool)] = [
            ("1-STAR  | Complete All 15 Waves", victory),
            ("2-STAR  | Core Integrity ≥ 45% (Yours: \(hpPercent)%)", victory && hpPercent >= 45),
            ("3-STAR  | Core Integrity ≥ 80% (Yours: \(hpPercent)%)", victory && hpPercent >= 80)
        ]

        let leftX = -(size.width - 44) * 0.5 + 24
        for (idx, item) in criteriaLines.enumerated() {
            let rowY = 34.0 - CGFloat(idx) * 22.0
            let statusBox = SKShapeNode(rectOf: CGSize(width: 14, height: 14), cornerRadius: 3)
            statusBox.position = CGPoint(x: leftX + 7, y: rowY + 4)
            statusBox.fillColor = item.met ? GamePalette.emeraldPassive.withAlphaComponent(0.22) : .clear
            statusBox.strokeColor = item.met ? GamePalette.emeraldPassive : SKColor(white: 0.45, alpha: 1.0)
            statusBox.lineWidth = 1.2
            card.addChild(statusBox)

            if item.met {
                let check = TacticalIconFactory.make(.checkMark, size: 10, color: GamePalette.emeraldPassive)
                statusBox.addChild(check)
            }

            let line = SKLabelNode(fontNamed: "Menlo-Bold")
            line.text = item.text
            line.fontSize = 10.2
            line.fontColor = item.met ? GamePalette.emeraldPassive : SKColor(white: 0.62, alpha: 1.0)
            line.horizontalAlignmentMode = .left
            line.position = CGPoint(x: leftX + 22, y: rowY)
            card.addChild(line)
        }

        let statLine = SKLabelNode(fontNamed: "Menlo-Bold")
        statLine.text = "SCORE: \(score)  |  SLAIN: \(defeatCount)  |  +\(earnedShards) SHARDS"
        statLine.fontSize = 10.5
        statLine.fontColor = .white
        statLine.position = CGPoint(x: 0, y: -56)
        card.addChild(statLine)

        let tapHint = SKLabelNode(fontNamed: "Menlo-Bold")
        tapHint.text = "[ TAP ANYWHERE TO RETURN TO BASE ]"
        tapHint.fontSize = 11.5
        tapHint.fontColor = GamePalette.cyanElectric
        tapHint.position = CGPoint(x: 0, y: -128)
        card.addChild(tapHint)

        endSummaryOverlay = container
        addChild(container)
    }

    private func spawnFloatingTag(_ text: String, at pos: CGPoint, color: SKColor) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = text
        label.fontSize = 11
        label.fontColor = color
        label.position = pos
        label.zPosition = 60
        addChild(label)

        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 24, duration: 0.55),
                SKAction.fadeOut(withDuration: 0.55)
            ]),
            SKAction.removeFromParent()
        ]))
    }
}
