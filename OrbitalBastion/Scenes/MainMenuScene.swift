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
        StageInfo(id: 1, title: "SECTOR 01: AETHER RIM", subtitle: "15 Waves • Bosses at W5 / W10 / W15", threatTag: "STANDARD", accentColor: GamePalette.cyanElectric, enemyScale: 1.0),
        StageInfo(id: 2, title: "SECTOR 02: NEBULA RIFT", subtitle: "15 Waves • Armored Vanguard (+25% HP)", threatTag: "VETERAN", accentColor: GamePalette.solarGold, enemyScale: 1.25),
        StageInfo(id: 3, title: "SECTOR 03: ECLIPSE CORE", subtitle: "15 Waves • Apex Onslaught (+55% HP)", threatTag: "NIGHTMARE", accentColor: GamePalette.crimsonAlert, enemyScale: 1.55)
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
        buildAnimatedBackdrop()
        buildTopStatusBar()
        buildHeroShowcase()
        buildStageSelector()
        buildBottomActions()
    }

    private func buildAnimatedBackdrop() {
        // Subtle Deep-Space Starfield
        for _ in 0..<42 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.9...2.1))
            star.position = CGPoint(x: CGFloat.random(in: 12...(size.width - 12)), y: CGFloat.random(in: 40...(size.height - 40)))
            star.fillColor = (Bool.random() ? GamePalette.cyanElectric : .white).withAlphaComponent(CGFloat.random(in: 0.18...0.55))
            star.strokeColor = .clear
            star.zPosition = 0
            addChild(star)

            let duration = Double.random(in: 1.4...3.2)
            star.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.12, duration: duration),
                SKAction.fadeAlpha(to: 0.65, duration: duration)
            ])))
        }

        // Ambient Orbital Horizon Rings behind Hero
        let showcaseCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.66)
        for (idx, radius) in [96.0, 134.0, 172.0].enumerated() {
            let orbit = SKShapeNode(circleOfRadius: radius)
            orbit.position = showcaseCenter
            orbit.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.12 - CGFloat(idx) * 0.025)
            orbit.lineWidth = 1.1
            orbit.fillColor = .clear
            orbit.zPosition = 1
            addChild(orbit)
        }
    }

    private func buildTopStatusBar() {
        let safeTop = max(view?.safeAreaInsets.top ?? 58.0, 58.0)
        let topY = size.height - safeTop - 16.0

        // Shards Pill (Left)
        let shardPill = SKShapeNode(rectOf: CGSize(width: 158, height: 32), cornerRadius: 16)
        shardPill.position = CGPoint(x: 95, y: topY)
        shardPill.fillColor = GamePalette.cardSurface
        shardPill.strokeColor = GamePalette.solarGold.withAlphaComponent(0.80)
        shardPill.lineWidth = 1.3
        shardPill.zPosition = 10
        addChild(shardPill)

        shardBadgeLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shardBadgeLabel.text = "◈ \(SaveManager.shared.aetherShards) SHARDS"
        shardBadgeLabel.fontSize = 11.5
        shardBadgeLabel.fontColor = GamePalette.solarGold
        shardBadgeLabel.verticalAlignmentMode = .center
        shardBadgeLabel.position = shardPill.position
        shardBadgeLabel.zPosition = 11
        addChild(shardBadgeLabel)

        // SFX Toggle Pill (Right)
        sfxButton = SKShapeNode(rectOf: CGSize(width: 96, height: 32), cornerRadius: 16)
        sfxButton.position = CGPoint(x: size.width - 64, y: topY)
        sfxButton.fillColor = GamePalette.cardSurface
        sfxButton.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.75)
        sfxButton.lineWidth = 1.3
        sfxButton.zPosition = 10
        addChild(sfxButton)

        sfxLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        sfxLabel.text = SaveManager.shared.isSFXMuted ? "🔇 MUTED" : "🔊 SFX ON"
        sfxLabel.fontSize = 11
        sfxLabel.fontColor = SaveManager.shared.isSFXMuted ? .gray : GamePalette.cyanElectric
        sfxLabel.verticalAlignmentMode = .center
        sfxLabel.position = sfxButton.position
        sfxLabel.zPosition = 11
        addChild(sfxLabel)

        // Main Title & Subtitle
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "ORBITAL BASTION"
        title.fontSize = 29
        title.fontColor = .white
        title.position = CGPoint(x: size.width * 0.5, y: topY - 46)
        title.zPosition = 10
        addChild(title)

        let tagline = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        tagline.text = "PRISMA RING DEFENSE  •  15-WAVE PROTOCOL"
        tagline.fontSize = 10.5
        tagline.fontColor = GamePalette.cyanElectric
        tagline.position = CGPoint(x: size.width * 0.5, y: topY - 66)
        tagline.zPosition = 10
        addChild(tagline)
    }

    private func buildHeroShowcase() {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.65)

        // Outer Counter-Rotating Energy Arc
        let outerRing = SKShapeNode(circleOfRadius: 72.0)
        outerRing.position = center
        outerRing.strokeColor = GamePalette.solarGold.withAlphaComponent(0.35)
        outerRing.lineWidth = 1.5
        outerRing.fillColor = .clear
        outerRing.zPosition = 4
        addChild(outerRing)

        let previewRing = OrbitalRingNode(radius: 74.0)
        previewRing.position = center
        previewRing.setScale(0.76)
        previewRing.zPosition = 5
        previewRing.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 15.0)))
        addChild(previewRing)

        let previewKeeper = KeeperNode()
        previewKeeper.position = center
        previewKeeper.setScale(0.84)
        previewKeeper.zPosition = 6
        addChild(previewKeeper)

        // Record & Rank Banner below Showcase
        let rankName = computePilotRank(kills: SaveManager.shared.totalKills)
        let recordPill = SKShapeNode(rectOf: CGSize(width: size.width - 56, height: 28), cornerRadius: 14)
        recordPill.position = CGPoint(x: size.width * 0.5, y: size.height * 0.535)
        recordPill.fillColor = GamePalette.cardSurface.withAlphaComponent(0.88)
        recordPill.strokeColor = GamePalette.ringMetal
        recordPill.lineWidth = 1.1
        recordPill.zPosition = 8
        addChild(recordPill)

        let stats = SKLabelNode(fontNamed: "AvenirNext-Bold")
        stats.text = "\(rankName)  •  BEST: \(SaveManager.shared.bestScore)  •  SLAIN: \(SaveManager.shared.totalKills)"
        stats.fontSize = 10.2
        stats.fontColor = SKColor(white: 0.85, alpha: 1.0)
        stats.verticalAlignmentMode = .center
        stats.position = recordPill.position
        stats.zPosition = 9
        addChild(stats)
    }

    private func computePilotRank(kills: Int) -> String {
        switch kills {
        case 0..<50:    return "RANK: CADET"
        case 50..<200:  return "RANK: SENTINEL"
        case 200..<500: return "RANK: VANGUARD"
        default:        return "RANK: GRAND WARDEN"
        }
    }

    private func buildStageSelector() {
        let unlocked = SaveManager.shared.unlockedStageCount
        let startY = size.height * 0.455
        stageCards.removeAll()

        for (index, stage) in StageCatalog.stages.enumerated() {
            let isUnlocked = stage.id <= unlocked
            let isSelected = (index == selectedStageIndex)
            let cardWidth = size.width - 40.0

            let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: 64), cornerRadius: 15)
            card.position = CGPoint(x: size.width * 0.5, y: startY - CGFloat(index) * 73.0)
            card.fillColor = isSelected ? GamePalette.cardSurface : GamePalette.cardSurface.withAlphaComponent(0.72)
            card.strokeColor = isSelected ? stage.accentColor : GamePalette.ringMetal
            card.lineWidth = isSelected ? 2.2 : 1.1
            card.glowWidth = isSelected ? 2.5 : 0.0
            card.alpha = isUnlocked ? 1.0 : 0.46
            card.zPosition = 10
            addChild(card)
            stageCards.append(card)

            // Left Accent Indicator Bar
            let accentBar = SKShapeNode(rectOf: CGSize(width: 4.5, height: 38), cornerRadius: 2.25)
            accentBar.position = CGPoint(x: -cardWidth * 0.5 + 10, y: 0)
            accentBar.fillColor = stage.accentColor
            accentBar.strokeColor = .clear
            card.addChild(accentBar)

            // Threat Pill
            let threatPill = SKShapeNode(rectOf: CGSize(width: 72, height: 18), cornerRadius: 9)
            threatPill.position = CGPoint(x: cardWidth * 0.5 - 50, y: 14)
            threatPill.fillColor = stage.accentColor.withAlphaComponent(0.18)
            threatPill.strokeColor = stage.accentColor.withAlphaComponent(0.65)
            threatPill.lineWidth = 0.9
            card.addChild(threatPill)

            let threatLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            threatLbl.text = stage.threatTag
            threatLbl.fontSize = 8.2
            threatLbl.fontColor = stage.accentColor
            threatLbl.verticalAlignmentMode = .center
            threatLbl.position = threatPill.position
            card.addChild(threatLbl)

            let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            title.text = isUnlocked ? stage.title : "🔒 \(stage.title)"
            title.fontSize = 13.5
            title.fontColor = .white
            title.horizontalAlignmentMode = .left
            title.position = CGPoint(x: -cardWidth * 0.5 + 22, y: 8)
            card.addChild(title)

            let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
            sub.text = stage.subtitle
            sub.fontSize = 10.5
            sub.fontColor = SKColor.lightGray
            sub.horizontalAlignmentMode = .left
            sub.position = CGPoint(x: -cardWidth * 0.5 + 22, y: -14)
            card.addChild(sub)

            let stars = SaveManager.shared.starsForStage(stage.id)
            let starStr = String(repeating: "★", count: stars) + String(repeating: "☆", count: max(0, 3 - stars))
            let starLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
            starLabel.text = starStr
            starLabel.fontSize = 13.5
            starLabel.fontColor = GamePalette.solarGold
            starLabel.horizontalAlignmentMode = .right
            starLabel.position = CGPoint(x: cardWidth * 0.5 - 16, y: -14)
            card.addChild(starLabel)
        }
    }

    private func buildBottomActions() {
        let btnWidth = size.width - 48.0

        workshopButton = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 44), cornerRadius: 22)
        workshopButton.position = CGPoint(x: size.width * 0.5, y: 146.0)
        workshopButton.fillColor = GamePalette.solarGold.withAlphaComponent(0.16)
        workshopButton.strokeColor = GamePalette.solarGold
        workshopButton.lineWidth = 1.6
        workshopButton.zPosition = 10
        addChild(workshopButton)

        let workshopLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        workshopLabel.text = "⚙ ARMORY WORKSHOP (PERMANENT UPGRADES)"
        workshopLabel.fontSize = 12
        workshopLabel.fontColor = GamePalette.solarGold
        workshopLabel.verticalAlignmentMode = .center
        workshopLabel.position = workshopButton.position
        workshopLabel.zPosition = 11
        addChild(workshopLabel)

        deployButton = SKShapeNode(rectOf: CGSize(width: btnWidth, height: 54), cornerRadius: 27)
        deployButton.position = CGPoint(x: size.width * 0.5, y: 84.0)
        deployButton.fillColor = GamePalette.cyanElectric.withAlphaComponent(0.26)
        deployButton.strokeColor = GamePalette.cyanElectric
        deployButton.lineWidth = 2.2
        deployButton.glowWidth = 3.0
        deployButton.zPosition = 10
        addChild(deployButton)

        let pulseUp = SKAction.scale(to: 1.025, duration: 0.9)
        pulseUp.timingMode = .easeInEaseOut
        let pulseDown = SKAction.scale(to: 0.985, duration: 0.9)
        pulseDown.timingMode = .easeInEaseOut
        deployButton.run(SKAction.repeatForever(SKAction.sequence([pulseUp, pulseDown])))

        let deployLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        deployLabel.text = "▶ DEPLOY BASTION"
        deployLabel.fontSize = 16.5
        deployLabel.fontColor = .white
        deployLabel.verticalAlignmentMode = .center
        deployLabel.position = deployButton.position
        deployLabel.zPosition = 11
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
            sfxLabel.text = SaveManager.shared.isSFXMuted ? "🔇 MUTED" : "🔊 SFX ON"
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
                    let stage = StageCatalog.stages[i]
                    let isSel = (i == selectedStageIndex)
                    c.strokeColor = isSel ? stage.accentColor : GamePalette.ringMetal
                    c.lineWidth = isSel ? 2.2 : 1.1
                    c.glowWidth = isSel ? 2.5 : 0.0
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
