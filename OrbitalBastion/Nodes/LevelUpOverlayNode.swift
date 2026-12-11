import SpriteKit

final class LevelUpOverlayNode: SKNode {
    private let cards: [UpgradeCard]
    private var cardContainers: [SKShapeNode] = []
    var onSelectCard: ((UpgradeCard) -> Void)?

    init(sceneSize: CGSize, level: Int, cards: [UpgradeCard]) {
        self.cards = cards
        super.init()
        self.zPosition = 200

        let backdrop = SKShapeNode(rectOf: sceneSize)
        backdrop.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        backdrop.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.85)
        backdrop.strokeColor = .clear
        addChild(backdrop)

        let headerPill = SKShapeNode(rectOf: CGSize(width: 244, height: 34), cornerRadius: 17)
        headerPill.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.77)
        headerPill.fillColor = GamePalette.solarGold.withAlphaComponent(0.15)
        headerPill.strokeColor = GamePalette.solarGold
        headerPill.lineWidth = 1.5
        addChild(headerPill)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "LEVEL \(level) UPGRADE"
        title.fontSize = 18
        title.fontColor = GamePalette.solarGold
        title.verticalAlignmentMode = .center
        title.position = headerPill.position
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitle.text = "Select 1 Tactical Module"
        subtitle.fontSize = 12
        subtitle.fontColor = SKColor.lightGray
        subtitle.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.725)
        addChild(subtitle)

        buildCards(sceneSize: sceneSize)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildCards(sceneSize: CGSize) {
        let cardWidth: CGFloat = min(116.0, (sceneSize.width - 36.0) / 3.0)
        let cardHeight: CGFloat = 240.0
        let spacing: CGFloat = 9.0
        let totalWidth = CGFloat(cards.count) * cardWidth + CGFloat(max(0, cards.count - 1)) * spacing
        let startX = (sceneSize.width - totalWidth) * 0.5 + cardWidth * 0.5
        let centerY = sceneSize.height * 0.48

        for (index, card) in cards.enumerated() {
            let cardBox = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 16)
            cardBox.name = "card_\(index)"
            cardBox.position = CGPoint(x: startX + CGFloat(index) * (cardWidth + spacing), y: centerY)
            cardBox.fillColor = GamePalette.cardSurface
            cardBox.strokeColor = card.accentColor
            cardBox.lineWidth = 2.2
            cardBox.glowWidth = 2.0

            // Category Header Strip
            let strip = SKShapeNode(rectOf: CGSize(width: cardWidth - 8, height: 25), cornerRadius: 10)
            strip.position = CGPoint(x: 0, y: cardHeight * 0.5 - 17)
            strip.fillColor = card.accentColor.withAlphaComponent(0.22)
            strip.strokeColor = .clear
            cardBox.addChild(strip)

            let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            badge.text = card.category.rawValue
            badge.fontSize = 8.5
            badge.fontColor = card.accentColor
            badge.verticalAlignmentMode = .center
            badge.position = strip.position
            cardBox.addChild(badge)

            // Artwork Showcase Frame
            let artFrame = SKShapeNode(rectOf: CGSize(width: cardWidth - 20, height: 68), cornerRadius: 12)
            artFrame.position = CGPoint(x: 0, y: 42)
            artFrame.fillColor = SKColor.black.withAlphaComponent(0.45)
            artFrame.strokeColor = card.accentColor.withAlphaComponent(0.35)
            artFrame.lineWidth = 1.0
            cardBox.addChild(artFrame)

            // Unique Artwork per Card ID (Uses existing & optional custom sprites + bespoke vector art)
            let artNode = makeCardArtwork(for: card)
            artNode.position = artFrame.position
            cardBox.addChild(artNode)

            // Title
            let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            titleLabel.text = card.title
            titleLabel.fontSize = 12
            titleLabel.fontColor = .white
            titleLabel.numberOfLines = 2
            titleLabel.preferredMaxLayoutWidth = cardWidth - 14
            titleLabel.verticalAlignmentMode = .center
            titleLabel.position = CGPoint(x: 0, y: -16)
            cardBox.addChild(titleLabel)

            // Description
            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = card.subtitle
            descLabel.fontSize = 9.8
            descLabel.fontColor = SKColor(white: 0.78, alpha: 1.0)
            descLabel.numberOfLines = 4
            descLabel.preferredMaxLayoutWidth = cardWidth - 14
            descLabel.verticalAlignmentMode = .top
            descLabel.position = CGPoint(x: 0, y: -40)
            cardBox.addChild(descLabel)

            // Equip Footer
            let tapTag = SKLabelNode(fontNamed: "AvenirNext-Bold")
            tapTag.text = "EQUIP"
            tapTag.fontSize = 9.5
            tapTag.fontColor = card.accentColor
            tapTag.position = CGPoint(x: 0, y: -cardHeight * 0.5 + 13)
            cardBox.addChild(tapTag)

            addChild(cardBox)
            cardContainers.append(cardBox)

            cardBox.setScale(0.84)
            cardBox.alpha = 0.0
            let delay = SKAction.wait(forDuration: Double(index) * 0.05)
            let appear = SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.16),
                SKAction.fadeIn(withDuration: 0.16)
            ])
            cardBox.run(SKAction.sequence([delay, appear]))
        }
    }

    private func makeCardArtwork(for card: UpgradeCard) -> SKNode {
        let container = SKNode()

        // Ambient glow behind art
        let glow = SKShapeNode(circleOfRadius: 24)
        glow.fillColor = card.accentColor.withAlphaComponent(0.18)
        glow.strokeColor = .clear
        container.addChild(glow)

        switch card.id {
        // 1. WEAPON UNLOCKS — Menggunakan aset turret & shield asli kamu!
        case "mount_gatling":
            if let sprite = SpriteFactory.makeSprite(.turretGatling, targetSize: CGSize(width: 48, height: 48)) {
                sprite.zRotation = .pi / 4
                container.addChild(sprite)
            } else {
                addVectorFallback(to: container, color: .orange, symbol: "III")
            }

        case "mount_laser":
            if let sprite = SpriteFactory.makeSprite(.turretLaser, targetSize: CGSize(width: 50, height: 50)) {
                sprite.zRotation = .pi / 4
                container.addChild(sprite)
            } else {
                addVectorFallback(to: container, color: GamePalette.solarGold, symbol: "⚡")
            }

        case "mount_frost":
            if let sprite = SpriteFactory.makeSprite(.turretFrost, targetSize: CGSize(width: 48, height: 48)) {
                sprite.zRotation = .pi / 4
                container.addChild(sprite)
            } else {
                addVectorFallback(to: container, color: GamePalette.frostIce, symbol: "❄")
            }

        case "mount_shield":
            if let sprite = SpriteFactory.makeSprite(.shieldArc, targetSize: CGSize(width: 44, height: 58)) {
                container.addChild(sprite)
            } else {
                addVectorFallback(to: container, color: GamePalette.cyanElectric, symbol: ")")
            }

        // 2. TURRET UPGRADES — Menggunakan aset baru jika ada, atau vektor mekanikal khusus
        case "turret_overclock":
            if let sprite = SpriteFactory.makeSprite(.iconOverclock, targetSize: CGSize(width: 52, height: 52)) {
                container.addChild(sprite)
            } else {
                for i in 0..<3 {
                    let chevron = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                    chevron.text = "»"
                    chevron.fontSize = 24
                    chevron.fontColor = i == 2 ? .white : SKColor.orange
                    chevron.verticalAlignmentMode = .center
                    chevron.position = CGPoint(x: CGFloat(i - 1) * 10, y: 0)
                    container.addChild(chevron)
                }
            }

        case "turret_caliber":
            for offset in [-9.0, 0.0, 9.0] {
                let shell = SKShapeNode(rectOf: CGSize(width: 5, height: 24), cornerRadius: 2.5)
                shell.position = CGPoint(x: offset, y: 0)
                shell.fillColor = GamePalette.solarGold
                shell.strokeColor = .white
                shell.lineWidth = 1.0
                container.addChild(shell)
            }

        case "turret_multishot":
            for angle in [-0.35, 0.0, 0.35] {
                let ray = SKShapeNode(rectOf: CGSize(width: 4, height: 26), cornerRadius: 2)
                ray.zRotation = angle
                ray.position = CGPoint(x: -sin(angle) * 6, y: 2)
                ray.fillColor = SKColor.orange
                ray.strokeColor = .white
                ray.lineWidth = 0.9
                container.addChild(ray)
            }

        case "wide_shield":
            if let sprite = SpriteFactory.makeSprite(.shieldArc, targetSize: CGSize(width: 52, height: 62)) {
                sprite.setScale(1.15)
                container.addChild(sprite)
            } else {
                let arc = SKShapeNode(circleOfRadius: 22)
                arc.strokeColor = GamePalette.cyanElectric
                arc.lineWidth = 4.0
                container.addChild(arc)
            }

        // 3. KEEPER ATTRIBUTES — Menggunakan sprite Keeper asli + modifikasi efek peluru!
        case "keeper_triple":
            if let sprite = SpriteFactory.makeSprite(.keeper, targetSize: CGSize(width: 38, height: 38)) {
                sprite.position = CGPoint(x: 0, y: -6)
                container.addChild(sprite)
            }
            for xOff in [-14.0, 0.0, 14.0] {
                let dot = SKShapeNode(circleOfRadius: 3.5)
                dot.position = CGPoint(x: xOff, y: 18)
                dot.fillColor = .white
                dot.strokeColor = GamePalette.cyanElectric
                dot.lineWidth = 1.5
                container.addChild(dot)
            }

        case "keeper_haste":
            if let sprite = SpriteFactory.makeSprite(.keeper, targetSize: CGSize(width: 40, height: 40)) {
                container.addChild(sprite)
            }
            let ring = SKShapeNode(circleOfRadius: 24)
            ring.strokeColor = GamePalette.solarGold
            ring.lineWidth = 2.0
            ring.fillColor = .clear
            container.addChild(ring)

        case "keeper_power":
            let orb = SKShapeNode(circleOfRadius: 15)
            orb.fillColor = GamePalette.cyanElectric
            orb.strokeColor = .white
            orb.lineWidth = 2.5
            orb.glowWidth = 5.0
            container.addChild(orb)

        case "keeper_ricochet":
            let zig = CGMutablePath()
            zig.move(to: CGPoint(x: -16, y: -14))
            zig.addLine(to: CGPoint(x: 12, y: 0))
            zig.addLine(to: CGPoint(x: -10, y: 14))
            zig.addLine(to: CGPoint(x: 16, y: 18))
            let line = SKShapeNode(path: zig)
            line.strokeColor = GamePalette.cyanElectric
            line.lineWidth = 2.8
            line.glowWidth = 2.0
            container.addChild(line)

        // 4. PASSIVE SKILLS — Menggunakan aset baru jika ada, atau vektor animasi
        case "orbit_blades":
            if let sprite = SpriteFactory.makeSprite(.iconOrbitBlades, targetSize: CGSize(width: 52, height: 52)) {
                container.addChild(sprite)
            } else {
                let orbit = SKShapeNode(circleOfRadius: 18)
                orbit.strokeColor = GamePalette.crimsonAlert.withAlphaComponent(0.5)
                orbit.lineWidth = 1.5
                container.addChild(orbit)
                for side in [-18.0, 18.0] {
                    let blade = SKShapeNode(rectOf: CGSize(width: 7, height: 22), cornerRadius: 3)
                    blade.position = CGPoint(x: side, y: 0)
                    blade.fillColor = GamePalette.crimsonAlert
                    blade.strokeColor = .white
                    blade.lineWidth = 1.2
                    container.addChild(blade)
                }
            }

        case "frost_nova_spin":
            if let sprite = SpriteFactory.makeSprite(.iconFrostNova, targetSize: CGSize(width: 52, height: 52)) {
                container.addChild(sprite)
            } else {
                for r in [10.0, 18.0, 25.0] {
                    let wave = SKShapeNode(circleOfRadius: r)
                    wave.strokeColor = GamePalette.frostIce
                    wave.lineWidth = 1.8
                    wave.fillColor = .clear
                    container.addChild(wave)
                }
            }

        case "vampiric_core":
            if let sprite = SpriteFactory.makeSprite(.iconCoreHeal, targetSize: CGSize(width: 52, height: 52)) {
                container.addChild(sprite)
            } else {
                let vBar = SKShapeNode(rectOf: CGSize(width: 8, height: 26), cornerRadius: 2)
                vBar.fillColor = GamePalette.emeraldPassive
                vBar.strokeColor = .white
                vBar.lineWidth = 1.0
                container.addChild(vBar)
                let hBar = SKShapeNode(rectOf: CGSize(width: 26, height: 8), cornerRadius: 2)
                hBar.fillColor = GamePalette.emeraldPassive
                hBar.strokeColor = .white
                hBar.lineWidth = 1.0
                container.addChild(hBar)
            }

        case "overdrive_amp":
            if let sprite = SpriteFactory.makeSprite(.prismaCore, targetSize: CGSize(width: 44, height: 44)) {
                container.addChild(sprite)
            } else {
                addVectorFallback(to: container, color: GamePalette.emeraldPassive, symbol: "✦")
            }

        default:
            addVectorFallback(to: container, color: card.accentColor, symbol: "★")
        }

        return container
    }

    private func addVectorFallback(to container: SKNode, color: SKColor, symbol: String) {
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = symbol
        lbl.fontSize = 24
        lbl.fontColor = color
        lbl.verticalAlignmentMode = .center
        container.addChild(lbl)
    }

    func handleTap(at location: CGPoint) -> Bool {
        for (index, box) in cardContainers.enumerated() {
            if box.contains(location) {
                let selected = cards[index]
                onSelectCard?(selected)
                return true
            }
        }
        return false
    }
}
