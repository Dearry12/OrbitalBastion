import SpriteKit

final class LevelUpOverlayNode: SKNode {
    private let cards: [UpgradeCard]
    private var cardContainers: [SKShapeNode] = []
    var onSelectCard: ((UpgradeCard) -> Void)?

    init(sceneSize: CGSize, level: Int, cards: [UpgradeCard]) {
        self.cards = cards
        super.init()
        self.zPosition = 200

        // Backdrop
        let backdrop = SKShapeNode(rectOf: sceneSize)
        backdrop.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        backdrop.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.84)
        backdrop.strokeColor = .clear
        addChild(backdrop)

        // Top Header Pill
        let headerPill = SKShapeNode(rectOf: CGSize(width: 240, height: 34), cornerRadius: 17)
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
        let cardHeight: CGFloat = 235.0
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

            // Top Category Header Strip
            let stripHeight: CGFloat = 26.0
            let strip = SKShapeNode(rectOf: CGSize(width: cardWidth - 8, height: stripHeight), cornerRadius: 10)
            strip.position = CGPoint(x: 0, y: cardHeight * 0.5 - 18)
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

            // Custom Emblem
            let emblem = makeEmblem(for: card)
            emblem.position = CGPoint(x: 0, y: 42)
            cardBox.addChild(emblem)

            // Divider Line
            let divPath = CGMutablePath()
            divPath.move(to: CGPoint(x: -cardWidth * 0.36, y: 4))
            divPath.addLine(to: CGPoint(x: cardWidth * 0.36, y: 4))
            let divider = SKShapeNode(path: divPath)
            divider.strokeColor = card.accentColor.withAlphaComponent(0.35)
            divider.lineWidth = 1.0
            cardBox.addChild(divider)

            // Title
            let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            titleLabel.text = card.title
            titleLabel.fontSize = 12.5
            titleLabel.fontColor = .white
            titleLabel.numberOfLines = 2
            titleLabel.preferredMaxLayoutWidth = cardWidth - 14
            titleLabel.verticalAlignmentMode = .center
            titleLabel.position = CGPoint(x: 0, y: -22)
            cardBox.addChild(titleLabel)

            // Description
            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = card.subtitle
            descLabel.fontSize = 10
            descLabel.fontColor = SKColor(white: 0.78, alpha: 1.0)
            descLabel.numberOfLines = 4
            descLabel.preferredMaxLayoutWidth = cardWidth - 14
            descLabel.verticalAlignmentMode = .top
            descLabel.position = CGPoint(x: 0, y: -48)
            cardBox.addChild(descLabel)

            // Bottom Select Indicator
            let tapTag = SKLabelNode(fontNamed: "AvenirNext-Bold")
            tapTag.text = "EQUIP"
            tapTag.fontSize = 9.5
            tapTag.fontColor = card.accentColor
            tapTag.position = CGPoint(x: 0, y: -cardHeight * 0.5 + 14)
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

    private func makeEmblem(for card: UpgradeCard) -> SKNode {
        let holder = SKNode()

        let outerHalo = SKShapeNode(circleOfRadius: 27)
        outerHalo.fillColor = card.accentColor.withAlphaComponent(0.14)
        outerHalo.strokeColor = card.accentColor.withAlphaComponent(0.65)
        outerHalo.lineWidth = 1.5
        holder.addChild(outerHalo)

        switch card.category {
        case .weaponUnlock:
            let diamond = SKShapeNode(rectOf: CGSize(width: 22, height: 22), cornerRadius: 4)
            diamond.zRotation = .pi / 4
            diamond.fillColor = card.accentColor
            diamond.strokeColor = .white
            diamond.lineWidth = 1.5
            holder.addChild(diamond)

        case .weaponUpgrade:
            for offset in [-6.0, 6.0] {
                let bar = SKShapeNode(rectOf: CGSize(width: 5, height: 22), cornerRadius: 2)
                bar.position = CGPoint(x: offset, y: 0)
                bar.fillColor = card.accentColor
                bar.strokeColor = .white
                bar.lineWidth = 1.0
                holder.addChild(bar)
            }

        case .keeperAttr:
            let tri = CGMutablePath()
            tri.move(to: CGPoint(x: 0, y: 15))
            tri.addLine(to: CGPoint(x: 13, y: -11))
            tri.addLine(to: CGPoint(x: 0, y: -5))
            tri.addLine(to: CGPoint(x: -13, y: -11))
            tri.closeSubpath()
            let shape = SKShapeNode(path: tri)
            shape.fillColor = card.accentColor
            shape.strokeColor = .white
            shape.lineWidth = 1.4
            holder.addChild(shape)

        case .passiveSkill:
            let innerRing = SKShapeNode(circleOfRadius: 13)
            innerRing.fillColor = .clear
            innerRing.strokeColor = card.accentColor
            innerRing.lineWidth = 3.0
            holder.addChild(innerRing)

            let core = SKShapeNode(circleOfRadius: 5)
            core.fillColor = .white
            core.strokeColor = .clear
            holder.addChild(core)
        }

        return holder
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
