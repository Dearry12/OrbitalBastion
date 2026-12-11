import SpriteKit

final class OrbitalRingNode: SKNode {
    let ringRadius: CGFloat
    private(set) var sockets: [RingSocket] = []
    private let socketContainers: [SKNode]

    var angularVelocity: CGFloat = 0.0
    var shieldArcAngle: CGFloat = .pi / 3.0
    var fireRateMultiplier: CGFloat = 1.0
    var turretDamageMultiplier: CGFloat = 1.0
    var turretExtraProjectiles: Int = 0

    // Passive Upgrade States
    var hasFrostNovaSpin: Bool = false
    var accumulatedSpinAngle: CGFloat = 0.0
    var hasOrbitBlades: Bool = false
    private var orbitBladeAngle: CGFloat = 0.0
    private let orbitBladesContainer = SKNode()

    init(radius: CGFloat = 112.0) {
        self.ringRadius = radius
        var containers: [SKNode] = []
        for _ in 0..<6 {
            containers.append(SKNode())
        }
        self.socketContainers = containers
        super.init()

        buildTrackVisuals()
        setupEmptySockets()
        addChild(orbitBladesContainer)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildTrackVisuals() {
        let outerTrack = SKShapeNode(circleOfRadius: ringRadius + 8)
        outerTrack.strokeColor = GamePalette.ringMetal
        outerTrack.lineWidth = 2.0
        outerTrack.fillColor = .clear
        addChild(outerTrack)

        let mainTrack = SKShapeNode(circleOfRadius: ringRadius)
        mainTrack.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.32)
        mainTrack.lineWidth = 5.0
        mainTrack.fillColor = .clear
        addChild(mainTrack)

        let innerTrack = SKShapeNode(circleOfRadius: ringRadius - 8)
        innerTrack.strokeColor = GamePalette.ringMetal
        innerTrack.lineWidth = 1.5
        innerTrack.fillColor = .clear
        addChild(innerTrack)
    }

    /// Mulai game dengan cincin kosong — pemain bebas membangun loadout dari awal
    private func setupEmptySockets() {
        sockets.removeAll()
        for i in 0..<6 {
            let angle = CGFloat(i) * (.pi / 3.0)
            let socket = RingSocket(index: i, localAngle: angle, attachment: nil)
            sockets.append(socket)

            let container = socketContainers[i]
            container.position = CGPoint(x: cos(angle) * ringRadius, y: sin(angle) * ringRadius)
            container.zRotation = angle
            addChild(container)
            rebuildSocketVisual(at: i)
        }
    }

    var hasAnyTurret: Bool {
        sockets.contains { $0.attachment != nil && $0.attachment != .deflectorShield }
    }

    var hasAnyShield: Bool {
        sockets.contains { $0.attachment == .deflectorShield }
    }

    func mountOrUpgrade(_ type: RingAttachmentType) {
        // Prioritaskan mengisi slot kosong terlebih dahulu sampai semua socket terisi, lalu upgrade Tier
        if let emptyIndex = sockets.firstIndex(where: { $0.attachment == nil }) {
            sockets[emptyIndex].attachment = type
            sockets[emptyIndex].tier = 1
            rebuildSocketVisual(at: emptyIndex)
            pulseSocketFeedback(at: emptyIndex)
        } else if let existingIndex = sockets.firstIndex(where: { $0.attachment == type && $0.tier < 3 }) {
            sockets[existingIndex].tier += 1
            rebuildSocketVisual(at: existingIndex)
            pulseSocketFeedback(at: existingIndex)
        } else if let lowestIndex = sockets.indices.min(by: { sockets[$0].tier < sockets[$1].tier }) {
            sockets[lowestIndex].tier += 1
            rebuildSocketVisual(at: lowestIndex)
            pulseSocketFeedback(at: lowestIndex)
        }
    }

    private func pulseSocketFeedback(at index: Int) {
        let container = socketContainers[index]
        container.run(SKAction.sequence([
            SKAction.scale(to: 1.38, duration: 0.12),
            SKAction.scale(to: 1.0, duration: 0.14)
        ]))
    }

    func expandShieldArc(multiplier: CGFloat = 1.40) {
        shieldArcAngle = min(.pi * 0.72, shieldArcAngle * multiplier)
        if !hasAnyShield {
            mountOrUpgrade(.deflectorShield)
            return
        }
        for i in sockets.indices where sockets[i].attachment == .deflectorShield {
            rebuildSocketVisual(at: i)
        }
    }

