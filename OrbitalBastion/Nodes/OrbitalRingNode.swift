import SpriteKit
import UIKit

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

    var hasPrismaticAnnihilator: Bool {
        sockets.contains { $0.attachment == .prismaticAnnihilator }
    }

    var hasBastionAegisCannon: Bool {
        sockets.contains { $0.attachment == .bastionAegisCannon }
    }

    // Crimson Orbit Sawblades
    var hasOrbitBlades: Bool = false
    private var orbitBladeWorldAngle: CGFloat = 0.0
    private var bladeSpinAngle: CGFloat = 0.0
    private var bladeNodes: [SKNode] = []

    private let ringBody = SKShapeNode()
    private let shieldFlashRing = SKShapeNode()
    private let synergyHaloRing = SKShapeNode()

    var hasAnyTurret: Bool {
        sockets.contains { $0.attachment?.isTurretCapable == true }
    }

    var hasAnyShield: Bool {
        sockets.contains { $0.attachment?.isShieldCapable == true }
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

        synergyHaloRing.path = trackPath
        synergyHaloRing.strokeColor = GamePalette.solarGold
        synergyHaloRing.lineWidth = 14.0
        synergyHaloRing.glowWidth = 8.0
        synergyHaloRing.alpha = 0.0
        synergyHaloRing.zPosition = -1
        addChild(synergyHaloRing)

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

    // MARK: - Mounting, Upgrading & True 2-Into-1 Fusion Merge
    /// Mengembalikan nama senjata Fusion baru jika baru saja terjadi penggabungan 2 senjata Tier 3 menjadi 1!
    @discardableResult
    func mountOrUpgrade(_ type: SocketAttachmentType) -> SocketAttachmentType? {
        // 1. Jika ada modul tipe ini di bawah Tier 3, naikkan Tier-nya
        if let existingIdx = sockets.firstIndex(where: { $0.attachment == type && $0.tier < 3 }) {
            sockets[existingIdx].tier += 1
            rebuildSocketVisual(at: existingIdx)
            if let fused = checkAndExecuteFusionMerge() {
                return fused
            }
            refreshSynergyRingVisuals()
            return nil
        }

        // 2. Jika pasang modul baru, isi slot kosong pertama
        if let emptyIdx = sockets.firstIndex(where: { $0.attachment == nil }) {
            sockets[emptyIdx].attachment = type
            sockets[emptyIdx].tier = 1
            sockets[emptyIdx].cooldownTimer = 0.0
            rebuildSocketVisual(at: emptyIdx)
            refreshSynergyRingVisuals()
            return nil
        }

        // 3. Jika semua 6 slot penuh, upgrade modul lain yang belum Tier 3
        if let fallbackIdx = sockets.firstIndex(where: { $0.attachment != nil && $0.attachment?.isFusionWeapon == false && $0.tier < 3 }) {
            sockets[fallbackIdx].tier += 1
            rebuildSocketVisual(at: fallbackIdx)
            return checkAndExecuteFusionMerge()
        }

        return nil
    }

    /// Mengecek apakah 2 pasangan senjata sudah mencapai Tier 3, lalu meleburnya menjadi 1 senjata Fusion baru (mengosongkan 1 slot)
    private func checkAndExecuteFusionMerge() -> SocketAttachmentType? {
        // Fusion 1: Solar Laser T3 + Cryo Frost T3 -> Prismatic Annihilator (1 slot)
        if let laserIdx = sockets.firstIndex(where: { $0.attachment == .goldenLaser && $0.tier >= 3 }),
           let frostIdx = sockets.firstIndex(where: { $0.attachment == .cyanFrost && $0.tier >= 3 }) {
            let keepIdx = min(laserIdx, frostIdx)
            let removeIdx = max(laserIdx, frostIdx)

            sockets[removeIdx].attachment = nil
            sockets[removeIdx].tier = 1
            sockets[removeIdx].visualNode?.removeFromParent()
            sockets[removeIdx].visualNode = nil

            sockets[keepIdx].attachment = .prismaticAnnihilator
            sockets[keepIdx].tier = 3
            sockets[keepIdx].cooldownTimer = 0.0
            rebuildSocketVisual(at: keepIdx)
            refreshSynergyRingVisuals()
            return .prismaticAnnihilator
        }

        // Fusion 2: Aegis Shield T3 + Rapid Gatling T3 -> Bastion Aegis Cannon (1 slot)
        if let shieldIdx = sockets.firstIndex(where: { $0.attachment == .deflectorShield && $0.tier >= 3 }),
           let gatlingIdx = sockets.firstIndex(where: { $0.attachment == .rapidGatling && $0.tier >= 3 }) {
            let keepIdx = min(shieldIdx, gatlingIdx)
            let removeIdx = max(shieldIdx, gatlingIdx)

            sockets[removeIdx].attachment = nil
            sockets[removeIdx].tier = 1
            sockets[removeIdx].visualNode?.removeFromParent()
            sockets[removeIdx].visualNode = nil

            sockets[keepIdx].attachment = .bastionAegisCannon
            sockets[keepIdx].tier = 3
            sockets[keepIdx].cooldownTimer = 0.0
            rebuildSocketVisual(at: keepIdx)
            refreshSynergyRingVisuals()
            return .bastionAegisCannon
        }

        return nil
    }

    func expandShieldArc(multiplier: CGFloat) {
        shieldArcHalfWidth = min(0.78, shieldArcHalfWidth * multiplier)
        for i in sockets.indices where sockets[i].attachment?.isShieldCapable == true {
            rebuildSocketVisual(at: i)
        }
    }

    private func refreshSynergyRingVisuals() {
        if hasPrismaticAnnihilator || hasBastionAegisCannon {
            synergyHaloRing.strokeColor = hasPrismaticAnnihilator ? GamePalette.frostIce : GamePalette.solarGold
            if synergyHaloRing.action(forKey: "synergyPulse") == nil {
                let pulse = SKAction.repeatForever(SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.42, duration: 0.65),
                    SKAction.fadeAlpha(to: 0.14, duration: 0.65)
                ]))
                synergyHaloRing.run(pulse, withKey: "synergyPulse")
            }
        }
    }

    private func loadShieldSpriteIfAvailable(targetSize: CGSize) -> SKSpriteNode? {
        let candidateNames = ["aegis_shield", "shield_arc", "deflector_shield", "orbital_shield", "shield"]
        for name in candidateNames {
            if let img = UIImage(named: name) {
                let texture = SKTexture(image: img)
                return SKSpriteNode(texture: texture, size: targetSize)
            }
        }
        return nil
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

        // 1. Jika modul memiliki komponen Shield (Aegis Shield atau Bastion Aegis Cannon)
        if type.isShieldCapable {
            let effectiveHalfArc = shieldArcHalfWidth + CGFloat(tier - 1) * 0.12 + (type == .bastionAegisCannon ? 0.10 : 0.0)
            let arcHeight = (ringRadius + 10.0) * effectiveHalfArc * 2.0

            if let shieldSprite = loadShieldSpriteIfAvailable(targetSize: CGSize(width: 24 + CGFloat(tier * 3), height: max(58, arcHeight))) {
                shieldSprite.position = CGPoint(x: 12, y: 0)
                if tier >= 3 {
                    shieldSprite.color = GamePalette.solarGold
                    shieldSprite.colorBlendFactor = 0.30
                }
                container.addChild(shieldSprite)
            } else {
                let arcRadius: CGFloat = 18.0
                let shieldPath = CGMutablePath()
                shieldPath.addArc(
                    center: CGPoint(x: -ringRadius + arcRadius, y: 0),
                    radius: ringRadius + 12.0,
                    startAngle: -effectiveHalfArc,
                    endAngle: effectiveHalfArc,
                    clockwise: false
                )
                let outerArc = SKShapeNode(path: shieldPath)
                outerArc.strokeColor = tier >= 3 ? GamePalette.solarGold : GamePalette.cyanElectric
                outerArc.lineWidth = 5.2 + CGFloat(tier) * 1.2
                outerArc.glowWidth = type.isFusionWeapon ? 8.0 : 5.0
                outerArc.lineCap = .round
                container.addChild(outerArc)

                let innerCoreArc = SKShapeNode(path: shieldPath)
                innerCoreArc.strokeColor = .white
                innerCoreArc.lineWidth = 1.6
                innerCoreArc.lineCap = .round
                container.addChild(innerCoreArc)
            }
        }

        // 2. Jika modul memiliki komponen Turret (semua kecuali Aegis Shield murni)
        if type.isTurretCapable {
            let spriteAsset: SpriteAssetName
            switch type {
            case .rapidGatling, .bastionAegisCannon:
                spriteAsset = .turretGatling
            case .goldenLaser, .prismaticAnnihilator:
                spriteAsset = .turretLaser
            case .cyanFrost:
                spriteAsset = .turretFrost
            case .deflectorShield:
                spriteAsset = .turretGatling
            }

            let dim: CGFloat = type.isFusionWeapon ? 38.0 : (28.0 + CGFloat(tier * 3))
            if let turretSprite = SpriteFactory.makeSprite(spriteAsset, targetSize: CGSize(width: dim, height: dim)) {
                turretSprite.position = CGPoint(x: 6, y: 0)
                if type == .prismaticAnnihilator {
                    turretSprite.color = GamePalette.frostIce
                    turretSprite.colorBlendFactor = 0.42
                } else if type == .bastionAegisCannon {
                    turretSprite.color = GamePalette.solarGold
                    turretSprite.colorBlendFactor = 0.42
                } else if tier >= 3 {
                    turretSprite.color = GamePalette.solarGold
                    turretSprite.colorBlendFactor = 0.22
                }
                container.addChild(turretSprite)
            } else {
                let baseSize = CGSize(width: 20 + CGFloat(tier * 2), height: 15 + CGFloat(tier * 2))
                let turretBody = SKShapeNode(rectOf: baseSize, cornerRadius: 4)
                turretBody.fillColor = type.accentColor
                turretBody.strokeColor = tier >= 3 ? GamePalette.solarGold : .white
                turretBody.lineWidth = 2.0
                container.addChild(turretBody)
            }
        }

        // Aura khusus senjata hasil Fusion
        if type.isFusionWeapon {
            let fusionAura = SKShapeNode(circleOfRadius: 22)
            fusionAura.fillColor = .clear
            fusionAura.strokeColor = type.accentColor
            fusionAura.lineWidth = 1.8
            fusionAura.glowWidth = 5.0
            fusionAura.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.scale(to: 1.28, duration: 0.42),
                SKAction.scale(to: 0.88, duration: 0.42)
            ])))
            container.addChild(fusionAura)
        }

        if tier > 1 || type.isFusionWeapon {
            let tierBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            tierBadge.text = type.isFusionWeapon ? "★FUSION" : "T\(tier)"
            tierBadge.fontSize = type.isFusionWeapon ? 8.0 : 8.5
            tierBadge.fontColor = type.isFusionWeapon ? GamePalette.cyanElectric : GamePalette.solarGold
            tierBadge.position = CGPoint(x: 0, y: -20)
            tierBadge.zRotation = -angle
            container.addChild(tierBadge)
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

    func maxTier(for type: SocketAttachmentType) -> Int {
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
        guard let type = sockets[index].attachment, type.isTurretCapable else { return false }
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

    /// Mengembalikan true jika sudut dilindungi shield, serta apakah shield tersebut adalah Bastion Aegis Cannon
    func shieldProtectionInfo(for incomingWorldAngle: CGFloat) -> (protected: Bool, isBastionCannon: Bool) {
        for socket in sockets where socket.attachment?.isShieldCapable == true {
            let shieldWorldAngle = worldAngleForSocket(socket.index)
            let diff = atan2(sin(incomingWorldAngle - shieldWorldAngle), cos(incomingWorldAngle - shieldWorldAngle))
            let isBastion = (socket.attachment == .bastionAegisCannon)
            let effectiveHalfArc = shieldArcHalfWidth + CGFloat(socket.tier - 1) * 0.12 + (isBastion ? 0.10 : 0.0)
            if abs(diff) <= effectiveHalfArc {
                return (true, isBastion)
            }
        }
        return (false, false)
    }

    func triggerShieldImpactFlash() {
        shieldFlashRing.removeAllActions()
        shieldFlashRing.alpha = 0.85
        shieldFlashRing.run(SKAction.fadeOut(withDuration: 0.18))
    }

    // MARK: - Crimson Orbit Sawblades
    func enableOrbitBlades() {
        guard !hasOrbitBlades else { return }
        hasOrbitBlades = true

        for _ in 0..<2 {
            let bladeContainer = SKNode()
            bladeContainer.zPosition = 16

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
