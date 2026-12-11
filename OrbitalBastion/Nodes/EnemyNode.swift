import SpriteKit

final class EnemyNode: SKNode {
    let type: EnemyType
    let bossTier: Int // 1 = Wave 5 Mini-Boss, 2 = Wave 10 Elite Boss, 3 = Wave 15 Apex Boss
    var maxHP: CGFloat
    var currentHP: CGFloat
    var moveSpeed: CGFloat
    var collisionRadius: CGFloat
    var coreDamage: Int
    var expReward: Int
    var shootCooldown: TimeInterval = 2.4

    private var chillTimer: TimeInterval = 0.0
    private var strafePhase: CGFloat = CGFloat.random(in: 0...(2 * .pi))
    private let strafeDirection: CGFloat = Bool.random() ? 1.0 : -1.0

    var isChilled: Bool { chillTimer > 0.0 }
    var isDead: Bool { currentHP <= 0.0 }

    private let bodyContainer = SKNode()
    private var spriteNode: SKSpriteNode?
    private var hpBarBg: SKShapeNode?
    private var hpBarFill: SKShapeNode?
    private var chillAura: SKShapeNode?

    init(type: EnemyType, waveScale: CGFloat = 1.0, bossTier: Int = 1) {
        self.type = type
        self.bossTier = bossTier

        switch type {
        case .swarmer:
            self.maxHP = 26.0 * waveScale
            self.moveSpeed = 74.0
            self.collisionRadius = 14.0
            self.coreDamage = 8
            self.expReward = 22

        case .golem:
            self.maxHP = 125.0 * waveScale
            self.moveSpeed = 38.0
            self.collisionRadius = 22.0
            self.coreDamage = 18
            self.expReward = 62

        case .sniper:
            self.maxHP = 54.0 * waveScale
            self.moveSpeed = 56.0
            self.collisionRadius = 16.0
            self.coreDamage = 11
            self.expReward = 44

        case .boss:
            let bossMultiplier: CGFloat = (bossTier == 1) ? 0.65 : (bossTier == 2 ? 1.25 : 1.95)
            self.maxHP = 620.0 * waveScale * bossMultiplier
            self.moveSpeed = 22.0 + CGFloat(bossTier) * 2.5
            self.collisionRadius = 34.0 + CGFloat(bossTier) * 4.0
            self.coreDamage = 30 + bossTier * 10
            self.expReward = 180 * bossTier
        }

        self.currentHP = self.maxHP
        super.init()

        addChild(bodyContainer)
        buildVisual()
        buildHPBar()
        buildChillOverlay()
        startSmoothIdleMotion()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildVisual() {
        switch type {
        case .swarmer:
            if let sprite = SpriteFactory.makeSprite(.enemySwarmer, targetSize: CGSize(width: 34, height: 34)) {
                bodyContainer.addChild(sprite)
                spriteNode = sprite
            } else {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 15, y: 0))
                path.addLine(to: CGPoint(x: -11, y: 11))
                path.addLine(to: CGPoint(x: -6, y: 0))
                path.addLine(to: CGPoint(x: -11, y: -11))
                path.closeSubpath()

                let shape = SKShapeNode(path: path)
                shape.fillColor = GamePalette.voidPurple
                shape.strokeColor = .white
                shape.lineWidth = 1.4
                bodyContainer.addChild(shape)
            }

        case .golem:
            if let sprite = SpriteFactory.makeSprite(.enemyGolem, targetSize: CGSize(width: 50, height: 50)) {
                bodyContainer.addChild(sprite)
                spriteNode = sprite
            } else {
                let hex = SKShapeNode(rectOf: CGSize(width: 36, height: 36), cornerRadius: 8)
                hex.fillColor = GamePalette.crimsonAlert
                hex.strokeColor = .white
                hex.lineWidth = 2.0
                bodyContainer.addChild(hex)

                let core = SKShapeNode(circleOfRadius: 7)
                core.fillColor = GamePalette.solarGold
                core.strokeColor = .clear
                bodyContainer.addChild(core)
            }

        case .sniper:
            if let sprite = SpriteFactory.makeSprite(.enemySniper, targetSize: CGSize(width: 38, height: 38)) {
                bodyContainer.addChild(sprite)
                spriteNode = sprite
            } else {
                let diamond = CGMutablePath()
                diamond.move(to: CGPoint(x: 18, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: 12))
                diamond.addLine(to: CGPoint(x: -15, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: -12))
                diamond.closeSubpath()

                let shape = SKShapeNode(path: diamond)
                shape.fillColor = GamePalette.cyanElectric
                shape.strokeColor = GamePalette.crimsonAlert
                shape.lineWidth = 1.8
                bodyContainer.addChild(shape)
            }

        case .boss:
            let bossSize = CGFloat(74 + bossTier * 10)
            if let sprite = SpriteFactory.makeSprite(.enemyBoss, targetSize: CGSize(width: bossSize, height: bossSize)) {
                if bossTier == 2 {
                    sprite.color = GamePalette.cyanElectric
                    sprite.colorBlendFactor = 0.25
                } else if bossTier >= 3 {
                    sprite.color = GamePalette.crimsonAlert
                    sprite.colorBlendFactor = 0.30
                }
                bodyContainer.addChild(sprite)
                spriteNode = sprite
            } else {
                let outer = SKShapeNode(circleOfRadius: collisionRadius)
                outer.fillColor = GamePalette.voidPurple
                outer.strokeColor = bossTier >= 3 ? GamePalette.crimsonAlert : GamePalette.solarGold
                outer.lineWidth = 3.2
                outer.glowWidth = 5.0
                bodyContainer.addChild(outer)

                let inner = SKShapeNode(circleOfRadius: collisionRadius * 0.45)
                inner.fillColor = GamePalette.crimsonAlert
                inner.strokeColor = .white
                inner.lineWidth = 2.0
                bodyContainer.addChild(inner)
            }
        }
    }

    private func startSmoothIdleMotion() {
        let breatheUp = SKAction.scale(to: 1.06, duration: 0.65)
        breatheUp.timingMode = .easeInEaseOut
        let breatheDown = SKAction.scale(to: 0.96, duration: 0.65)
        breatheDown.timingMode = .easeInEaseOut
        bodyContainer.run(SKAction.repeatForever(SKAction.sequence([breatheUp, breatheDown])))
    }

    private func buildHPBar() {
        let barWidth: CGFloat = (type == .boss) ? 78.0 : (type == .golem ? 36.0 : 26.0)
        let barHeight: CGFloat = (type == .boss) ? 6.5 : 4.0
        let yOffset = collisionRadius + 10.0

        let bg = SKShapeNode(rectOf: CGSize(width: barWidth, height: barHeight), cornerRadius: 2)
        bg.position = CGPoint(x: 0, y: yOffset)
        bg.fillColor = SKColor.black.withAlphaComponent(0.75)
        bg.strokeColor = SKColor.white.withAlphaComponent(0.25)
        bg.lineWidth = 0.8
        bg.isHidden = (type == .swarmer)
        addChild(bg)
        hpBarBg = bg

        let fill = SKShapeNode(rectOf: CGSize(width: barWidth, height: barHeight), cornerRadius: 2)
        fill.position = bg.position
        fill.fillColor = (type == .boss) ? GamePalette.solarGold : GamePalette.crimsonAlert
        fill.strokeColor = .clear
        fill.isHidden = (type == .swarmer)
        addChild(fill)
        hpBarFill = fill
    }

    private func buildChillOverlay() {
        let aura = SKShapeNode(circleOfRadius: collisionRadius + 4.0)
        aura.strokeColor = GamePalette.frostIce
        aura.fillColor = GamePalette.frostIce.withAlphaComponent(0.22)
        aura.lineWidth = 1.6
        aura.isHidden = true
        addChild(aura)
        chillAura = aura
    }

    func applyChill(duration: TimeInterval) {
        chillTimer = max(chillTimer, duration)
        chillAura?.isHidden = false
    }

    @discardableResult
    func takeDamage(_ amount: CGFloat, allowShatter: Bool) -> (killed: Bool, shattered: Bool) {
        guard !isDead else { return (false, false) }

        var finalDamage = amount
        var didShatter = false

        if allowShatter && isChilled {
            finalDamage *= 1.40
            didShatter = true
        }

        currentHP = max(0, currentHP - finalDamage)
        updateHPBarVisual()
        flashHitFeedback()

        if type != .boss {
            let pushAngle = bodyContainer.zRotation + .pi
            let pushDist: CGFloat = (type == .golem) ? 2.2 : 5.0
            let knock = SKAction.moveBy(x: cos(pushAngle) * pushDist, y: sin(pushAngle) * pushDist, duration: 0.08)
            knock.timingMode = .easeOut
            run(knock)
        }

        return (isDead, didShatter)
    }

    private func updateHPBarVisual() {
        hpBarBg?.isHidden = false
        hpBarFill?.isHidden = false
        let ratio = max(0.02, currentHP / maxHP)
        hpBarFill?.run(SKAction.scaleX(to: ratio, duration: 0.08))
    }

    private func flashHitFeedback() {
        bodyContainer.removeAction(forKey: "hitFlash")
        let expand = SKAction.scale(to: 1.16, duration: 0.04)
        expand.timingMode = .easeOut
        let settle = SKAction.scale(to: 1.0, duration: 0.07)
        settle.timingMode = .easeInEaseOut
        bodyContainer.run(SKAction.sequence([expand, settle]), withKey: "hitFlash")

        if let sprite = spriteNode {
            sprite.removeAction(forKey: "whiteFlash")
            sprite.color = .white
            let flashOn = SKAction.colorize(with: .white, colorBlendFactor: 0.78, duration: 0.03)
            let flashOff = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.08)
            sprite.run(SKAction.sequence([flashOn, flashOff]), withKey: "whiteFlash")
        }
    }

    func updateMovement(dt: TimeInterval, targetCenter: CGPoint) {
        if chillTimer > 0 {
            chillTimer = max(0, chillTimer - dt)
            if chillTimer == 0 {
                chillAura?.isHidden = true
            }
        }

        let dx = targetCenter.x - position.x
        let dy = targetCenter.y - position.y
        let dist = hypot(dx, dy)
        guard dist > 1.0 else { return }

        let targetAngle = atan2(dy, dx)
        let angleDiff = atan2(sin(targetAngle - bodyContainer.zRotation), cos(targetAngle - bodyContainer.zRotation))
        bodyContainer.zRotation += angleDiff * min(1.0, CGFloat(dt) * 10.0)

        let speedMultiplier: CGFloat = isChilled ? 0.52 : 1.0

        // Tactical AI per Enemy Class
        if type == .sniper {
            strafePhase += CGFloat(dt) * 1.4
            let tangentAngle = targetAngle + (.pi * 0.5 * strafeDirection)
            let strafeStep = (moveSpeed * 0.42) * speedMultiplier * CGFloat(dt)
            position.x += cos(tangentAngle) * strafeStep
            position.y += sin(tangentAngle) * strafeStep

            if dist > 265.0 {
                let step = moveSpeed * speedMultiplier * CGFloat(dt)
                position.x += cos(targetAngle) * step
                position.y += sin(targetAngle) * step
            } else if dist < 215.0 {
                let step = (moveSpeed * 0.65) * speedMultiplier * CGFloat(dt)
                position.x -= cos(targetAngle) * step
                position.y -= sin(targetAngle) * step
            }
            return
        }

        if type == .swarmer && dist > 155.0 {
            strafePhase += CGFloat(dt) * 3.6
            let weaveAngle = targetAngle + sin(strafePhase) * 0.36
            let step = moveSpeed * speedMultiplier * CGFloat(dt)
            position.x += cos(weaveAngle) * step
            position.y += sin(weaveAngle) * step
            return
        }

        let step = moveSpeed * speedMultiplier * CGFloat(dt)
        position.x += cos(targetAngle) * step
        position.y += sin(targetAngle) * step
    }
}
