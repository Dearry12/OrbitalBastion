import SpriteKit

final class EnemyNode: SKNode {
    let type: EnemyType
    var maxHP: CGFloat
    var currentHP: CGFloat
    var moveSpeed: CGFloat
    let collisionRadius: CGFloat
    let expReward: Int
    let coreDamage: Int

    var chillTimer: TimeInterval = 0.0
    var shootCooldown: TimeInterval = 2.4
    var isDead: Bool { currentHP <= 0 }

    private let visualNode: SKNode
    private let hpBarFill: SKShapeNode
    private let chillOverlay: SKShapeNode

    init(type: EnemyType, waveScale: CGFloat = 1.0) {
        self.type = type

        switch type {
        case .swarmer:
            maxHP = 36 * waveScale
            moveSpeed = 58.0
            collisionRadius = 14.0
            expReward = 22
            coreDamage = 8
        case .golem:
            maxHP = 150 * waveScale
            moveSpeed = 28.0
            collisionRadius = 22.0
            expReward = 55
            coreDamage = 18
        case .sniper:
            maxHP = 65 * waveScale
            moveSpeed = 34.0
            collisionRadius = 16.0
            expReward = 38
            coreDamage = 12
        case .boss:
            maxHP = 950 * waveScale
            moveSpeed = 19.0
            collisionRadius = 34.0
            expReward = 250
            coreDamage = 40
        }
        currentHP = maxHP

        let assetName: SpriteAssetName
        let spriteSize: CGSize
        switch type {
        case .swarmer: assetName = .enemySwarmer; spriteSize = CGSize(width: 32, height: 32)
        case .golem:   assetName = .enemyGolem;   spriteSize = CGSize(width: 48, height: 48)
        case .sniper:  assetName = .enemySniper;  spriteSize = CGSize(width: 36, height: 36)
        case .boss:    assetName = .enemyBoss;    spriteSize = CGSize(width: 74, height: 74)
        }

        if let sprite = SpriteFactory.makeSprite(assetName, targetSize: spriteSize) {
            visualNode = sprite
        } else {
            let shape = SKShapeNode(circleOfRadius: collisionRadius)
            switch type {
            case .swarmer:
                shape.fillColor = GamePalette.voidPurple
                shape.strokeColor = .white
            case .golem:
                shape.fillColor = GamePalette.crimsonAlert
                shape.strokeColor = GamePalette.solarGold
            case .sniper:
                shape.fillColor = SKColor(red: 0.15, green: 0.65, blue: 0.85, alpha: 1.0)
                shape.strokeColor = GamePalette.crimsonAlert
            case .boss:
                shape.fillColor = SKColor(red: 0.22, green: 0.08, blue: 0.35, alpha: 1.0)
                shape.strokeColor = GamePalette.voidPurple
                shape.glowWidth = 5.0
            }
            shape.lineWidth = 2.0
            visualNode = shape
        }

        chillOverlay = SKShapeNode(circleOfRadius: collisionRadius + 3)
        chillOverlay.fillColor = GamePalette.frostIce.withAlphaComponent(0.28)
        chillOverlay.strokeColor = GamePalette.frostIce
        chillOverlay.lineWidth = 1.2
        chillOverlay.isHidden = true

        let barWidth: CGFloat = collisionRadius * 2.0
        hpBarFill = SKShapeNode(rectOf: CGSize(width: barWidth, height: 4), cornerRadius: 2)
        hpBarFill.fillColor = GamePalette.crimsonAlert
        hpBarFill.strokeColor = .clear
        hpBarFill.position = CGPoint(x: 0, y: collisionRadius + 8)

        super.init()

        addChild(visualNode)
        addChild(chillOverlay)
        addChild(hpBarFill)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyChill(duration: TimeInterval = 2.5) {
        chillTimer = max(chillTimer, duration)
        chillOverlay.isHidden = false
    }

    var isChilled: Bool { chillTimer > 0 }

    /// Mengembalikan true jika terjadi Shatter Crit (musuh dalam status Chilled terkena damage besar)
    @discardableResult
    func takeDamage(_ baseDamage: CGFloat, allowShatter: Bool = true) -> (killed: Bool, shattered: Bool) {
        var finalDamage = baseDamage
        var shattered = false

        if allowShatter && isChilled {
            finalDamage *= 1.50 // +50% Shatter Crit!
            shattered = true
        }

        currentHP = max(0, currentHP - finalDamage)
        let ratio = max(0.01, currentHP / maxHP)
        hpBarFill.xScale = ratio

        // Hit Flash
        visualNode.run(SKAction.sequence([
            SKAction.scale(to: 1.18, duration: 0.04),
            SKAction.scale(to: 1.0, duration: 0.06)
        ]))

        return (currentHP <= 0, shattered)
    }

    func updateMovement(dt: TimeInterval, targetCenter: CGPoint) {
        if chillTimer > 0 {
            chillTimer -= dt
            if chillTimer <= 0 {
                chillOverlay.isHidden = true
            }
        }

        let dx = targetCenter.x - position.x
        let dy = targetCenter.y - position.y
        let dist = hypot(dx, dy)
        let angle = atan2(dy, dx)
        visualNode.zRotation = angle

        // Sniper berhenti pada radius 235px untuk menembak; musuh lain terus maju ke pusat
        if type == .sniper && dist <= 235.0 {
            return
        }

        let speedFactor: CGFloat = isChilled ? 0.50 : 1.0
        if dist > 1.0 {
            position.x += (dx / dist) * moveSpeed * speedFactor * CGFloat(dt)
            position.y += (dy / dist) * moveSpeed * speedFactor * CGFloat(dt)
        }
    }
}
