import SpriteKit

final class ProjectileNode: SKNode {
    var velocity: CGVector
    var damage: CGFloat
    var fromPlayer: Bool
    var isLaserPierce: Bool
    var remainingPierces: Int
    var remainingRicochets: Int
    var lifeTimer: TimeInterval = 2.4

    // Proyektil musuh memiliki HP kecil sehingga bisa ditembak hancur di udara
    var projectileHP: CGFloat = 12.0
    var collisionRadius: CGFloat

    private let bulletShape: SKShapeNode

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

        bulletShape = SKShapeNode(circleOfRadius: radius)
        bulletShape.fillColor = fromPlayer ? .white : color.withAlphaComponent(0.85)
        bulletShape.strokeColor = fromPlayer ? color : .white
        bulletShape.lineWidth = fromPlayer ? 2.5 : 2.0
        bulletShape.glowWidth = fromPlayer ? 3.0 : 4.0

        super.init()
        self.position = position
        addChild(bulletShape)

        if !fromPlayer {
            // Cincin target luar pada peluru musuh agar mudah terlihat & di-tap
            let outerRing = SKShapeNode(circleOfRadius: radius + 4.0)
            outerRing.strokeColor = color.withAlphaComponent(0.55)
            outerRing.lineWidth = 1.2
            outerRing.fillColor = .clear
            addChild(outerRing)
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func deflectToward(_ targetPos: CGPoint) {
        fromPlayer = true
        damage *= 2.5
        lifeTimer = 2.5
        bulletShape.strokeColor = GamePalette.solarGold
        bulletShape.fillColor = GamePalette.cyanElectric

        let currentSpeed = hypot(velocity.dx, velocity.dy) * 1.85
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
    }
}
