import SpriteKit
import UIKit

final class WorkshopOverlayNode: SKNode {
    private var upgradeButtons: [(type: MetaUpgradeType, node: SKShapeNode)] = []
    private var closeButton: SKShapeNode!
    private var shardLabel: SKLabelNode!
    private let panel: SKShapeNode
    private let panelWidth: CGFloat
    private let panelHeight: CGFloat

    var onClose: (() -> Void)?
    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    init(sceneSize: CGSize) {
        self.panelWidth = sceneSize.width - 32.0
        self.panelHeight = min(560.0, sceneSize.height * 0.78)
        self.panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 20)
        super.init()
        self.zPosition = 200

        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.88)
        dim.strokeColor = .clear
        addChild(dim)

        panel.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        panel.fillColor = GamePalette.cardSurface
        panel.strokeColor = GamePalette.solarGold.withAlphaComponent(0.75)
        panel.lineWidth = 2.0
        addChild(panel)

        rebuildContent()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func rebuildContent() {
        panel.removeAllChildren()
        upgradeButtons.removeAll()

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "ARMORY WORKSHOP"
        title.fontSize = 21
        title.fontColor = GamePalette.solarGold
        title.position = CGPoint(x: 0, y: panelHeight * 0.5 - 38)
        panel.addChild(title)

        let shardPill = SKShapeNode(rectOf: CGSize(width: 190, height: 30), cornerRadius: 15)
        shardPill.position = CGPoint(x: 0, y: panelHeight * 0.5 - 68)
        shardPill.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.15)
        shardPill.strokeColor = GamePalette.cyanElectric
        shardPill.lineWidth = 1.2
        panel.addChild(shardPill)

        shardLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shardLabel.text = "◈ AETHER SHARDS: \(SaveManager.shared.aetherShards)"
        shardLabel.fontSize = 12
        shardLabel.fontColor = GamePalette.cyanElectric
        shardLabel.verticalAlignmentMode = .center
        shardLabel.position = shardPill.position
        panel.addChild(shardLabel)

        let cardWidth = panelWidth - 28.0
        let cardHeight: CGFloat = 76.0
        let startY = panelHeight * 0.5 - 134.0

        for (idx, type) in MetaUpgradeType.allCases.enumerated() {
            let yPos = startY - CGFloat(idx) * (cardHeight + 10.0)
            let level = SaveManager.shared.metaLevel(for: type)
            let isMaxed = level >= type.maxLevel
            let cost = type.costForNextLevel(currentLevel: level)
            let canAfford = !isMaxed && SaveManager.shared.aetherShards >= cost

            let row = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 12)
            row.position = CGPoint(x: 0, y: yPos)
            row.fillColor = SKColor.black.withAlphaComponent(0.45)
            row.strokeColor = isMaxed ? GamePalette.emeraldPassive : (canAfford ? GamePalette.solarGold : GamePalette.ringMetal)
            row.lineWidth = 1.4
            panel.addChild(row)

            let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            nameLbl.text = "\(type.title)  [LV \(level)/\(type.maxLevel)]"
            nameLbl.fontSize = 13
            nameLbl.fontColor = .white
            nameLbl.horizontalAlignmentMode = .left
            nameLbl.position = CGPoint(x: -cardWidth * 0.5 + 14, y: 12)
            row.addChild(nameLbl)

            let descLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            descLbl.text = type.benefitDescription
            descLbl.fontSize = 11
            descLbl.fontColor = SKColor.lightGray
            descLbl.horizontalAlignmentMode = .left
            descLbl.position = CGPoint(x: -cardWidth * 0.5 + 14, y: -12)
            row.addChild(descLbl)

            let btnWidth: CGFloat = 86.0
            let buyBtn = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 36), cornerRadius: 18)
            buyBtn.position = CGPoint(x: cardWidth * 0.5 - btnWidth * 0.5 - 12, y: 0)
            buyBtn.fillColor = isMaxed
                ? GamePalette.emeraldPassive.withAlphaComponent(0.20)
                : (canAfford ? GamePalette.solarGold.withAlphaComponent(0.25) : GamePalette.ringMetal.withAlphaComponent(0.25))
            buyBtn.strokeColor = isMaxed ? GamePalette.emeraldPassive : (canAfford ? GamePalette.solarGold : .gray)
            buyBtn.lineWidth = 1.4
            row.addChild(buyBtn)

            let buyLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            buyLbl.text = isMaxed ? "MAXED" : "◈ \(cost)"
            buyLbl.fontSize = 11.5
            buyLbl.fontColor = isMaxed ? GamePalette.emeraldPassive : (canAfford ? GamePalette.solarGold : .gray)
            buyLbl.verticalAlignmentMode = .center
            buyBtn.addChild(buyLbl)

            upgradeButtons.append((type: type, node: buyBtn))
        }

        closeButton = SKShapeNode(rectOf: CGSize(width: panelWidth - 40, height: 42), cornerRadius: 21)
        closeButton.position = CGPoint(x: 0, y: -panelHeight * 0.5 + 36)
        closeButton.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.20)
        closeButton.strokeColor = GamePalette.cyanElectric
        closeButton.lineWidth = 1.6
        panel.addChild(closeButton)

        let closeLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        closeLbl.text = "BACK TO COMMAND DECK"
        closeLbl.fontSize = 13
        closeLbl.fontColor = GamePalette.cyanElectric
        closeLbl.verticalAlignmentMode = .center
        closeButton.addChild(closeLbl)
    }

    func handleTap(at sceneLocation: CGPoint) -> Bool {
        let localInPanel = panel.convert(sceneLocation, from: self)
        if closeButton.contains(localInPanel) {
            onClose?()
            return true
        }

        for entry in upgradeButtons {
            guard let row = entry.node.parent else { continue }
            let localInRow = row.convert(sceneLocation, from: self)
            if entry.node.contains(localInRow) {
                if SaveManager.shared.purchaseMetaUpgrade(entry.type) {
                    haptic.impactOccurred()
                    SoundEngine.shared.play(.levelUp)
                    rebuildContent()
                }
                return true
            }
        }
        return false
    }
}
