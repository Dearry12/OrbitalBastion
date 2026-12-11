import SpriteKit

final class LevelUpOverlayNode: SKNode {
    private var cards: [UpgradeCard]
    private var cardContainers: [SKShapeNode] = []
    private var rerollButton: SKShapeNode?
    private var rerollLabel: SKLabelNode?
    private var remainingRerolls: Int

    var onSelectCard: ((UpgradeCard) -> Void)?
    var onRequestReroll: (() -> [UpgradeCard])?

    init(sceneSize: CGSize, level: Int, cards: [UpgradeCard], remainingRerolls: Int) {
        self.cards = cards
        self.remainingRerolls = remainingRerolls
        super.init()
        self.zPosition = 200

        let backdrop = SKShapeNode(rectOf: sceneSize)
        backdrop.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        backdrop.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.86)
        backdrop.strokeColor = .clear
        addChild(backdrop)

        let headerPill = SKShapeNode(rectOf: CGSize(width: 244, height: 34), cornerRadius: 17)
        headerPill.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.78)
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
        subtitle.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.735)
        addChild(subtitle)

        buildCards(sceneSize: sceneSize)
        buildRerollButton(sceneSize: sceneSize)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildRerollButton(sceneSize: CGSize) {
        let btn = SKShapeNode(rectOf: CGSize(width: 210, height: 40), cornerRadius: 20)
        btn.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.23)
        btn.fillColor = remainingRerolls > 0 ? GamePalette.cyanElectric.withAlphaComponent(0.18) : GamePalette.ringMetal.withAlphaComponent(0.3)
        btn.strokeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
        btn.lineWidth = 1.5
        addChild(btn)
        rerollButton = btn

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = remainingRerolls > 0 ? "↻ REROLL MODULES (\(remainingRerolls))" : "NO REROLLS LEFT"
        lbl.fontSize = 11.5
        lbl.fontColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
        lbl.verticalAlignmentMode = .center
        lbl.position = btn.position
        addChild(lbl)
        rerollLabel = lbl
    }

    private func buildCards(sceneSize: CGSize) {
        for old in cardContainers {
            old.removeFromParent()
        }
        cardContainers.removeAll()

        let cardWidth: CGFloat = min(116.0, (sceneSize.width - 36.0) / 3.0)
        let cardHeight: CGFloat = 246.0
        let spacing: CGFloat = 9.0
        let totalWidth = CGFloat(cards.count) * cardWidth + CGFloat(max(0, cards.count - 1)) * spacing
        let startX = (sceneSize.width - totalWidth) * 0.5 + cardWidth * 0.5
        let centerY = sceneSize.height * 0.50

        for (index, card) in cards.enumerated() {
            let cardBox = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 16)
            cardBox.name = "card_\(index)"
            cardBox.position = CGPoint(x: startX + CGFloat(index) * (cardWidth + spacing), y: centerY)
            cardBox.fillColor = GamePalette.cardSurface
            cardBox.strokeColor = card.rarity.color
            cardBox.lineWidth = (card.rarity == .epic) ? 2.8 : 2.0
            cardBox.glowWidth = (card.rarity == .epic) ? 4.5 : (card.rarity == .rare ? 2.2 : 0.8)

            // Rarity + Category Top Strip
            let strip = SKShapeNode(rectOf: CGSize(width: cardWidth - 8, height: 26), cornerRadius: 10)
            strip.position = CGPoint(x: 0, y: cardHeight * 0.5 - 17)
            strip.fillColor = card.rarity.color.withAlphaComponent(0.24)
            strip.strokeColor = .clear
            cardBox.addChild(strip)

            let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            badge.text = "\(card.rarity.rawValue) • \(card.category.rawValue)"
            badge.fontSize = 7.6
            badge.fontColor = card.rarity.color
            badge.verticalAlignmentMode = .center
            badge.position = strip.position
            cardBox.addChild(badge)

            // Artwork Frame
            let artFrame = SKShapeNode(rectOf: CGSize(width: cardWidth - 20, height: 68), cornerRadius: 12)
            artFrame.position = CGPoint(x: 0, y: 45)
            artFrame.fillColor = SKColor.black.withAlphaComponent(0.45)
            artFrame.strokeColor = card.rarity.color.withAlphaComponent(0.40)
            artFrame.lineWidth = 1.0
            cardBox.addChild(artFrame)

            let artNode = makeCardArtwork(for: card)
            artNode.position = artFrame.position
            cardBox.addChild(artNode)

            let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            titleLabel.text = card.title
            titleLabel.fontSize = 12
            titleLabel.fontColor = .white
            titleLabel.numberOfLines = 2
            titleLabel.preferredMaxLayoutWidth = cardWidth - 14
            titleLabel.verticalAlignmentMode = .center
            titleLabel.position = CGPoint(x: 0, y: -14)
            cardBox.addChild(titleLabel)

            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = card.description
            descLabel.fontSize = 9.8
            descLabel.fontColor = SKColor(white: 0.80, alpha: 1.0)
            descLabel.numberOfLines = 4
            descLabel.preferredMaxLayoutWidth = cardWidth - 14
            descLabel.verticalAlignmentMode = .top
            descLabel.position = CGPoint(x: 0, y: -38)
            cardBox.addChild(descLabel)

            let tapTag = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            tapTag.text = "EQUIP"
            tapTag.fontSize = 9.5
            tapTag.fontColor = card.rarity.color
            tapTag.position = CGPoint(x: 0, y: -cardHeight * 0.5 + 13)
            cardBox.addChild(tapTag)

            addChild(cardBox)
            cardContainers.append(cardBox)

            cardBox.setScale(0.75)
            cardBox.alpha = 0.0
            cardBox.position.y -= 22.0
            let delay = SKAction.wait(forDuration: Double(index) * 0.055)
            let overshoot = SKAction.group([
                SKAction.scale(to: 1.04, duration: 0.16),
                SKAction.fadeIn(withDuration: 0.14),
                SKAction.moveBy(x: 0, y: 25.0, duration: 0.16)
            ])
            overshoot.timingMode = .easeOut
            let settle = SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.09),
                SKAction.moveBy(x: 0, y: -3.0, duration: 0.09)
            ])
            settle.timingMode = .easeInEaseOut
            cardBox.run(SKAction.sequence([delay, overshoot, settle]))
        }
    }

    private func makeCardArtwork(for card: UpgradeCard) -> SKNode {
        let container = SKNode()

        let glow = SKShapeNode(circleOfRadius: 24)
        glow.fillColor = card.rarity.color.withAlphaComponent(0.20)
        glow.strokeColor = .clear
        container.addChild(glow)

        switch card.id {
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
                ray.fillColor = GamePalette.epicAmethyst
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

        case "keeper_triple":
            if let sprite = SpriteFactory.makeSprite(.keeper, targetSize: CGSize(width: 38, height: 38)) {
                sprite.position = CGPoint(x: 0, y: -6)
                container.addChild(sprite)
            }
            for xOff in [-14.0, 0.0, 14.0] {
                let dot = SKShapeNode(circleOfRadius: 3.5)
                dot.position = CGPoint(x: xOff, y: 18)
                dot.fillColor = .white
                dot.strokeColor = GamePalette.epicAmethyst
                dot.lineWidth = 1.5
                container.addChild(dot)
            }

        case "keeper_haste":
            if let sprite = SpriteFactory.makeSprite(.keeper, targetSize: CGSize(width: 40, height: 40)) {
                container.addChild(sprite)
            }
            let ring = SKShapeNode(circleOfRadius: 24)
            ring.strokeColor = GamePalette.commonSilver
            ring.lineWidth = 2.0
            ring.fillColor = .clear
            container.addChild(ring)

        case "keeper_power":
            let orb = SKShapeNode(circleOfRadius: 15)
            orb.fillColor = GamePalette.rareAzure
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
            line.strokeColor = GamePalette.epicAmethyst
            line.lineWidth = 2.8
            line.glowWidth = 2.0
            container.addChild(line)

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
                addVectorFallback(to: container, color: GamePalette.rareAzure, symbol: "✦")
            }

        default:
            addVectorFallback(to: container, color: card.rarity.color, symbol: "★")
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
        if let rerollBtn = rerollButton, rerollBtn.contains(location), remainingRerolls > 0 {
            if let newCards = onRequestReroll?(), !newCards.isEmpty {
                remainingRerolls -= 1
                self.cards = newCards
                rerollBtn.fillColor = remainingRerolls > 0 ? GamePalette.cyanElectric.withAlphaComponent(0.18) : GamePalette.ringMetal.withAlphaComponent(0.3)
                rerollBtn.strokeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
                rerollLabel?.text = remainingRerolls > 0 ? "↻ REROLL MODULES (\(remainingRerolls))" : "NO REROLLS LEFT"
                rerollLabel?.fontColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
                if let scene = self.scene {
                    buildCards(sceneSize: scene.size)
                }
                return true
            }
        }

        for (index, box) in cardContainers.enumerated() {
            if box.contains(location) {
                let selected = cards[index]
                let pop = SKAction.sequence([
                    SKAction.scale(to: 1.12, duration: 0.08),
                    SKAction.run { [weak self] in
                        self?.onSelectCard?(selected)
                    }
                ])
                box.run(pop)
                return true
            }
        }
        return false
    }
}