    func enableOrbitBlades() {
        guard !hasOrbitBlades else { return }
        hasOrbitBlades = true
        orbitBladesContainer.removeAllChildren()

        let orbitR = ringRadius + 34.0
        let guideRing = SKShapeNode(circleOfRadius: orbitR)
        guideRing.strokeColor = GamePalette.crimsonAlert.withAlphaComponent(0.18)
        guideRing.lineWidth = 1.0
        guideRing.fillColor = .clear
        orbitBladesContainer.addChild(guideRing)

        for side in [-1.0, 1.0] {
            let bladeGroup = SKNode()
            bladeGroup.position = CGPoint(x: CGFloat(side) * orbitR, y: 0)

            let bladePath = CGMutablePath()
            bladePath.move(to: CGPoint(x: 0, y: 18))
            bladePath.addQuadCurve(to: CGPoint(x: 0, y: -18), control: CGPoint(x: CGFloat(side) * 14, y: 0))
            bladePath.addQuadCurve(to: CGPoint(x: 0, y: 18), control: CGPoint(x: CGFloat(side) * 4, y: 0))
            bladePath.closeSubpath()

            let blade = SKShapeNode(path: bladePath)
            blade.fillColor = GamePalette.crimsonAlert
            blade.strokeColor = .white
            blade.lineWidth = 1.4
            blade.glowWidth = 4.0
            bladeGroup.addChild(blade)

            let coreDot = SKShapeNode(circleOfRadius: 4.5)
            coreDot.fillColor = GamePalette.solarGold
            coreDot.strokeColor = .clear
            bladeGroup.addChild(coreDot)

            orbitBladesContainer.addChild(bladeGroup)
        }
    }

    @discardableResult
    func applyRotationDelta(_ delta: CGFloat) -> Bool {
        zRotation += delta
        if hasFrostNovaSpin {
            accumulatedSpinAngle += abs(delta)
            if accumulatedSpinAngle >= .pi {
                accumulatedSpinAngle = 0.0
                return true
            }
        }
        return false
    }

    @discardableResult
    func updateRingInertia(dt: TimeInterval) -> Bool {
        guard abs(angularVelocity) > 0.001 else {
            angularVelocity = 0
            return false
        }
        let delta = angularVelocity * CGFloat(dt)
        let triggeredNova = applyRotationDelta(delta)
        angularVelocity *= pow(0.06, CGFloat(dt))
        return triggeredNova
    }

    func updateOrbitBlades(dt: TimeInterval) {
        guard hasOrbitBlades else { return }
        orbitBladeAngle += 3.6 * CGFloat(dt)
        orbitBladesContainer.zRotation = orbitBladeAngle - zRotation
    }

    func orbitBladeWorldPositions() -> [CGPoint] {
        guard hasOrbitBlades else { return [] }
        let r = ringRadius + 34.0
        return [
            CGPoint(x: position.x + cos(orbitBladeAngle) * r, y: position.y + sin(orbitBladeAngle) * r),
            CGPoint(x: position.x - cos(orbitBladeAngle) * r, y: position.y - sin(orbitBladeAngle) * r)
        ]
    }

    func triggerTurretRecoil(at index: Int) {
        let container = socketContainers[index]
        let angle = sockets[index].localAngle
        let kick = SKAction.moveBy(x: -cos(angle) * 4.5, y: -sin(angle) * 4.5, duration: 0.04)
        let recover = SKAction.moveBy(x: cos(angle) * 4.5, y: sin(angle) * 4.5, duration: 0.08)
        container.run(SKAction.sequence([kick, recover]))
    }

    func triggerShieldImpactFlash() {
        for i in sockets.indices where sockets[i].attachment == .deflectorShield {
            let container = socketContainers[i]
            container.run(SKAction.sequence([
                SKAction.scale(to: 1.24, duration: 0.05),
                SKAction.scale(to: 1.0, duration: 0.10)
            ]))
        }
    }

    func tickSocketCooldown(at index: Int, dt: TimeInterval) -> Bool {
        guard let type = sockets[index].attachment, type != .deflectorShield else { return false }
        sockets[index].cooldownTimer -= dt * Double(fireRateMultiplier)
        if sockets[index].cooldownTimer <= 0 {
            let tierBonus = 1.0 - Double(sockets[index].tier - 1) * 0.14
            sockets[index].cooldownTimer = type.baseCooldown * max(0.50, tierBonus)
            return true
        }
        return false
    }

    func worldAngleForSocket(_ index: Int) -> CGFloat {
        return zRotation + sockets[index].localAngle
    }

    func socketWorldPosition(_ index: Int) -> CGPoint {
        let worldAngle = worldAngleForSocket(index)
        return CGPoint(
            x: position.x + cos(worldAngle) * ringRadius,
            y: position.y + sin(worldAngle) * ringRadius
        )
    }

    func isAngleProtectedByShield(_ incomingAngle: CGFloat) -> Bool {
        for i in sockets.indices where sockets[i].attachment == .deflectorShield {
            let shieldWorldAngle = worldAngleForSocket(i)
            let diff = atan2(sin(incomingAngle - shieldWorldAngle), cos(incomingAngle - shieldWorldAngle))
            if abs(diff) <= shieldArcAngle * 0.52 {
                return true
            }
        }
        return false
    }

