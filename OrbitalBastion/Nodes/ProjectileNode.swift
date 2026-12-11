import SpriteKit

final class ProjectileNode: SKNode {
    var velocity: CGVector
    var damage: CGFloat
    var fromPlayer: Bool
    var isLaserPierce: Bool
    var remainingPierces: Int
    var remainingRicochets: Int
    var lifeTimer: TimeInterval = 2.5

    var projectileHP: CGFloat = 12.0
    var collisionRadius: CGFloat

    private let bulletShape: SKShapeNode
    private let trailColor: SKColor
    private var trailSpawnTimer: TimeInterval = 0.0

    init(
        position: CGPoint,
        velocity: CGVector,
        damage: CGFloat,
        fromPlayer: Bool,
        color: SKColor,
        radius: CGFloat = 4.5,
        pierceCount: Int = 0,
        ricochetCount: Int = 0
    ) {
        self.velocity = velocity
        self.damage = damage
        self.fromPlayer = fromPlayer
        self.isLaserPierce = (pierceCount > 0)
        self.remainingPierces = pierceCount
        self.remainingRicochets = ricochetCount
        self.collisionRadius = radius
        self.trailColor = color

        bulletShape = SKShapeNode(circleOfRadius: radius)
        bulletShape.fillColor = fromPlayer ? .white : color.withAlphaComponent(0.90)
        bulletShape.strokeColor = fromPlayer ? color : .white
        bulletShape.lineWidth = fromPlayer ? 2.4 : 2.0
        bulletShape.glowWidth = fromPlayer ? 3.5 : 5.0

        super.init()
        self.position = position
        addChild(bulletShape)

        if !fromPlayer {
            let outerRing = SKShapeNode(circleOfRadius: radius + 4.5)
            outerRing.strokeColor = color.withAlphaComponent(0.65)
            outerRing.lineWidth = 1.4
            outerRing.fillColor = .clear
            outerRing.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.scale(to: 1.25, duration: 0.35),
                SKAction.scale(to: 0.95, duration: 0.35)
            ])))
            addChild(outerRing)
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func deflectToward(_ targetPos: CGPoint) {
        fromPlayer = true
        damage *= 2.5
        lifeTimer = 2.6
        bulletShape.strokeColor = GamePalette.solarGold
        bulletShape.fillColor = GamePalette.cyanElectric

        let currentSpeed = hypot(velocity.dx, velocity.dy) * 1.9
        let angle = atan2(targetPos.y - position.y, targetPos.x - position.x)
        velocity = CGVector(dx: cos(angle) * currentSpeed, dy: sin(angle) * currentSpeed)
    }

    func bounceToward(_ targetPos: CGPoint) {
        let speed = hypot(velocity.dx, velocity.dy)
        let angle = atan2(targetPos.y - position.y, targetPos.x - position.x)
        velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }

    func update(dt: TimeInterval) {
        lifeTimer -= dt
        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)

        // Smooth fading plasma trail
        trailSpawnTimer += dt
        let interval: TimeInterval = fromPlayer ? 0.022 : 0.035
        if trailSpawnTimer >= interval, let parentNode = parent {
            trailSpawnTimer = 0.0
            let ghost = SKShapeNode(circleOfRadius: collisionRadius * 0.72)
            ghost.position = position
            ghost.fillColor = (fromPlayer ? trailColor : GamePalette.crimsonAlert).withAlphaComponent(0.45)
            ghost.strokeColor = .clear
            ghost.zPosition = zPosition - 1
            parentNode.addChild(ghost)

            let shrink = SKAction.scale(to: 0.1, duration: 0.14)
            shrink.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.14)
            ghost.run(SKAction.sequence([SKAction.group([shrink, fade]), SKAction.removeFromParent()]))
        }
    }
}
