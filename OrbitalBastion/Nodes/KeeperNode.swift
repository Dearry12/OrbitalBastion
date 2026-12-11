import SpriteKit

final class KeeperNode: SKNode {
    private let coreVisual: SKNode
    private let keeperVisual: SKNode
    private let pulseAura: SKShapeNode

    override init() {
        pulseAura = SKShapeNode(circleOfRadius: 34)
        pulseAura.fillColor = GamePalette.solarGold.withAlphaComponent(0.12)
        pulseAura.strokeColor = GamePalette.solarGold.withAlphaComponent(0.45)
        pulseAura.lineWidth = 1.5

        if let customCore = SpriteFactory.makeSprite(.prismaCore, targetSize: CGSize(width: 44, height: 44)) {
            coreVisual = customCore
        } else {
            let diamondPath = CGMutablePath()
            diamondPath.move(to: CGPoint(x: 0, y: 20))
            diamondPath.addLine(to: CGPoint(x: 13, y: 0))
            diamondPath.addLine(to: CGPoint(x: 0, y: -20))
            diamondPath.addLine(to: CGPoint(x: -13, y: 0))
            diamondPath.closeSubpath()

            let diamond = SKShapeNode(path: diamondPath)
            diamond.fillColor = GamePalette.solarGold
            diamond.strokeColor = .white
            diamond.lineWidth = 1.5
            diamond.glowWidth = 4.0
            coreVisual = diamond
        }

        if let customKeeper = SpriteFactory.makeSprite(.keeper, targetSize: CGSize(width: 34, height: 34)) {
            keeperVisual = customKeeper
        } else {
            let body = SKShapeNode(circleOfRadius: 11)
            body.fillColor = GamePalette.cyanElectric
            body.strokeColor = .white
            body.lineWidth = 2.0
            keeperVisual = body
        }
        keeperVisual.position = CGPoint(x: 0, y: 20)

        super.init()

        addChild(pulseAura)
        addChild(coreVisual)
        addChild(keeperVisual)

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
        keeperVisual.position = CGPoint(x: cos(angle) * 20.0, y: sin(angle) * 20.0)
        keeperVisual.zRotation = angle
    }

    func keeperWorldPosition() -> CGPoint {
        return CGPoint(x: position.x + keeperVisual.position.x, y: position.y + keeperVisual.position.y)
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
