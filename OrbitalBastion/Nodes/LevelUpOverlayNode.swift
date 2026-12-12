import SpriteKit

struct DraftCardPresentation {
    let card: UpgradeCard
    let currentTier: Int
    let maxTier: Int
    let actionTag: String
    let actionColor: SKColor
    let headlineBonus: String
    let effectDetail: String
    let synergyHint: String?
    let synergyColor: SKColor
}

final class LevelUpOverlayNode: SKNode {
    var onSelectCard: ((UpgradeCard) -> Void)?
    var onRequestReroll: (() -> [DraftCardPresentation])?

    private var cardNodes: [(node: SKShapeNode, card: UpgradeCard)] = []
    private var rerollButton: SKShapeNode!
    private var rerollLabel: SKLabelNode!
    private var rerollIcon: SKShapeNode!
    private var remainingRerolls: Int
    private let sceneSize: CGSize

    init(sceneSize: CGSize, level: Int, presentations: [DraftCardPresentation], remainingRerolls: Int) {
        self.sceneSize = sceneSize
        self.remainingRerolls = remainingRerolls
        super.init()
        self.zPosition = 200

        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.86)
        dim.strokeColor = .clear
        addChild(dim)

        let headerTag = SKLabelNode(fontNamed: "Menlo-Bold")
        headerTag.text = "CORE LEVEL \(String(format: "%02d", level)) // HARDWARE PROTOCOL"
        headerTag.fontSize = 11
        headerTag.fontColor = GamePalette.cyanElectric
        headerTag.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.835)
        addChild(headerTag)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "SELECT TACTICAL UPGRADE"
        title.fontSize = 22
        title.fontColor = .white
        title.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.80)
        addChild(title)

        renderCards(presentations)
        buildRerollButton()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func renderCards(_ presentations: [DraftCardPresentation]) {
        cardNodes.forEach { $0.node.removeFromParent() }
        cardNodes.removeAll()

        let cardWidth: CGFloat = sceneSize.width - 40.0
        let cardHeight: CGFloat = 134.0
        let startY: CGFloat = sceneSize.height * 0.67
        let spacing: CGFloat = 148.0

        for (index, item) in presentations.enumerated() {
            let card = item.card
            let cardY = startY - CGFloat(index) * spacing
            let accent = card.category.badgeColor

            let cardBox = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 10)
            cardBox.position = CGPoint(x: sceneSize.width * 0.5, y: cardY)
            cardBox.fillColor = GamePalette.panelElevated
            cardBox.strokeColor = accent.withAlphaComponent(0.55)
            cardBox.lineWidth = 1.4
            addChild(cardBox)

            let leftStripe = SKShapeNode(rectOf: CGSize(width: 5.0, height: cardHeight - 16), cornerRadius: 2.5)
            leftStripe.position = CGPoint(x: -cardWidth * 0.5 + 8, y: 0)
            leftStripe.fillColor = accent
            leftStripe.strokeColor = .clear
            cardBox.addChild(leftStripe)

            let catLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            catLabel.text = "\(card.category.rawValue)  |  \(card.rarity.rawValue)"
            catLabel.fontSize = 9.5
            catLabel.fontColor = accent
            catLabel.horizontalAlignmentMode = .left
            catLabel.position = CGPoint(x: -cardWidth * 0.5 + 20, y: 42)
            cardBox.addChild(catLabel)

            let pillWidth: CGFloat = 118.0
            let pill = SKShapeNode(rectOf: CGSize(width: pillWidth, height: 19), cornerRadius: 4)
            pill.position = CGPoint(x: cardWidth * 0.5 - pillWidth * 0.5 - 12, y: 45)
            pill.fillColor = item.actionColor.withAlphaComponent(0.18)
            pill.strokeColor = item.actionColor
            pill.lineWidth = 1.1
            cardBox.addChild(pill)

            let pillLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            pillLabel.text = item.actionTag
            pillLabel.fontSize = 9.0
            pillLabel.fontColor = item.actionColor
            pillLabel.verticalAlignmentMode = .center
            pill.addChild(pillLabel)

            let nameLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            nameLabel.text = card.title
            nameLabel.fontSize = 17.5
            nameLabel.fontColor = .white
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -cardWidth * 0.5 + 20, y: 15)
            cardBox.addChild(nameLabel)

            if item.maxTier > 0 {
                let nextTier = min(item.maxTier, item.currentTier + 1)
                let segWidth: CGFloat = 16.0
                let segGap: CGFloat = 4.0
                let startSegX = cardWidth * 0.5 - 12 - CGFloat(item.maxTier) * (segWidth + segGap)

                for t in 1...item.maxTier {
                    let seg = SKShapeNode(rectOf: CGSize(width: segWidth, height: 7), cornerRadius: 1.5)
                    seg.position = CGPoint(x: startSegX + CGFloat(t - 1) * (segWidth + segGap) + segWidth * 0.5, y: 21)
                    if t <= item.currentTier {
                        seg.fillColor = GamePalette.solarGold
                        seg.strokeColor = GamePalette.solarGold
                    } else if t == nextTier {
                        seg.fillColor = GamePalette.cyanElectric
                        seg.strokeColor = GamePalette.cyanElectric
                    } else {
                        seg.fillColor = GamePalette.ringMetal
                        seg.strokeColor = GamePalette.ringMetal
                    }
                    cardBox.addChild(seg)
                }
            } else if !item.headlineBonus.isEmpty {
                let bonusChip = SKLabelNode(fontNamed: "Menlo-Bold")
                bonusChip.text = item.headlineBonus
                bonusChip.fontSize = 10.5
                bonusChip.fontColor = GamePalette.cyanElectric
                bonusChip.horizontalAlignmentMode = .right
                bonusChip.position = CGPoint(x: cardWidth * 0.5 - 14, y: 16)
                cardBox.addChild(bonusChip)
            }

            let dividerPath = CGMutablePath()
            dividerPath.move(to: CGPoint(x: -cardWidth * 0.5 + 20, y: 3))
            dividerPath.addLine(to: CGPoint(x: cardWidth * 0.5 - 14, y: 3))
            let divider = SKShapeNode(path: dividerPath)
            divider.strokeColor = SKColor.white.withAlphaComponent(0.10)
            divider.lineWidth = 1.0
            cardBox.addChild(divider)

            let descLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLabel.text = item.effectDetail
            descLabel.fontSize = 11.8
            descLabel.fontColor = SKColor(white: 0.92, alpha: 1.0)
            descLabel.horizontalAlignmentMode = .left
            descLabel.position = CGPoint(x: -cardWidth * 0.5 + 20, y: -17)
            cardBox.addChild(descLabel)

            if let hint = item.synergyHint {
                let hintLabel = SKLabelNode(fontNamed: "Menlo-Bold")
                hintLabel.text = hint
                hintLabel.fontSize = 9.5
                hintLabel.fontColor = item.synergyColor
                hintLabel.horizontalAlignmentMode = .left
                hintLabel.position = CGPoint(x: -cardWidth * 0.5 + 20, y: -43)
                cardBox.addChild(hintLabel)
            }

            cardNodes.append((cardBox, card))
        }
    }

    private func buildRerollButton() {
        rerollButton = SKShapeNode(rectOf: CGSize(width: 242, height: 42), cornerRadius: 8)
        rerollButton.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.145)
        rerollButton.fillColor = GamePalette.panelElevated
        rerollButton.strokeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : GamePalette.ringMetal
        rerollButton.lineWidth = 1.5
        addChild(rerollButton)

        let iconColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
        rerollIcon = TacticalIconFactory.make(.reloadCycle, size: 13, color: iconColor)
        rerollIcon.position = CGPoint(x: -96, y: 0)
        rerollButton.addChild(rerollIcon)

        rerollLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        rerollLabel.text = "RECALIBRATE DRAFT [\(remainingRerolls)]"
        rerollLabel.fontSize = 11.0
        rerollLabel.fontColor = iconColor
        rerollLabel.horizontalAlignmentMode = .left
        rerollLabel.verticalAlignmentMode = .center
        rerollLabel.position = CGPoint(x: -82, y: 0)
        rerollButton.addChild(rerollLabel)
    }

    func handleTap(at point: CGPoint) -> Bool {
        if rerollButton.contains(point), remainingRerolls > 0, let newPresentations = onRequestReroll?(), !newPresentations.isEmpty {
            remainingRerolls -= 1
            let activeColor = remainingRerolls > 0 ? GamePalette.cyanElectric : .gray
            rerollLabel.text = "RECALIBRATE DRAFT [\(remainingRerolls)]"
            rerollLabel.fontColor = activeColor
            rerollIcon.strokeColor = activeColor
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
