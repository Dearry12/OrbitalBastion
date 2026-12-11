import SpriteKit

struct OrbitalSocket {
    let index: Int
    let localAngle: CGFloat
    var attachment: SocketAttachmentType?
    var tier: Int = 1
    var cooldownTimer: TimeInterval = 0.0
    var visualNode: SKNode?
}

final class OrbitalRingNode: SKNode {
    let ringRadius: CGFloat
    var sockets: [OrbitalSocket] = []

    // Momentum & Frost Nova Spin State
    var angularVelocity: CGFloat = 0.0
    var hasFrostNovaSpin: Bool = false
    private var spinAccumulator: CGFloat = 0.0
    private var frostNovaCooldown: TimeInterval = 0.0

    // Roguelike Modifiers
    var fireRateMultiplier: CGFloat = 1.0
    var turretDamageMultiplier: CGFloat = 1.0
    var turretExtraProjectiles: Int = 0
    private var shieldArcHalfWidth: CGFloat = 0.34
    
    /// Sinergi 1: Solar Laser Tier 3 bersebelahan dengan Frost Cone Tier 3
        var hasPrismaticBeamSynergy: Bool {
            let count = sockets.count
            guard count >= 2 else { return false }
            for i in 0..<count {
                let next = (i + 1) % count
                let a = sockets[i]
                let b = sockets[next]
                if a.tier >= 3 && b.tier >= 3 {
                    if (a.attachment == .goldenLaser && b.attachment == .cyanFrost) ||
                       (a.attachment == .cyanFrost && b.attachment == .goldenLaser) {
                        return true
                    }
                }
            }
            return false
        }

        /// Sinergi 2: Aegis Shield Tier 3 bersebelahan dengan Rapid Gatling Tier 3
        var hasBastionCounterSynergy: Bool {
            let count = sockets.count
            guard count >= 2 else { return false }
            for i in 0..<count {
                let next = (i + 1) % count
                let a = sockets[i]
                let b = sockets[next]
                if a.tier >= 3 && b.tier >= 3 {
                    if (a.attachment == .deflectorShield && b.attachment == .rapidGatling) ||
                       (a.attachment == .rapidGatling && b.attachment == .deflectorShield) {
                        return true
                    }
                }
            }
            return false
        }

    // Crimson Orbit Sawblades (Independent World-Space Orbit)
    var hasOrbitBlades: Bool = false
    private var orbitBladeWorldAngle: CGFloat = 0.0
    private var bladeSpinAngle: CGFloat = 0.0
    private var bladeNodes: [SKNode] = []

    private let ringBody = SKShapeNode()
    private let shieldFlashRing = SKShapeNode()

    var hasAnyTurret: Bool {
        sockets.contains { $0.attachment != nil && $0.attachment != .deflectorShield }
    }

    var hasAnyShield: Bool {
        sockets.contains { $0.attachment == .deflectorShield }
    }

    init(radius: CGFloat = 112.0, socketCount: Int = 6) {
        self.ringRadius = radius
        super.init()

        buildRingTrack()
        buildSockets(count: socketCount)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildRingTrack() {
        let trackPath = CGMutablePath()
        trackPath.addArc(center: .zero, radius: ringRadius, startAngle: 0, endAngle: .pi * 2, clockwise: false)

        ringBody.path = trackPath
        ringBody.strokeColor = GamePalette.ringMetal
        ringBody.lineWidth = 8.0
        ringBody.fillColor = .clear
        addChild(ringBody)

        let innerTrack = SKShapeNode(circleOfRadius: ringRadius - 5.0)
        innerTrack.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.32)
        innerTrack.lineWidth = 1.2
        innerTrack.fillColor = .clear
        addChild(innerTrack)

        shieldFlashRing.path = trackPath
        shieldFlashRing.strokeColor = GamePalette.cyanElectric
        shieldFlashRing.lineWidth = 12.0
        shieldFlashRing.glowWidth = 6.0
        shieldFlashRing.alpha = 0.0
        addChild(shieldFlashRing)
    }

