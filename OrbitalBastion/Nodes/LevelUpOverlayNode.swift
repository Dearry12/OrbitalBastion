import SpriteKit

struct DraftCardPresentation {
    let card: UpgradeCard
    let actionTag: String       // Contoh: "INSTALL • NEW", "UPGRADE • T1 → T2", "PASSIVE • LVL 2"
    let actionColor: SKColor
    let synergyHint: String?    // Contoh: "⚡ FUSION: T3 Laser + T3 Frost"
}

final class LevelUpOverlayNode: SKNode {
    var onSelectCard: ((UpgradeCard) -> Void)?
    var onRequestReroll: (() -> [DraftCardPresentation])?

    private var cardNodes: [(node: SKShapeNode, card: UpgradeCard)] = []
    private var rerollButton: SKShapeNode!
    private var rerollLabel: SKLabelNode!
    private var remainingRerolls: Int
    private let sceneSize: CGSize

    init(sceneSize: CGSize, level: Int, presentations: [DraftCardPresentation], remainingRerolls: Int) {
        self.sceneSize = sceneSize
        self.remainingRerolls = remainingRerolls
        super.init()
        self.zPosition = 200

        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor.black.withAlphaComponent(0.78)
        dim.strokeColor = .clear
        addChild(dim)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "SYSTEM UPGRADE • LVL \(level)"
        title.fontSize = 21
        title.fontColor = GamePalette.solarGold
        title.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.81)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitle.text = "Install new orbital hardware or evolve existing modules"
        subtitle.fontSize = 12
        subtitle.fontColor = SKColor(white: 0.82, alpha: 1.0)
        subtitle.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.775)
        addChild(subtitle)

        renderCards(presentations)
        buildRerollButton()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func renderCards(_ presentations: [DraftCardPresentation]) {
        cardNodes.forEach { $0.node.removeFromParent() }
        cardNodes.removeAll()

        let cardWidth: CGFloat = sceneSize.width - 48.0
        let cardHeight: CGFloat = 124.0
        let startY: CGFloat = sceneSize.height * 0.655
        let spacing: CGFloat = 138.0

        for (index, item) in presentations.enumerated() {
            let card = item.card
            let cardY = startY - CGFloat(index) * spacing
            let cardBox = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 16)
            cardBox.position = CGPoint(x: sceneSize.width * 0.5, y: cardY)
            cardBox.fillColor = GamePalette.cardSurface
            cardBox.strokeColor = card.rarity.color
            cardBox.lineWidth = card.rarity == .epic ? 2.5 : 1.8
            cardBox.glowWidth = card.rarity == .epic ? 3.5 : 0.0
            addChild(cardBox)

            // Rarity Badge (Kiri Atas)
            let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            badge.text = "\(card.rarity.label) • \(card.category.rawValue.uppercased())"
            badge.fontSize = 9.5
            badge.fontColor = card.rarity.color
            badge.horizontalAlignmentMode = .left
            badge.position = CGPoint(x: -cardWidth * 0.5 + 16, y: 36)
            cardBox.addChild(badge)

            // Action & Level Pill (Kanan Atas: INSTALL vs UPGRADE T1 -> T2)
            let pillWidth: CGFloat = 134.0
            let pill = SKShapeNode(rectOf: CGSize(width: pillWidth, height: 20), cornerRadius: 6)
            pill.position = CGPoint(x: cardWidth * 0.5 - pillWidth * 0.5 - 14, y: 39)
            pill.fillColor = item.actionColor.withAlphaComponent(0.20)
            pill.strokeColor = item.actionColor
            pill.lineWidth = 1.1
            cardBox.addChild(pill)

            let pillLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            pillLabel.text = item.actionTag
            pillLabel.fontSize = 9.5
            pillLabel.fontColor = item.actionColor
            pillLabel.verticalAlignmentMode = .center
            pill.addChild(pillLabel)

            // Nama Skill / Weapon
            let nameLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            nameLabel.text = card.title
            nameLabel.fontSize = 17.5
            nameLabel.fontColor = .white
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -cardWidth * 0.5 + 16, y: 9)
            cardBox.addChild(nameLabel)

            // Deskripsi Efek
            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = card.description
            descLabel.fontSize = 12.0
            descLabel.fontColor = SKColor(white: 0.88, alpha: 1.0)
            descLabel.horizontalAlignmentMode = .left
            descLabel.position = CGPoint(x: -cardWidth * 0.5 + 16, y: -15)
            cardBox.addChild(descLabel)

            // Synergy Fusion Hint (Bawah Kartu)
            if let hint = item.synergyHint {
                let hintLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
                hintLabel.text = hint
                hintLabel.fontSize = 10.5
                hintLabel.fontColor = GamePalette.solarGold
                hintLabel.horizontalAlignmentMode = .left
                hintLabel.position = CGPoint(x: -cardWidth * 0.5 + 16, y: -39)
                cardBox.addChild(hintLabel)
            }

            cardNodes.append((cardBox, card))
        }
    }

    private func buildRerollButton() {
        rerollButton = SKShapeNode(rectOf: CGSize(width: 220, height: 42), cornerRadius: 12)
        rerollButton.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.16)
        rerollButton.fillColor = GamePalette.cardSurface
        rerollButton.strokeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : GamePalette.ringMetal
        rerollButton.lineWidth = 1.6
        addChild(rerollButton)

        rerollLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        rerollLabel.text = "↻ REROLL OPTIONS (\(remainingRerolls))"
        rerollLabel.fontSize = 12.5
        rerollLabel.fontColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
        rerollLabel.verticalAlignmentMode = .center
        rerollLabel.position = rerollButton.position
        addChild(rerollLabel)
    }

    func handleTap(at point: CGPoint) -> Bool {
        if rerollButton.contains(point), remainingRerolls > 0, let newPresentations = onRequestReroll?(), !newPresentations.isEmpty {
            remainingRerolls -= 1
            rerollLabel.text = "↻ REROLL OPTIONS (\(remainingRerolls))"
            rerollLabel.fontColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
            rerollButton.strokeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : GamePalette.ringMetal
            renderCards(newPresentations)
            return true
        }

        for entry in cardNodes {
            if entry.node.contains(point) {
                onSelectCard?(entry.card)
                return true
            }
        }
        return false
    }
}
