import SpriteKit
import UIKit

struct StageInfo {
    let id: Int
    let title: String
    let subtitle: String
    let threatTag: String
    let accentColor: SKColor
    let enemyScale: CGFloat
}

enum StageCatalog {
    static let stages: [StageInfo] = [
        StageInfo(id: 1, title: "SECTOR 01 // AETHER RIM", subtitle: "15 Waves • Bosses W5 / W10 / W15 • 3-Star Req: ≥80% HP", threatTag: "STANDARD", accentColor: GamePalette.cyanElectric, enemyScale: 1.0),
        StageInfo(id: 2, title: "SECTOR 02 // NEBULA RIFT", subtitle: "15 Waves • +25% Hostile Armor • 3-Star Req: ≥80% HP", threatTag: "VETERAN", accentColor: GamePalette.solarGold, enemyScale: 1.25),
        StageInfo(id: 3, title: "SECTOR 03 // ECLIPSE CORE", subtitle: "15 Waves • +55% Apex Onslaught • 3-Star Req: ≥80% HP", threatTag: "NIGHTMARE", accentColor: GamePalette.crimsonAlert, enemyScale: 1.55)
    ]
}

final class MainMenuScene: SKScene {
    private var selectedStageIndex: Int = 0
    private var stageCards: [SKShapeNode] = []
    private var deployButton: SKShapeNode!
    private var workshopButton: SKShapeNode!
    private var codexButton: SKShapeNode!
    private var sfxButton: SKShapeNode!
    private var sfxLabel: SKLabelNode!
    private var shardBadgeLabel: SKLabelNode!

