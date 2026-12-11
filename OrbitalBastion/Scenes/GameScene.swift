import SpriteKit
import UIKit

final class GameScene: SKScene {
    private var orbitalRing: OrbitalRingNode!
    private var keeper: KeeperNode!

    private var enemies: [EnemyNode] = []
    private var projectiles: [ProjectileNode] = []

    // Game State
    private var coreHP: Int = 100
    private let maxCoreHP: Int = 100
    private var currentWave: Int = 1
    private let totalWaves: Int = 5
    private var playerLevel: Int = 1
    private var currentEXP: Int = 0
    private var expToNextLevel: Int = 95
    private var pulseCharge: CGFloat = 100.0

    // Roguelike Build Stats (Modified by 12 Level-Up Cards)
    private var keeperShotCount: Int = 1
    private var keeperRicochetCount: Int = 0
    private var keeperPierceCount: Int = 0
    private var keeperCooldownInterval: TimeInterval = 0.50
    private var vampiricHealPerLevel: Int = 0

    // Level-Up Draft State
    private var levelUpOverlay: LevelUpOverlayNode?
    private var pendingLevelUps: Int = 0
    private var isDraftPaused: Bool { levelUpOverlay != nil }

    // Combat Timers
    private var keeperFireTimer: TimeInterval = 0.0
    private var waveSpawnTimer: TimeInterval = 0.0
    private var enemiesRemainingToSpawn: Int = 12
    private var waveClearDelayTimer: TimeInterval = 0.0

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
    private var lastFrameTime: TimeInterval = 0.0

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian
        arenaCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.50)

        buildArenaBackdrop()
        buildCoreAndRing()
        buildHUD()
        buildBottomGestureGuide()
        setupWave(1)
    }

    private func buildArenaBackdrop() {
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
        // Ensure clean clearance below Dynamic Island on modern iPhones
        let safeTop = max(view?.safeAreaInsets.top ?? 58.0, 58.0)
        let hudY = size.height - safeTop - 26.0

        let hudBg = SKShapeNode(rectOf: CGSize(width: size.width - 28, height: 48), cornerRadius: 12)
        hudBg.position = CGPoint(x: size.width * 0.5, y: hudY)
        hudBg.fillColor = SKColor.black.withAlphaComponent(0.65)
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
        expFillBar.xScale = 0.05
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

    // MARK: - Wave Setup & Spawning
    private func setupWave(_ wave: Int) {
        currentWave = wave
        waveLabel.text = String(format: "WAVE %02d / %02d", currentWave, totalWaves)
        enemiesRemainingToSpawn = (wave == 5) ? 10 : (10 + wave * 3)
        waveSpawnTimer = 0.8

        if wave == 5 {
            spawnEnemy(type: .boss)
        }
    }

    private func spawnEnemy(type: EnemyType) {
        let angle = CGFloat.random(in: 0..<(2 * .pi))
        let spawnRadius = max(size.width, size.height) * 0.56
        let enemy = EnemyNode(type: type, waveScale: 1.0 + CGFloat(currentWave - 1) * 0.18)
        enemy.position = CGPoint(
            x: arenaCenter.x + cos(angle) * spawnRadius,
            y: arenaCenter.y + sin(angle) * spawnRadius
        )
        enemy.zPosition = 15
        enemies.append(enemy)
        addChild(enemy)
    }

    // MARK: - Touch Controls
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        // Handle Level-Up Card Draft Selection first
        if let overlay = levelUpOverlay {
            if overlay.handleTap(at: location) {
                lightHaptic.impactOccurred()
            }
            return
        }

        if pulseButton.contains(location) && pulseCharge >= 100.0 {
            triggerOverdrivePulse()
            return
        }

        isDraggingRing = true
        orbitalRing.angularVelocity = 0.0
        previousTouchAngle = atan2(location.y - arenaCenter.y, location.x - arenaCenter.x)
        lastTouchTimestamp = touch.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isDraftPaused, isDraggingRing, let touch = touches.first else { return }
        let location = touch.location(in: self)
        let currentAngle = atan2(location.y - arenaCenter.y, location.x - arenaCenter.x)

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

    private func triggerOverdrivePulse() {
        pulseCharge = 0.0
        keeper.triggerPulseVFX()
        heavyHaptic.impactOccurred()

        pulseButton.strokeColor = GamePalette.ringMetal
        pulseLabel.text = "CHARGING PULSE..."
        pulseLabel.fontColor = .gray

        for enemy in enemies where !enemy.isDead {
            let dx = enemy.position.x - arenaCenter.x
            let dy = enemy.position.y - arenaCenter.y
            let dist = hypot(dx, dy)
            if dist < 240.0 && dist > 1.0 {
                enemy.position.x += (dx / dist) * 75.0
                enemy.position.y += (dy / dist) * 75.0
                enemy.applyChill(duration: 2.0)
                _ = enemy.takeDamage(35, allowShatter: true)
            }
        }
    }

    private func triggerFrostNovaRing() {
        let nova = SKShapeNode(circleOfRadius: orbitalRing.ringRadius)
        nova.position = arenaCenter
        nova.strokeColor = GamePalette.frostIce
        nova.lineWidth = 4.0
        nova.glowWidth = 4.0
        nova.fillColor = GamePalette.frostIce.withAlphaComponent(0.12)
        nova.zPosition = 18
        addChild(nova)

        nova.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 2.1, duration: 0.30), SKAction.fadeOut(withDuration: 0.30)]),
            SKAction.removeFromParent()
        ]))

        for enemy in enemies where !enemy.isDead {
            let dist = hypot(enemy.position.x - arenaCenter.x, enemy.position.y - arenaCenter.y)
            if dist <= 240.0 {
                enemy.applyChill(duration: 2.6)
                _ = enemy.takeDamage(14, allowShatter: false)
            }
        }
        spawnFloatingTag("FROST NOVA!", at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 135), color: GamePalette.frostIce)
    }

    // MARK: - Roguelike Level-Up Card Draft
    private func presentNextLevelUpDraft() {
        guard levelUpOverlay == nil, pendingLevelUps > 0 else { return }
        pendingLevelUps -= 1
        isDraggingRing = false

        let choices = Array(UpgradeCatalog.allCards.shuffled().prefix(3))
        let overlay = LevelUpOverlayNode(sceneSize: size, level: playerLevel, cards: choices)
        overlay.onSelectCard = { [weak self] chosen in
            self?.applyUpgradeCard(chosen)
            self?.levelUpOverlay?.removeFromParent()
            self?.levelUpOverlay = nil
            self?.lastFrameTime = 0
            if (self?.pendingLevelUps ?? 0) > 0 {
                self?.presentNextLevelUpDraft()
            }
        }
        levelUpOverlay = overlay
        addChild(overlay)
    }

    private func applyUpgradeCard(_ card: UpgradeCard) {
        switch card.id {
        case "add_laser":
            orbitalRing.mountOrUpgrade(.goldenLaser)
        case "add_frost":
            orbitalRing.mountOrUpgrade(.cyanFrost)
        case "add_gatling":
            orbitalRing.mountOrUpgrade(.rapidGatling)
        case "turret_overclock":
            orbitalRing.fireRateMultiplier += 0.25
        case "keeper_triple":
            keeperShotCount = min(5, keeperShotCount + 2)
        case "keeper_ricochet":
            keeperRicochetCount += 1
        case "keeper_pierce":
            keeperPierceCount += 2
        case "keeper_haste":
            keeperCooldownInterval = max(0.18, keeperCooldownInterval * 0.65)
        case "frost_nova_spin":
            orbitalRing.hasFrostNovaSpin = true
        case "wide_shield":
            orbitalRing.expandShieldArc(multiplier: 1.40)
        case "orbit_blades":
            orbitalRing.enableOrbitBlades()
        case "vampiric_core":
            vampiricHealPerLevel += 5
            coreHP = min(maxCoreHP, coreHP + 20)
            hpLabel.text = "♥ \(coreHP)%"
        default:
            break
        }
        spawnFloatingTag(card.title, at: CGPoint(x: arenaCenter.x, y: arenaCenter.y + 70), color: card.accentColor)
    }

    // MARK: - Main Update Loop
    override func update(_ currentTime: TimeInterval) {
        if isDraftPaused {
            lastFrameTime = currentTime
            return
        }

        let dt = lastFrameTime == 0 ? (1.0 / 60.0) : min(0.05, currentTime - lastFrameTime)
        lastFrameTime = currentTime

        if !isDraggingRing {
            if orbitalRing.updateInertiaAndBlades(dt: dt) {
                triggerFrostNovaRing()
            }
        } else if orbitalRing.hasOrbitBlades {
            _ = orbitalRing.updateInertiaAndBlades(dt: 0)
        }

        if pulseCharge < 100.0 {
            pulseCharge = min(100.0, pulseCharge + 10.0 * CGFloat(dt))
            if pulseCharge >= 100.0 {
                pulseButton.strokeColor = GamePalette.cyanElectric
                pulseLabel.text = "OVERDRIVE PULSE READY"
                pulseLabel.fontColor = GamePalette.cyanElectric
            }
        }

        updateWaveSpawner(dt: dt)
        updateKeeperCombat(dt: dt)
        updateRingTurretsCombat(dt: dt)
        updateOrbitBladesCombat(dt: dt)
        updateProjectiles(dt: dt)
        updateEnemies(dt: dt)
        cleanupDeadEntities()
    }

    private func updateWaveSpawner(dt: TimeInterval) {
        if enemiesRemainingToSpawn > 0 {
            waveSpawnTimer -= dt
            if waveSpawnTimer <= 0 {
                enemiesRemainingToSpawn -= 1
                waveSpawnTimer = max(0.65, 1.55 - Double(currentWave) * 0.15)

                let roll = Int.random(in: 1...100)
                if currentWave >= 3 && roll <= 22 {
                    spawnEnemy(type: .golem)
                } else if currentWave >= 2 && roll <= 48 {
                    spawnEnemy(type: .sniper)
                } else {
                    spawnEnemy(type: .swarmer)
                }
            }
        } else if enemies.isEmpty {
            waveClearDelayTimer += dt
            if waveClearDelayTimer >= 1.5 {
                waveClearDelayTimer = 0.0
                let nextWave = (currentWave < totalWaves) ? currentWave + 1 : 1
                setupWave(nextWave)
            }
        }
    }

    private func updateKeeperCombat(dt: TimeInterval) {
        keeperFireTimer -= dt
        guard let nearest = enemies.min(by: {
            hypot($0.position.x - arenaCenter.x, $0.position.y - arenaCenter.y) <
            hypot($1.position.x - arenaCenter.x, $1.position.y - arenaCenter.y)
        }) else { return }

        keeper.aimToward(nearest.position)

        if keeperFireTimer <= 0 {
            keeperFireTimer = keeperCooldownInterval
            let origin = keeper.keeperWorldPosition()
            let baseAngle = atan2(nearest.position.y - origin.y, nearest.position.x - origin.x)
            let speed: CGFloat = 460.0
            let spreadStep: CGFloat = 0.18

            for i in 0..<keeperShotCount {
                let offsetIndex = CGFloat(i) - CGFloat(keeperShotCount - 1) * 0.5
                let angle = baseAngle + offsetIndex * spreadStep
                let bolt = ProjectileNode(
                    position: origin,
                    velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                    damage: 16,
                    fromPlayer: true,
                    color: GamePalette.cyanElectric,
                    radius: 4.5,
                    pierceCount: keeperPierceCount,
                    ricochetCount: keeperRicochetCount
                )
                bolt.zPosition = 20
                projectiles.append(bolt)
                addChild(bolt)
            }
        }
    }

    private func updateRingTurretsCombat(dt: TimeInterval) {
        for i in orbitalRing.sockets.indices {
            guard let type = orbitalRing.sockets[i].attachment, type != .deflectorShield else { continue }
            guard orbitalRing.tickSocketCooldown(at: i, dt: dt) else { continue }

            let muzzlePos = orbitalRing.socketWorldPosition(i)
            let fireAngle = orbitalRing.worldAngleForSocket(i)
            let tierMultiplier = 1.0 + CGFloat(orbitalRing.sockets[i].tier - 1) * 0.30

            switch type {
            case .rapidGatling:
                let speed: CGFloat = 540.0
                let proj = ProjectileNode(
                    position: muzzlePos,
                    velocity: CGVector(dx: cos(fireAngle) * speed, dy: sin(fireAngle) * speed),
                    damage: 14 * tierMultiplier,
                    fromPlayer: true,
                    color: .orange,
                    radius: 4.0
                )
                proj.zPosition = 20
                projectiles.append(proj)
                addChild(proj)

            case .goldenLaser:
                firePiercingLaserBeam(from: muzzlePos, angle: fireAngle, damage: 44 * tierMultiplier)

            case .cyanFrost:
                fireFrostConePulse(from: muzzlePos, angle: fireAngle, damage: 12 * tierMultiplier)

            case .deflectorShield:
                break
            }
        }
    }

    private func updateOrbitBladesCombat(dt: TimeInterval) {
        let bladePositions = orbitalRing.orbitBladeWorldPositions()
        guard !bladePositions.isEmpty else { return }

        for bladePos in bladePositions {
            for enemy in enemies where !enemy.isDead {
                if hypot(bladePos.x - enemy.position.x, bladePos.y - enemy.position.y) <= enemy.collisionRadius + 14.0 {
                    _ = enemy.takeDamage(65.0 * CGFloat(dt), allowShatter: true)
                }
            }
        }
    }

    private func firePiercingLaserBeam(from origin: CGPoint, angle: CGFloat, damage: CGFloat) {
        let range: CGFloat = 290.0
        let endPoint = CGPoint(x: origin.x + cos(angle) * range, y: origin.y + sin(angle) * range)

        let path = CGMutablePath()
        path.move(to: origin)
        path.addLine(to: endPoint)
        let beam = SKShapeNode(path: path)
        beam.strokeColor = GamePalette.solarGold
        beam.lineWidth = 4.5
        beam.glowWidth = 5.0
        beam.zPosition = 25
        addChild(beam)
        beam.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.14), SKAction.removeFromParent()]))

        let dirX = cos(angle)
        let dirY = sin(angle)
        for enemy in enemies where !enemy.isDead {
            let toEnemyX = enemy.position.x - origin.x
            let toEnemyY = enemy.position.y - origin.y
            let along = toEnemyX * dirX + toEnemyY * dirY
            if along >= 0 && along <= range {
                let perp = abs(toEnemyX * (-dirY) + toEnemyY * dirX)
                if perp <= enemy.collisionRadius + 10.0 {
                    let result = enemy.takeDamage(damage, allowShatter: true)
                    if result.shattered {
                        spawnFloatingTag("SHATTER CRIT!", at: enemy.position, color: GamePalette.solarGold)
                    }
                }
            }
        }
    }

    private func fireFrostConePulse(from origin: CGPoint, angle: CGFloat, damage: CGFloat) {
        let coneRange: CGFloat = 165.0
        let halfConeAngle: CGFloat = 0.42

        let wave = SKShapeNode(circleOfRadius: 10)
        wave.position = origin
        wave.strokeColor = GamePalette.frostIce
        wave.fillColor = GamePalette.frostIce.withAlphaComponent(0.18)
        wave.zPosition = 22
        addChild(wave)
        wave.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 4.5, duration: 0.22), SKAction.fadeOut(withDuration: 0.22)]),
            SKAction.removeFromParent()
        ]))

        for enemy in enemies where !enemy.isDead {
            let dx = enemy.position.x - origin.x
            let dy = enemy.position.y - origin.y
            let dist = hypot(dx, dy)
            if dist <= coneRange + enemy.collisionRadius {
                let enemyAngle = atan2(dy, dx)
                let diff = atan2(sin(enemyAngle - angle), cos(enemyAngle - angle))
                if abs(diff) <= halfConeAngle {
                    enemy.applyChill(duration: 2.8)
                    _ = enemy.takeDamage(damage, allowShatter: false)
                }
            }
        }
    }

    private func updateProjectiles(dt: TimeInterval) {
        for proj in projectiles where proj.lifeTimer > 0 {
            proj.update(dt: dt)

            if proj.fromPlayer {
                for enemy in enemies where !enemy.isDead {
                    if hypot(proj.position.x - enemy.position.x, proj.position.y - enemy.position.y) <= enemy.collisionRadius + 6.0 {
                        let result = enemy.takeDamage(proj.damage, allowShatter: true)
                        if result.shattered {
                            spawnFloatingTag("SHATTER!", at: enemy.position, color: GamePalette.frostIce)
                        }
                        if proj.remainingRicochets > 0,
                           let nextTarget = enemies.first(where: { !$0.isDead && $0 !== enemy && hypot($0.position.x - enemy.position.x, $0.position.y - enemy.position.y) < 180.0 }) {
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
                if distFromCenter <= orbitalRing.ringRadius + 24.0 && distFromCenter >= orbitalRing.ringRadius - 12.0 {
                    let incomingAngle = atan2(proj.position.y - arenaCenter.y, proj.position.x - arenaCenter.x)
                    if orbitalRing.isAngleProtectedByShield(incomingAngle) {
                        let targetPos = enemies.first(where: { !$0.isDead })?.position ?? CGPoint(
                            x: arenaCenter.x + cos(incomingAngle) * 400,
                            y: arenaCenter.y + sin(incomingAngle) * 400
                        )
                        proj.deflectToward(targetPos)
                        pulseCharge = min(100.0, pulseCharge + 22.0)
                        lightHaptic.impactOccurred()
                        spawnFloatingTag("PARRY!", at: proj.position, color: GamePalette.cyanElectric)
                    }
                } else if distFromCenter <= 34.0 {
                    applyCoreDamage(10)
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
                if enemy.shootCooldown <= 0 {
                    enemy.shootCooldown = 2.6
                    let angle = atan2(arenaCenter.y - enemy.position.y, arenaCenter.x - enemy.position.x)
                    let speed: CGFloat = 230.0
                    let shot = ProjectileNode(
                        position: enemy.position,
                        velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                        damage: 12,
                        fromPlayer: false,
                        color: GamePalette.crimsonAlert,
                        radius: 5.5
                    )
                    shot.zPosition = 20
                    projectiles.append(shot)
                    addChild(shot)
                }
            }

            let distFromCenter = hypot(enemy.position.x - arenaCenter.x, enemy.position.y - arenaCenter.y)
            if distFromCenter <= orbitalRing.ringRadius + enemy.collisionRadius {
                let approachAngle = atan2(enemy.position.y - arenaCenter.y, enemy.position.x - arenaCenter.x)
                if orbitalRing.isAngleProtectedByShield(approachAngle) && enemy.type != .boss {
                    enemy.position.x += cos(approachAngle) * 65.0
                    enemy.position.y += sin(approachAngle) * 65.0
                    _ = enemy.takeDamage(12, allowShatter: true)
                    lightHaptic.impactOccurred()
                    spawnFloatingTag("BLOCKED", at: enemy.position, color: GamePalette.cyanElectric)
                } else if distFromCenter <= 42.0 {
                    applyCoreDamage(enemy.coreDamage)
                    enemy.currentHP = 0
                }
            }
        }
    }

    private func cleanupDeadEntities() {
        for enemy in enemies where enemy.isDead {
            if enemy.parent != nil {
                gainEXP(enemy.expReward)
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
        currentEXP += amount
        var leveledUp = false
        while currentEXP >= expToNextLevel {
            currentEXP -= expToNextLevel
            playerLevel += 1
            pendingLevelUps += 1
            leveledUp = true
            expToNextLevel = Int(Double(expToNextLevel) * 1.25)
            levelLabel.text = "LVL \(playerLevel)"

            if vampiricHealPerLevel > 0 {
                coreHP = min(maxCoreHP, coreHP + vampiricHealPerLevel)
                hpLabel.text = "♥ \(coreHP)%"
            }
        }
        expFillBar.xScale = max(0.05, CGFloat(currentEXP) / CGFloat(expToNextLevel))

        if leveledUp {
            presentNextLevelUpDraft()
        }
    }

    private func applyCoreDamage(_ dmg: Int) {
        coreHP = max(0, coreHP - dmg)
        hpLabel.text = "♥ \(coreHP)%"
        heavyHaptic.impactOccurred()

        if coreHP <= 0 {
            coreHP = maxCoreHP
            hpLabel.text = "♥ 100%"
            for e in enemies { e.removeFromParent() }
            enemies.removeAll()
            setupWave(1)
        }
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
