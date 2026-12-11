import SpriteKit

final class LevelUpOverlayNode: SKNode {
    private let cards: [UpgradeCard]
    private var cardContainers: [SKShapeNode] = []
    var onSelectCard: ((UpgradeCard) -> Void)?

    init(sceneSize: CGSize, level: Int, cards: [UpgradeCard]) {
        self.cards = cards
        super.init()
        self.zPosition = 200

        // Dimmed Backdrop
        let backdrop = SKShapeNode(rectOf: sceneSize)
        backdrop.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        backdrop.fillColor = SKColor.black.withAlphaComponent(0.76)
        backdrop.strokeColor = .clear
        addChild(backdrop)

        // Header Titles
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "LEVEL \(level) REACHED!"
        title.fontSize = 28
        title.fontColor = GamePalette.solarGold
        title.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.74)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Bold")
        subtitle.text = "CHOOSE 1 POWER-UP"
        subtitle.fontSize = 14
        subtitle.fontColor = GamePalette.cyanElectric
        subtitle.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.70)
        addChild(subtitle)

        buildCards(sceneSize: sceneSize)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildCards(sceneSize: CGSize) {
        let cardWidth: CGFloat = min(112.0, (sceneSize.width - 44.0) / 3.0)
        let cardHeight: CGFloat = 215.0
        let spacing: CGFloat = 10.0
        let totalWidth = CGFloat(cards.count) * cardWidth + CGFloat(max(0, cards.count - 1)) * spacing
        let startX = (sceneSize.width - totalWidth) * 0.5 + cardWidth * 0.5
        let centerY = sceneSize.height * 0.45

        for (index, card) in cards.enumerated() {
            let cardBox = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 14)
            cardBox.name = "card_\(index)"
            cardBox.position = CGPoint(x: startX + CGFloat(index) * (cardWidth + spacing), y: centerY)
            cardBox.fillColor = SKColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 0.96)
            cardBox.strokeColor = card.accentColor
            cardBox.lineWidth = 2.4
            cardBox.glowWidth = 2.5

            // Category Badge
            let badgeText: String
            switch card.category {
            case .turret:      badgeText = "TURRET"
            case .keeper:      badgeText = "KEEPER"
            case .ringPassive: badgeText = "RING"
            }
            let badge = SKLabelNode(fontNamed: "AvenirNext-Bold")
            badge.text = badgeText
            badge.fontSize = 10
            badge.fontColor = card.accentColor
            badge.position = CGPoint(x: 0, y: cardHeight * 0.5 - 24)
            cardBox.addChild(badge)

            // Geometric Emblem Icon
            let emblem = makeEmblem(for: card)
            emblem.position = CGPoint(x: 0, y: 34)
            cardBox.addChild(emblem)

            // Card Title (Wrapped)
            let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            titleLabel.text = card.title
            titleLabel.fontSize = 12
            titleLabel.fontColor = .white
            titleLabel.numberOfLines = 2
            titleLabel.preferredMaxLayoutWidth = cardWidth - 14
            titleLabel.verticalAlignmentMode = .center
            titleLabel.position = CGPoint(x: 0, y: -16)
            cardBox.addChild(titleLabel)

            // Card Description (Wrapped)
            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = card.subtitle
            descLabel.fontSize = 10
            descLabel.fontColor = SKColor.lightGray
            descLabel.numberOfLines = 4
            descLabel.preferredMaxLayoutWidth = cardWidth - 14
            descLabel.verticalAlignmentMode = .top
            descLabel.position = CGPoint(x: 0, y: -40)
            cardBox.addChild(descLabel)

            addChild(cardBox)
            cardContainers.append(cardBox)

            // Pop-in entrance animation
            cardBox.setScale(0.82)
            cardBox.alpha = 0.0
            let delay = SKAction.wait(forDuration: Double(index) * 0.06)
            let appear = SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.18),
                SKAction.fadeIn(withDuration: 0.18)
            ])
            cardBox.run(SKAction.sequence([delay, appear]))
        }
    }

    private func makeEmblem(for card: UpgradeCard) -> SKNode {
        let ring = SKShapeNode(circleOfRadius: 24)
        ring.fillColor = card.accentColor.withAlphaComponent(0.16)
        ring.strokeColor = card.accentColor
        ring.lineWidth = 1.8

        let inner = SKShapeNode(circleOfRadius: 10)
        inner.fillColor = card.accentColor
        inner.strokeColor = .white
        inner.lineWidth = 1.2
        ring.addChild(inner)
        return ring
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