    private var workshopOverlay: WorkshopOverlayNode?
    private var fusionCodexOverlay: SKNode?

    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian
        buildTacticalBackdrop()
        buildTopTelemetryBar()
        buildHeroShowcase()
        buildStageSelector()
        buildBottomCommandDeck()
    }

    private func buildTacticalBackdrop() {
        let step: CGFloat = 44.0
        let gridPath = CGMutablePath()
        var x: CGFloat = 0
        while x <= size.width {
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x, y: size.height))
            x += step
        }
        var y: CGFloat = 0
        while y <= size.height {
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: size.width, y: y))
            y += step
        }
        let gridNode = SKShapeNode(path: gridPath)
        gridNode.strokeColor = GamePalette.radarLine.withAlphaComponent(0.18)
        gridNode.lineWidth = 0.8
        gridNode.zPosition = 0
        addChild(gridNode)

        let showcaseCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.655)
        for (idx, radius) in [94.0, 136.0, 180.0].enumerated() {
            let orbit = SKShapeNode(circleOfRadius: radius)
            orbit.position = showcaseCenter
            orbit.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.16 - CGFloat(idx) * 0.03)
            orbit.lineWidth = 1.0
            orbit.fillColor = .clear
            orbit.zPosition = 1
            addChild(orbit)
        }

        let axisPath = CGMutablePath()
        axisPath.move(to: CGPoint(x: showcaseCenter.x - 195, y: showcaseCenter.y))
        axisPath.addLine(to: CGPoint(x: showcaseCenter.x + 195, y: showcaseCenter.y))
        axisPath.move(to: CGPoint(x: showcaseCenter.x, y: showcaseCenter.y - 125))
        axisPath.addLine(to: CGPoint(x: showcaseCenter.x, y: showcaseCenter.y + 125))
        let axis = SKShapeNode(path: axisPath)
        axis.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.12)
        axis.lineWidth = 1.0
        axis.zPosition = 1
        addChild(axis)
    }

    private func buildTopTelemetryBar() {
        let safeTop = max(view?.safeAreaInsets.top ?? 58.0, 58.0)
        let topY = size.height - safeTop - 16.0

        // Shards Module (Left) with Vector Diamond Icon
        let shardBox = SKShapeNode(rectOf: CGSize(width: 162, height: 32), cornerRadius: 8)
        shardBox.position = CGPoint(x: 97, y: topY)
        shardBox.fillColor = GamePalette.panelElevated
        shardBox.strokeColor = GamePalette.solarGold.withAlphaComponent(0.75)
        shardBox.lineWidth = 1.2
        shardBox.zPosition = 10
        addChild(shardBox)

        let shardIcon = TacticalIconFactory.make(.shardDiamond, size: 13, color: GamePalette.solarGold)
        shardIcon.position = CGPoint(x: -62, y: 0)
        shardBox.addChild(shardIcon)

        shardBadgeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        shardBadgeLabel.text = "\(SaveManager.shared.aetherShards) SHARDS"
        shardBadgeLabel.fontSize = 11.0
        shardBadgeLabel.fontColor = GamePalette.solarGold
        shardBadgeLabel.horizontalAlignmentMode = .left
        shardBadgeLabel.verticalAlignmentMode = .center
        shardBadgeLabel.position = CGPoint(x: -48, y: 0)
        shardBox.addChild(shardBadgeLabel)

        // Audio Toggle Module (Right)
        sfxButton = SKShapeNode(rectOf: CGSize(width: 102, height: 32), cornerRadius: 8)
        sfxButton.position = CGPoint(x: size.width - 67, y: topY)
        sfxButton.fillColor = GamePalette.panelElevated
        sfxButton.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.65)
        sfxButton.lineWidth = 1.2
        sfxButton.zPosition = 10
        addChild(sfxButton)

        sfxLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        sfxLabel.text = SaveManager.shared.isSFXMuted ? "AUDIO: OFF" : "AUDIO: ON"
        sfxLabel.fontSize = 10.5
        sfxLabel.fontColor = SaveManager.shared.isSFXMuted ? .gray : GamePalette.cyanElectric
        sfxLabel.verticalAlignmentMode = .center
        sfxLabel.position = sfxButton.position
        sfxLabel.zPosition = 11
        addChild(sfxLabel)

        // Title Block
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "ORBITAL BASTION"
        title.fontSize = 28
        title.fontColor = .white
        title.position = CGPoint(x: size.width * 0.5, y: topY - 46)
        title.zPosition = 10
        addChild(title)

        let tagline = SKLabelNode(fontNamed: "Menlo-Bold")
        tagline.text = "TACTICAL RING DEFENSE // 15-WAVE PROTOCOL"
        tagline.fontSize = 9.8
        tagline.fontColor = GamePalette.cyanElectric
        tagline.position = CGPoint(x: size.width * 0.5, y: topY - 64)
        tagline.zPosition = 10
        addChild(tagline)
    }

    private func buildHeroShowcase() {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.655)

        let previewRing = OrbitalRingNode(radius: 74.0)
        previewRing.position = center
        previewRing.setScale(0.76)
        previewRing.zPosition = 5
        previewRing.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 16.0)))
        addChild(previewRing)

        let previewKeeper = KeeperNode()
        previewKeeper.position = center
        previewKeeper.setScale(0.84)
        previewKeeper.zPosition = 6
        addChild(previewKeeper)

        let rankName = computePilotRank(kills: SaveManager.shared.totalKills)
        let recordBar = SKShapeNode(rectOf: CGSize(width: size.width - 40, height: 28), cornerRadius: 7)
        recordBar.position = CGPoint(x: size.width * 0.5, y: size.height * 0.538)
        recordBar.fillColor = GamePalette.panelElevated
        recordBar.strokeColor = GamePalette.ringMetal
        recordBar.lineWidth = 1.1
        recordBar.zPosition = 8
        addChild(recordBar)

        let stats = SKLabelNode(fontNamed: "Menlo-Bold")
        stats.text = "RANK: \(rankName)  |  BEST: \(SaveManager.shared.bestScore)  |  SLAIN: \(SaveManager.shared.totalKills)"
        stats.fontSize = 9.6
        stats.fontColor = SKColor(white: 0.88, alpha: 1.0)
        stats.verticalAlignmentMode = .center
        stats.position = recordBar.position
        stats.zPosition = 9
        addChild(stats)
    }

    private func computePilotRank(kills: Int) -> String {
        switch kills {
        case 0..<50:    return "CADET"
        case 50..<200:  return "SENTINEL"
        case 200..<500: return "VANGUARD"
        default:        return "GRAND WARDEN"
        }
    }

    private func buildStageSelector() {
        let unlocked = SaveManager.shared.unlockedStageCount
        let startY = size.height * 0.456
        stageCards.removeAll()

        for (index, stage) in StageCatalog.stages.enumerated() {
            let isUnlocked = stage.id <= unlocked
            let isSelected = (index == selectedStageIndex)
            let cardWidth = size.width - 40.0

            let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: 64), cornerRadius: 10)
            card.position = CGPoint(x: size.width * 0.5, y: startY - CGFloat(index) * 73.0)
            card.fillColor = isSelected ? GamePalette.panelElevated : GamePalette.cardSurface.withAlphaComponent(0.75)
            card.strokeColor = isSelected ? stage.accentColor : GamePalette.ringMetal
            card.lineWidth = isSelected ? 2.0 : 1.1
            card.alpha = isUnlocked ? 1.0 : 0.45
            card.zPosition = 10
            addChild(card)
            stageCards.append(card)

            let accentBar = SKShapeNode(rectOf: CGSize(width: 4.5, height: 46), cornerRadius: 2.0)
            accentBar.position = CGPoint(x: -cardWidth * 0.5 + 8, y: 0)
            accentBar.fillColor = stage.accentColor
            accentBar.strokeColor = .clear
            card.addChild(accentBar)

            let threatPill = SKShapeNode(rectOf: CGSize(width: 76, height: 18), cornerRadius: 4)
            threatPill.position = CGPoint(x: cardWidth * 0.5 - 50, y: 14)
            threatPill.fillColor = stage.accentColor.withAlphaComponent(0.16)
            threatPill.strokeColor = stage.accentColor.withAlphaComponent(0.75)
            threatPill.lineWidth = 1.0
            card.addChild(threatPill)

            let threatLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            threatLbl.text = stage.threatTag
            threatLbl.fontSize = 8.2
            threatLbl.fontColor = stage.accentColor
            threatLbl.verticalAlignmentMode = .center
            threatLbl.position = threatPill.position
            card.addChild(threatLbl)

            let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            title.text = isUnlocked ? stage.title : "LOCKED // \(stage.title)"
            title.fontSize = 13.5
            title.fontColor = .white
            title.horizontalAlignmentMode = .left
            title.position = CGPoint(x: -cardWidth * 0.5 + 20, y: 8)
            card.addChild(title)

            let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
            sub.text = stage.subtitle
            sub.fontSize = 9.8
            sub.fontColor = SKColor(white: 0.78, alpha: 1.0)
            sub.horizontalAlignmentMode = .left
            sub.position = CGPoint(x: -cardWidth * 0.5 + 20, y: -14)
            card.addChild(sub)

            // Vector 5-Point Star Rating Badges (Right Bottom)
            let stars = SaveManager.shared.starsForStage(stage.id)
            for s in 0..<3 {
                let isFilled = s < stars
                let starIcon = TacticalIconFactory.make(.starBadge(filled: isFilled), size: 12.5, color: GamePalette.solarGold)
                starIcon.position = CGPoint(x: cardWidth * 0.5 - 46.0 + CGFloat(s) * 15.0, y: -12)
                card.addChild(starIcon)
            }
        }
    }

    private func buildBottomCommandDeck() {
        let totalWidth = size.width - 40.0
        let gap: CGFloat = 10.0
        let halfWidth = (totalWidth - gap) * 0.5

        // Left Secondary Button: Armory Workshop
        workshopButton = SKShapeNode(rectOf: CGSize(width: halfWidth, height: 44), cornerRadius: 9)
        workshopButton.position = CGPoint(x: 20.0 + halfWidth * 0.5, y: 146.0)
        workshopButton.fillColor = GamePalette.panelElevated
        workshopButton.strokeColor = GamePalette.solarGold
        workshopButton.lineWidth = 1.4
        workshopButton.zPosition = 10
        addChild(workshopButton)

        let gearIcon = TacticalIconFactory.make(.gearCog, size: 13, color: GamePalette.solarGold)
        gearIcon.position = CGPoint(x: -halfWidth * 0.5 + 20, y: 0)
        workshopButton.addChild(gearIcon)

        let workshopLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        workshopLabel.text = "ARMORY UPGRADES"
        workshopLabel.fontSize = 10.2
        workshopLabel.fontColor = GamePalette.solarGold
        workshopLabel.horizontalAlignmentMode = .left
        workshopLabel.verticalAlignmentMode = .center
        workshopLabel.position = CGPoint(x: -halfWidth * 0.5 + 33, y: 0)
        workshopButton.addChild(workshopLabel)

        // Right Secondary Button: Fusion Recipe Codex
        codexButton = SKShapeNode(rectOf: CGSize(width: halfWidth, height: 44), cornerRadius: 9)
        codexButton.position = CGPoint(x: size.width - 20.0 - halfWidth * 0.5, y: 146.0)
        codexButton.fillColor = GamePalette.panelElevated
        codexButton.strokeColor = GamePalette.epicAmethyst
        codexButton.lineWidth = 1.4
        codexButton.zPosition = 10
        addChild(codexButton)

        let boltIcon = TacticalIconFactory.make(.fusionBolt, size: 13, color: GamePalette.epicAmethyst)
        boltIcon.position = CGPoint(x: -halfWidth * 0.5 + 22, y: 0)
        codexButton.addChild(boltIcon)

        let codexLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        codexLabel.text = "FUSION RECIPES"
        codexLabel.fontSize = 10.2
        codexLabel.fontColor = GamePalette.epicAmethyst
        codexLabel.horizontalAlignmentMode = .left
        codexLabel.verticalAlignmentMode = .center
        codexLabel.position = CGPoint(x: -halfWidth * 0.5 + 35, y: 0)
        codexButton.addChild(codexLabel)

        // Primary Deploy Action Button
        deployButton = SKShapeNode(rectOf: CGSize(width: totalWidth, height: 54), cornerRadius: 11)
        deployButton.position = CGPoint(x: size.width * 0.5, y: 84.0)
        deployButton.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.24)
        deployButton.strokeColor = GamePalette.cyanElectric
        deployButton.lineWidth = 2.0
        deployButton.zPosition = 10
        addChild(deployButton)

        let playIcon = TacticalIconFactory.make(.playArrow, size: 14, color: .white)
        playIcon.position = CGPoint(x: -116, y: 0)
        deployButton.addChild(playIcon)

        let deployLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        deployLabel.text = "DEPLOY ORBITAL BASTION"
        deployLabel.fontSize = 15.5
        deployLabel.fontColor = .white
        deployLabel.horizontalAlignmentMode = .left
        deployLabel.verticalAlignmentMode = .center
        deployLabel.position = CGPoint(x: -100, y: 0)
        deployButton.addChild(deployLabel)
    }

    // MARK: - Fusion Recipe Codex Modal
    private func presentFusionCodex() {
        guard fusionCodexOverlay == nil else { return }
        let overlay = SKNode()
        overlay.zPosition = 220

        let dim = SKShapeNode(rectOf: size)
        dim.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.90)
        dim.strokeColor = .clear
        overlay.addChild(dim)

        let panelW = size.width - 36.0
        let panelH: CGFloat = 430.0
        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 12)
        panel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        panel.fillColor = GamePalette.panelElevated
        panel.strokeColor = GamePalette.epicAmethyst
        panel.lineWidth = 1.8
        overlay.addChild(panel)

        let tag = SKLabelNode(fontNamed: "Menlo-Bold")
        tag.text = "HARDWARE DATABASE // 2-TO-1 MERGE"
        tag.fontSize = 10
        tag.fontColor = GamePalette.cyanElectric
        tag.position = CGPoint(x: 0, y: panelH * 0.5 - 30)
        panel.addChild(tag)

        let header = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        header.text = "WEAPON FUSION RECIPES"
        header.fontSize = 20
        header.fontColor = .white
        header.position = CGPoint(x: 0, y: panelH * 0.5 - 56)
        panel.addChild(header)

        let recipes: [(title: String, formula: String, effect: String, accent: SKColor)] = [
            (
                "PRISMATIC ANNIHILATOR",
                "Solar Laser [T3]  +  Cryo Frost [T3]  ->  1 Merged Module",
                "Fires a 3-Bounce Crystal Beam that freezes targets & triggers Shatter AoE. Frees 1 Ring Slot!",
                GamePalette.frostIce
            ),
            (
                "BASTION AEGIS CANNON",
                "Aegis Shield [T3]  +  Rapid Gatling [T3]  ->  1 Merged Module",
                "Wide Golden Shield + 3-Way Ricochet Gatling. Parrying fires a 5-shell Counter-Volley! Frees 1 Slot!",
                GamePalette.solarGold
            )
        ]

        for (idx, r) in recipes.enumerated() {
            let boxY = 54.0 - CGFloat(idx) * 134.0
            let box = SKShapeNode(rectOf: CGSize(width: panelW - 28, height: 116), cornerRadius: 9)
            box.position = CGPoint(x: 0, y: boxY)
            box.fillColor = GamePalette.cardSurface
            box.strokeColor = r.accent.withAlphaComponent(0.75)
            box.lineWidth = 1.4
            panel.addChild(box)

            let bolt = TacticalIconFactory.make(.fusionBolt, size: 14, color: r.accent)
            bolt.position = CGPoint(x: -(panelW - 28) * 0.5 + 22, y: 37)
            box.addChild(bolt)

            let rTitle = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            rTitle.text = r.title
            rTitle.fontSize = 15
            rTitle.fontColor = r.accent
            rTitle.horizontalAlignmentMode = .left
            rTitle.position = CGPoint(x: -(panelW - 28) * 0.5 + 36, y: 32)
            box.addChild(rTitle)

            let rForm = SKLabelNode(fontNamed: "Menlo-Bold")
            rForm.text = r.formula
            rForm.fontSize = 9.5
            rForm.fontColor = .white
            rForm.horizontalAlignmentMode = .left
            rForm.position = CGPoint(x: -(panelW - 28) * 0.5 + 14, y: 12)
            box.addChild(rForm)

            let rDesc = SKLabelNode(fontNamed: "AvenirNext-Medium")
            rDesc.text = r.effect
            rDesc.fontSize = 10.5
            rDesc.fontColor = SKColor(white: 0.85, alpha: 1.0)
            rDesc.numberOfLines = 2
            rDesc.preferredMaxLayoutWidth = panelW - 56
            rDesc.horizontalAlignmentMode = .left
            rDesc.verticalAlignmentMode = .top
            rDesc.position = CGPoint(x: -(panelW - 28) * 0.5 + 14, y: -4)
            box.addChild(rDesc)
        }

        let closeHint = SKLabelNode(fontNamed: "Menlo-Bold")
        closeHint.text = "[ TAP ANYWHERE TO CLOSE DATABASE ]"
        closeHint.fontSize = 11
        closeHint.fontColor = GamePalette.cyanElectric
        closeHint.position = CGPoint(x: 0, y: -panelH * 0.5 + 26)
        panel.addChild(closeHint)

        fusionCodexOverlay = overlay
        addChild(overlay)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if fusionCodexOverlay != nil {
            fusionCodexOverlay?.removeFromParent()
            fusionCodexOverlay = nil
            haptic.impactOccurred()
            return
        }

        if let workshop = workshopOverlay {
            _ = workshop.handleTap(at: location)
            return
        }

        if sfxButton.contains(location) {
            SaveManager.shared.isSFXMuted.toggle()
            sfxLabel.text = SaveManager.shared.isSFXMuted ? "AUDIO: OFF" : "AUDIO: ON"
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
                self?.shardBadgeLabel.text = "\(SaveManager.shared.aetherShards) SHARDS"
            }
            workshopOverlay = overlay
            addChild(overlay)
            return
        }

        if codexButton.contains(location) {
            haptic.impactOccurred()
            presentFusionCodex()
            return
        }

        for (index, card) in stageCards.enumerated() {
            if card.contains(location) && StageCatalog.stages[index].id <= SaveManager.shared.unlockedStageCount {
                selectedStageIndex = index
                haptic.impactOccurred()
                for (i, c) in stageCards.enumerated() {
                    let stage = StageCatalog.stages[i]
                    let isSel = (i == selectedStageIndex)
                    c.fillColor = isSel ? GamePalette.panelElevated : GamePalette.cardSurface.withAlphaComponent(0.75)
                    c.strokeColor = isSel ? stage.accentColor : GamePalette.ringMetal
                    c.lineWidth = isSel ? 2.0 : 1.1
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