    private func buildSockets(count: Int) {
        let step = (2.0 * .pi) / CGFloat(count)
        for i in 0..<count {
            let angle = CGFloat(i) * step
            let mountDot = SKShapeNode(circleOfRadius: 5.5)
            mountDot.position = CGPoint(x: cos(angle) * ringRadius, y: sin(angle) * ringRadius)
            mountDot.fillColor = GamePalette.cardSurface
            mountDot.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.55)
            mountDot.lineWidth = 1.4
            addChild(mountDot)

            sockets.append(OrbitalSocket(index: i, localAngle: angle))
        }
    }

    // MARK: - Mounting & Upgrading Attachments
    func mountOrUpgrade(_ type: SocketAttachmentType) {
        if let existingIdx = sockets.firstIndex(where: { $0.attachment == type && $0.tier < 3 }) {
            sockets[existingIdx].tier += 1
            rebuildSocketVisual(at: existingIdx)
            return
        }

        if let emptyIdx = sockets.firstIndex(where: { $0.attachment == nil }) {
            sockets[emptyIdx].attachment = type
            sockets[emptyIdx].tier = 1
            sockets[emptyIdx].cooldownTimer = 0.0
            rebuildSocketVisual(at: emptyIdx)
            return
        }

        if let fallbackIdx = sockets.firstIndex(where: { $0.tier < 3 }) {
            sockets[fallbackIdx].tier += 1
            rebuildSocketVisual(at: fallbackIdx)
        }
    }

    func expandShieldArc(multiplier: CGFloat) {
        shieldArcHalfWidth = min(0.78, shieldArcHalfWidth * multiplier)
        for i in sockets.indices where sockets[i].attachment == .deflectorShield {
            rebuildSocketVisual(at: i)
        }
    }

    private func rebuildSocketVisual(at index: Int) {
        sockets[index].visualNode?.removeFromParent()
        sockets[index].visualNode = nil

        guard let type = sockets[index].attachment else { return }
        let angle = sockets[index].localAngle
        let tier = sockets[index].tier

        let container = SKNode()
        container.position = CGPoint(x: cos(angle) * ringRadius, y: sin(angle) * ringRadius)
        container.zRotation = angle

        if type == .deflectorShield {
                    let effectiveHalfArc = shieldArcHalfWidth + CGFloat(tier - 1) * 0.12
                    let arcHeight = (ringRadius + 10.0) * effectiveHalfArc * 2.0
                    if let shieldSprite = SpriteFactory.makeSprite(.deflectorShield, targetSize: CGSize(width: 24 + CGFloat(tier * 3), height: max(56, arcHeight))) {
                        shieldSprite.position = CGPoint(x: 10, y: 0)
                        if tier >= 3 {
                            shieldSprite.color = GamePalette.solarGold
                            shieldSprite.colorBlendFactor = 0.25
                        }
                        container.addChild(shieldSprite)
                    } else {
                        let arcRadius: CGFloat = 18.0
                        let shieldPath = CGMutablePath()
                        shieldPath.addArc(
                            center: CGPoint(x: -ringRadius + arcRadius, y: 0),
                            radius: ringRadius + 10.0,
                            startAngle: -effectiveHalfArc,
                            endAngle: effectiveHalfArc,
                            clockwise: false
                        )
                        let arcNode = SKShapeNode(path: shieldPath)
                        arcNode.strokeColor = tier >= 3 ? GamePalette.solarGold : GamePalette.cyanElectric
                        arcNode.lineWidth = 4.5 + CGFloat(tier) * 1.2
                        arcNode.glowWidth = 4.0
                        container.addChild(arcNode)
                    }
                } else {
                let baseSize = CGSize(width: 18 + CGFloat(tier * 2), height: 14 + CGFloat(tier * 2))
                let turretBody = SKShapeNode(rectOf: baseSize, cornerRadius: 4)
                turretBody.fillColor = type.accentColor
                turretBody.strokeColor = tier >= 3 ? GamePalette.solarGold : .white
                turretBody.lineWidth = tier >= 3 ? 2.0 : 1.3
                container.addChild(turretBody)

                let barrel = SKShapeNode(rectOf: CGSize(width: 12, height: 5), cornerRadius: 2)
                barrel.position = CGPoint(x: 11, y: 0)
                barrel.fillColor = .white
                barrel.strokeColor = .clear
                container.addChild(barrel)
            }

            if tier > 1 {
                let tierBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                tierBadge.text = "T\(tier)"
                tierBadge.fontSize = 8.5
                tierBadge.fontColor = GamePalette.solarGold
                tierBadge.position = CGPoint(x: 0, y: -16)
                tierBadge.zRotation = -angle
                container.addChild(tierBadge)
            }
        }

        addChild(container)
        sockets[index].visualNode = container
    }
    
    func currentTier(for type: SocketAttachmentType) -> Int {
            if let match = sockets.first(where: { $0.attachment == type && $0.tier < 3 }) {
                return match.tier
            }
            return sockets.filter { $0.attachment == type }.map { $0.tier }.max() ?? 0
        }

    // MARK: - Rotation, Inertia & Frost Nova Spin
    @discardableResult
    func applyRotationDelta(_ delta: CGFloat) -> Bool {
        zRotation += delta
        syncOrbitBladePositions()

        if hasFrostNovaSpin && frostNovaCooldown <= 0 {
            spinAccumulator += abs(delta)
            if spinAccumulator >= (.pi * 2.2) {
                spinAccumulator = 0.0
                frostNovaCooldown = 3.2
                return true
            }
        }
        return false
    }

    @discardableResult
    func updateRingInertia(dt: TimeInterval) -> Bool {
        if frostNovaCooldown > 0 {
            frostNovaCooldown = max(0, frostNovaCooldown - dt)
        }

        guard abs(angularVelocity) > 0.02 else {
            angularVelocity = 0.0
            return false
        }

        let delta = angularVelocity * CGFloat(dt)
        angularVelocity *= pow(0.08, CGFloat(dt))
        return applyRotationDelta(delta)
    }

    // MARK: - Combat & Geometry Helpers
    func worldAngleForSocket(_ index: Int) -> CGFloat {
        return zRotation + sockets[index].localAngle
    }

    func socketWorldPosition(_ index: Int) -> CGPoint {
        let angle = worldAngleForSocket(index)
        return CGPoint(
            x: position.x + cos(angle) * (ringRadius + 14.0),
            y: position.y + sin(angle) * (ringRadius + 14.0)
        )
    }

    func tickSocketCooldown(at index: Int, dt: TimeInterval) -> Bool {
        guard let type = sockets[index].attachment, type != .deflectorShield else { return false }
        sockets[index].cooldownTimer -= dt * Double(fireRateMultiplier)
        if sockets[index].cooldownTimer <= 0 {
            sockets[index].cooldownTimer = type.baseCooldown
            return true
        }
        return false
    }

    func triggerTurretRecoil(at index: Int) {
        guard let node = sockets[index].visualNode else { return }
        let angle = sockets[index].localAngle
        let kick = SKAction.moveBy(x: -cos(angle) * 4.0, y: -sin(angle) * 4.0, duration: 0.04)
        let recover = SKAction.moveBy(x: cos(angle) * 4.0, y: sin(angle) * 4.0, duration: 0.08)
        node.run(SKAction.sequence([kick, recover]))
    }

    func isAngleProtectedByShield(_ incomingWorldAngle: CGFloat) -> Bool {
        for socket in sockets where socket.attachment == .deflectorShield {
            let shieldWorldAngle = worldAngleForSocket(socket.index)
            let diff = atan2(sin(incomingWorldAngle - shieldWorldAngle), cos(incomingWorldAngle - shieldWorldAngle))
            let effectiveHalfArc = shieldArcHalfWidth + CGFloat(socket.tier - 1) * 0.12
            if abs(diff) <= effectiveHalfArc {
                return true
            }
        }
        return false
    }

    func triggerShieldImpactFlash() {
        shieldFlashRing.removeAllActions()
        shieldFlashRing.alpha = 0.85
        shieldFlashRing.run(SKAction.fadeOut(withDuration: 0.18))
    }

    // MARK: - Crimson Orbit Sawblades (Decoupled from Ring Swipe Rotation)
    func enableOrbitBlades() {
        guard !hasOrbitBlades else { return }
        hasOrbitBlades = true

        for _ in 0..<2 {
            let bladeContainer = SKNode()
            bladeContainer.zPosition = 16

            // Outer Spinning 4-Tooth Shuriken Blade
            let starPath = CGMutablePath()
            let points = 8
            for p in 0..<points {
                let r: CGFloat = (p % 2 == 0) ? 13.0 : 5.5
                let a = CGFloat(p) * (.pi / 4.0)
                let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if p == 0 { starPath.move(to: pt) } else { starPath.addLine(to: pt) }
            }
            starPath.closeSubpath()

            let saw = SKShapeNode(path: starPath)
            saw.fillColor = GamePalette.crimsonAlert
            saw.strokeColor = .white
            saw.lineWidth = 1.3
            saw.glowWidth = 3.0
            bladeContainer.addChild(saw)

            let hub = SKShapeNode(circleOfRadius: 3.5)
            hub.fillColor = GamePalette.solarGold
            hub.strokeColor = .clear
            bladeContainer.addChild(hub)

            addChild(bladeContainer)
            bladeNodes.append(bladeContainer)
        }
        syncOrbitBladePositions()
    }

    private func syncOrbitBladePositions() {
        guard hasOrbitBlades, bladeNodes.count == 2 else { return }
        let orbitDist = ringRadius + 26.0
        for (idx, blade) in bladeNodes.enumerated() {
            // Kompensasi -zRotation agar orbit pisau tetap mulus & konstan saat cincin diputar manual
            let localAngle = (orbitBladeWorldAngle - zRotation) + (CGFloat(idx) * .pi)
            blade.position = CGPoint(x: cos(localAngle) * orbitDist, y: sin(localAngle) * orbitDist)
            blade.zRotation = bladeSpinAngle - zRotation
        }
    }

    func updateOrbitBlades(dt: TimeInterval) {
        guard hasOrbitBlades, bladeNodes.count == 2 else { return }
        orbitBladeWorldAngle += CGFloat(dt) * 3.4
        bladeSpinAngle -= CGFloat(dt) * 14.0
        syncOrbitBladePositions()
    }

    func orbitBladeWorldPositions() -> [CGPoint] {
        guard hasOrbitBlades else { return [] }
        let orbitDist = ringRadius + 26.0
        return (0..<2).map { idx in
            let worldAngle = orbitBladeWorldAngle + (CGFloat(idx) * .pi)
            return CGPoint(
                x: position.x + cos(worldAngle) * orbitDist,
                y: position.y + sin(worldAngle) * orbitDist
            )
        }
    }
}
