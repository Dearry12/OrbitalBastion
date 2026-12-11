import SpriteKit
import UIKit

struct StageInfo {
    let id: Int
    let title: String
    let subtitle: String
    let enemyScale: CGFloat
}

enum StageCatalog {
    static let stages: [StageInfo] = [
        StageInfo(id: 1, title: "SECTOR 01: AETHER RIM", subtitle: "Standard Threat • 5 Waves", enemyScale: 1.0),
        StageInfo(id: 2, title: "SECTOR 02: NEBULA RIFT", subtitle: "Armored Vanguard • +25% HP", enemyScale: 1.25),
        StageInfo(id: 3, title: "SECTOR 03: ECLIPSE CORE", subtitle: "Apex Onslaught • +55% HP", enemyScale: 1.55)
    ]
}

final class MainMenuScene: SKScene {
    private var selectedStageIndex: Int = 0
    private var stageCards: [SKShapeNode] = []
    private var deployButton: SKShapeNode!
    private var workshopButton: SKShapeNode!
    private var sfxButton: SKShapeNode!
    private var sfxLabel: SKLabelNode!
    private var shardBadgeLabel: SKLabelNode!
    private var workshopOverlay: WorkshopOverlayNode?

    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian
        buildHeader()
        buildCenterShowcase()
        buildStageSelector()
        buildBottomActions()
    }

    private func buildHeader() {
        let safeTop = max(view?.safeAreaInsets.top ?? 58.0, 58.0)

        // Top Bar: Aether Shards (Left) & SFX Toggle (Right)
        let shardPill = SKShapeNode(rectOf: CGSize(width: 150, height: 30), cornerRadius: 15)
        shardPill.position = CGPoint(x: 92, y: size.height - safeTop - 16)
        shardPill.fillColor = GamePalette.cardSurface
        shardPill.strokeColor = GamePalette.solarGold.withAlphaComponent(0.75)
        shardPill.lineWidth = 1.2
        addChild(shardPill)

        shardBadgeLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shardBadgeLabel.text = "◈ \(SaveManager.shared.aetherShards) SHARDS"
        shardBadgeLabel.fontSize = 11.5
        shardBadgeLabel.fontColor = GamePalette.solarGold
        shardBadgeLabel.verticalAlignmentMode = .center
        shardBadgeLabel.position = shardPill.position
        addChild(shardBadgeLabel)

        sfxButton = SKShapeNode(rectOf: CGSize(width: 92, height: 30), cornerRadius: 15)
        sfxButton.position = CGPoint(x: size.width - 62, y: size.height - safeTop - 16)
        sfxButton.fillColor = GamePalette.cardSurface
        sfxButton.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.7)
        sfxButton.lineWidth = 1.2
        addChild(sfxButton)

        sfxLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        sfxLabel.text = SaveManager.shared.isSFXMuted ? "SFX: OFF" : "SFX: ON"
        sfxLabel.fontSize = 11
        sfxLabel.fontColor = SaveManager.shared.isSFXMuted ? .gray : GamePalette.cyanElectric
        sfxLabel.verticalAlignmentMode = .center
        sfxLabel.position = sfxButton.position
        addChild(sfxLabel)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "ORBITAL BASTION"
        title.fontSize = 28
        title.fontColor = .white
        title.position = CGPoint(x: size.width * 0.5, y: size.height - safeTop - 58)
        addChild(title)

        let tagline = SKLabelNode(fontNamed: "AvenirNext-Medium")
        tagline.text = "TACTICAL RING DEFENSE"
        tagline.fontSize = 12
        tagline.fontColor = GamePalette.cyanElectric
        tagline.position = CGPoint(x: size.width * 0.5, y: size.height - safeTop - 80)
        addChild(tagline)

        let stats = SKLabelNode(fontNamed: "AvenirNext-Bold")
        stats.text = "BEST SCORE: \(SaveManager.shared.bestScore)   •   SLAIN: \(SaveManager.shared.totalKills)"
        stats.fontSize = 11
        stats.fontColor = SKColor.lightGray
        stats.position = CGPoint(x: size.width * 0.5, y: size.height - safeTop - 102)
        addChild(stats)
    }

    private func buildCenterShowcase() {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.64)

        let previewRing = OrbitalRingNode(radius: 74.0)
        previewRing.position = center
        previewRing.setScale(0.78)
        previewRing.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 14.0)))
        addChild(previewRing)

        let previewKeeper = KeeperNode()
        previewKeeper.position = center
        previewKeeper.setScale(0.84)
        addChild(previewKeeper)
    }

    private func buildStageSelector() {
        let unlocked = SaveManager.shared.unlockedStageCount
        let startY = size.height * 0.45

        for (index, stage) in StageCatalog.stages.enumerated() {
            let isUnlocked = stage.id <= unlocked
            let cardWidth = size.width - 44.0
            let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: 60), cornerRadius: 14)
            card.position = CGPoint(x: size.width * 0.5, y: startY - CGFloat(index) * 70.0)
            card.fillColor = GamePalette.cardSurface
            card.strokeColor = (index == selectedStageIndex) ? GamePalette.cyanElectric : GamePalette.ringMetal
            card.lineWidth = (index == selectedStageIndex) ? 2.2 : 1.2
            card.alpha = isUnlocked ? 1.0 : 0.48
            addChild(card)
            stageCards.append(card)

            let title = SKLabelNode(fontNamed: "AvenirNext-Bold")
            title.text = isUnlocked ? stage.title : "🔒 \(stage.title)"
            title.fontSize = 13.5
            title.fontColor = .white
            title.horizontalAlignmentMode = .left
            title.position = CGPoint(x: -cardWidth * 0.5 + 16, y: 6)
            card.addChild(title)

            let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
            sub.text = stage.subtitle
            sub.fontSize = 11
            sub.fontColor = SKColor.lightGray
            sub.horizontalAlignmentMode = .left
            sub.position = CGPoint(x: -cardWidth * 0.5 + 16, y: -14)
            card.addChild(sub)

            let stars = SaveManager.shared.starsForStage(stage.id)
            let starStr = String(repeating: "★", count: stars) + String(repeating: "☆", count: max(0, 3 - stars))
            let starLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
            starLabel.text = starStr
            starLabel.fontSize = 14
            starLabel.fontColor = GamePalette.solarGold
            starLabel.horizontalAlignmentMode = .right
            starLabel.position = CGPoint(x: cardWidth * 0.5 - 16, y: -5)
            card.addChild(starLabel)
        }
    }

    private func buildBottomActions() {
        let btnWidth = size.width - 56.0

        workshopButton = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 44), cornerRadius: 22)
        workshopButton.position = CGPoint(x: size.width * 0.5, y: 152.0)
        workshopButton.fillColor = GamePalette.solarGold.withAlphaComponent(0.16)
        workshopButton.strokeColor = GamePalette.solarGold
        workshopButton.lineWidth = 1.6
        addChild(workshopButton)

        let workshopLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        workshopLabel.text = "⚙ ARMORY WORKSHOP (UPGRADES)"
        workshopLabel.fontSize = 13
        workshopLabel.fontColor = GamePalette.solarGold
        workshopLabel.verticalAlignmentMode = .center
        workshopLabel.position = workshopButton.position
        addChild(workshopLabel)

        deployButton = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 52), cornerRadius: 26)
        deployButton.position = CGPoint(x: size.width * 0.5, y: 90.0)
        deployButton.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.24)
        deployButton.strokeColor = GamePalette.cyanElectric
        deployButton.lineWidth = 2.0
        addChild(deployButton)

        let deployLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        deployLabel.text = "DEPLOY BASTION"
        deployLabel.fontSize = 16
        deployLabel.fontColor = GamePalette.cyanElectric
        deployLabel.verticalAlignmentMode = .center
        deployLabel.position = deployButton.position
        addChild(deployLabel)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if let workshop = workshopOverlay {
            _ = workshop.handleTap(at: location)
            return
        }

        if sfxButton.contains(location) {
            SaveManager.shared.isSFXMuted.toggle()
            sfxLabel.text = SaveManager.shared.isSFXMuted ? "SFX: OFF" : "SFX: ON"
            sfxLabel.fontColor = SaveManager.shared.isSFXMuted ? .gray : GamePalette.cyanElectric
            haptic.impactOccurred()
            return
        }

        if workshopButton.contains(location) {
            haptic.impactOccurred()
            let overlay = WorkshopOverlayNode(sceneSize: size)
            overlay.onClose = { [weak self] in
                self?.workshopOverlay?.removeFromParent()
                self?.workshopOverlay = nil
                self?.shardBadgeLabel.text = "◈ \(SaveManager.shared.aetherShards) SHARDS"
            }
            workshopOverlay = overlay
            addChild(overlay)
            return
        }

        for (index, card) in stageCards.enumerated() {
            if card.contains(location) && StageCatalog.stages[index].id <= SaveManager.shared.unlockedStageCount {
                selectedStageIndex = index
                haptic.impactOccurred()
                for (i, c) in stageCards.enumerated() {
                    c.strokeColor = (i == selectedStageIndex) ? GamePalette.cyanElectric : GamePalette.ringMetal
                    c.lineWidth = (i == selectedStageIndex) ? 2.2 : 1.2
                }
                return
            }
        }

        if deployButton.contains(location) {
            haptic.impactOccurred()
            let gameScene = GameScene(size: size)
            gameScene.scaleMode = .aspectFill
            gameScene.selectedStage = StageCatalog.stages[selectedStageIndex]
            view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.35))
        }
    }
}