    private func rebuildSocketVisual(at index: Int) {
        let container = socketContainers[index]
        container.removeAllChildren()

        let baseMount = SKShapeNode(circleOfRadius: 9)
        baseMount.fillColor = GamePalette.bgObsidian
        baseMount.strokeColor = GamePalette.ringMetal
        baseMount.lineWidth = 1.8
        container.addChild(baseMount)

        guard let type = sockets[index].attachment else {
            let emptyDot = SKShapeNode(circleOfRadius: 3.2)
            emptyDot.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.35)
            emptyDot.strokeColor = .clear
            emptyDot.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.85, duration: 0.9),
                SKAction.fadeAlpha(to: 0.25, duration: 0.9)
            ])))
            container.addChild(emptyDot)
            return
        }

        baseMount.strokeColor = type.accentColor

        switch type {
        case .deflectorShield:
            if let sprite = SpriteFactory.makeSprite(.shieldArc, targetSize: CGSize(width: 48, height: 76)) {
                sprite.position = CGPoint(x: 22, y: 0)
                container.addChild(sprite)
            } else {
                let path = CGMutablePath()
                path.addArc(
                    center: CGPoint(x: -18, y: 0),
                    radius: 46.0,
                    startAngle: -shieldArcAngle * 0.5,
                    endAngle: shieldArcAngle * 0.5,
                    clockwise: false
                )
                let shieldArc = SKShapeNode(path: path)
                shieldArc.strokeColor = GamePalette.cyanElectric
                shieldArc.lineWidth = 6.0
                shieldArc.lineCap = .round
                shieldArc.glowWidth = 4.0
                container.addChild(shieldArc)
            }

        case .rapidGatling:
            if let sprite = SpriteFactory.makeSprite(.turretGatling, targetSize: CGSize(width: 38, height: 38)) {
                container.addChild(sprite)
            } else {
                let body = SKShapeNode(rectOf: CGSize(width: 18, height: 14), cornerRadius: 3)
                body.fillColor = SKColor.orange
                body.strokeColor = .white
                body.lineWidth = 1.2
                container.addChild(body)
            }
            addSightline(to: container, length: 220, color: SKColor.orange.withAlphaComponent(0.14))

        case .goldenLaser:
            if let sprite = SpriteFactory.makeSprite(.turretLaser, targetSize: CGSize(width: 42, height: 42)) {
                container.addChild(sprite)
            } else {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 22, y: 0))
                path.addLine(to: CGPoint(x: -10, y: 11))
                path.addLine(to: CGPoint(x: -6, y: 0))
                path.addLine(to: CGPoint(x: -10, y: -11))
                path.closeSubpath()

                let spire = SKShapeNode(path: path)
                spire.fillColor = GamePalette.solarGold
                spire.strokeColor = .white
                spire.lineWidth = 1.5
                spire.glowWidth = 2.0
                container.addChild(spire)
            }
            addSightline(to: container, length: 290, color: GamePalette.solarGold.withAlphaComponent(0.20))

        case .cyanFrost:
            if let sprite = SpriteFactory.makeSprite(.turretFrost, targetSize: CGSize(width: 40, height: 40)) {
                container.addChild(sprite)
            } else {
                let diamond = CGMutablePath()
                diamond.move(to: CGPoint(x: 18, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: 11))
                diamond.addLine(to: CGPoint(x: -12, y: 0))
                diamond.addLine(to: CGPoint(x: 0, y: -11))
                diamond.closeSubpath()

                let crystal = SKShapeNode(path: diamond)
                crystal.fillColor = GamePalette.frostIce
                crystal.strokeColor = .white
                crystal.lineWidth = 1.5
                container.addChild(crystal)
            }

            let cone = CGMutablePath()
            cone.move(to: CGPoint(x: 14, y: 0))
            cone.addLine(to: CGPoint(x: 155, y: 58))
            cone.addLine(to: CGPoint(x: 155, y: -58))
            cone.closeSubpath()

            let coneNode = SKShapeNode(path: cone)
            coneNode.fillColor = GamePalette.frostIce.withAlphaComponent(0.08)
            coneNode.strokeColor = GamePalette.frostIce.withAlphaComponent(0.22)
            coneNode.lineWidth = 1.0
            container.addChild(coneNode)
        }

        if sockets[index].tier > 1 {
            let tierLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
            tierLabel.text = "T\(sockets[index].tier)"
            tierLabel.fontSize = 9
            tierLabel.fontColor = .white
            tierLabel.position = CGPoint(x: -16, y: -4)
            tierLabel.zRotation = -sockets[index].localAngle
            container.addChild(tierLabel)
        }
    }

    private func addSightline(to container: SKNode, length: CGFloat, color: SKColor) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 16, y: 0))
        path.addLine(to: CGPoint(x: length, y: 0))
        let line = SKShapeNode(path: path)
        line.strokeColor = color
        line.lineWidth = 1.2
        container.addChild(line)
    }
}
