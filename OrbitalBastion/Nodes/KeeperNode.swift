import SpriteKit

final class KeeperNode: SKNode {
    private let coreDiamond: SKShapeNode
    private let keeperBody: SKShapeNode
    private let pulseAura: SKShapeNode

    override init() {
        // Radiant Golden Prisma Core Aura
        pulseAura = SKShapeNode(circleOfRadius: 34)
        pulseAura.fillColor = GamePalette.solarGold.withAlphaComponent(0.12)
        pulseAura.strokeColor = GamePalette.solarGold.withAlphaComponent(0.45)
        pulseAura.lineWidth = 1.5

        // Central Golden Crystal Core
        let diamondPath = CGMutablePath()
        diamondPath.move(to: CGPoint(x: 0, y: 20))
        diamondPath.addLine(to: CGPoint(x: 13, y: 0))
        diamondPath.addLine(to: CGPoint(x: 0, y: -20))
        diamondPath.addLine(to: CGPoint(x: -13, y: 0))
        diamondPath.closeSubpath()

        coreDiamond = SKShapeNode(path: diamondPath)
        coreDiamond.fillColor = GamePalette.solarGold
        coreDiamond.strokeColor = .white
        coreDiamond.lineWidth = 1.5
        coreDiamond.glowWidth = 4.0

        // The Keeper Silhouette
        keeperBody = SKShapeNode(circleOfRadius: 11)
        keeperBody.fillColor = GamePalette.cyanElectric
        keeperBody.strokeColor = .white
        keeperBody.lineWidth = 2.0
        keeperBody.position = CGPoint(x: 0, y: 18)

        super.init()

        addChild(pulseAura)
        addChild(coreDiamond)
        addChild(keeperBody)

        let breathe = SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 1.1),
            SKAction.scale(to: 0.96, duration: 1.1)
        ])
        pulseAura.run(SKAction.repeatForever(breathe))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func aimToward(_ targetPoint: CGPoint) {
        let angle = atan2(targetPoint.y - position.y, targetPoint.x - position.x)
        keeperBody.position = CGPoint(x: cos(angle) * 20.0, y: sin(angle) * 20.0)
    }

    func triggerPulseVFX() {
        let wave = SKShapeNode(circleOfRadius: 24)
        wave.position = .zero
        wave.strokeColor = GamePalette.cyanElectric
        wave.lineWidth = 4.0
        wave.glowWidth = 5.0
        wave.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.15)
        addChild(wave)

        let expand = SKAction.scale(to: 8.5, duration: 0.38)
        expand.timingMode = .easeOut
        let fade = SKAction.fadeOut(withDuration: 0.38)
        wave.run(SKAction.sequence([SKAction.group([expand, fade]), SKAction.removeFromParent()]))
    }
}
