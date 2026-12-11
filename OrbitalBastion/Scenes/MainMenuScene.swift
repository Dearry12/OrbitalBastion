import SpriteKit

final class MainMenuScene: SKScene {
    private var decorativeRing: OrbitalRingNode!
    private var stageCards: [SKShapeNode] = []

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.bgObsidian

        buildDecorativeArena()
        buildHeader()
        buildStageCards()
        buildFooterStats()
    }

    private func buildDecorativeArena() {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.68)
        for r in [95.0, 155.0, 220.0] {
            let circle = SKShapeNode(circleOfRadius: r)
            circle.position = center
            circle.strokeColor = GamePalette.radarLine
            circle.lineWidth = 1.0
            circle.fillColor = .clear
            addChild(circle)
        }

        let keeper = KeeperNode()
        keeper.position = center
        keeper.setScale(0.85)
        addChild(keeper)

        decorativeRing = OrbitalRingNode(radius: 95.0)
        decorativeRing.position = center
        decorativeRing.mountOrUpgrade(.goldenLaser)
        decorativeRing.mountOrUpgrade(.cyanFrost)
        addChild(decorativeRing)

        let spin = SKAction.rotate(byAngle: .pi * 2, duration: 16.0)
        decorativeRing.run(SKAction.repeatForever(spin))
    }

    private func buildHeader() {
        let titleTop = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleTop.text = "ORBITAL"
        titleTop.fontSize = 36
        titleTop.fontColor = GamePalette.cyanElectric
        titleTop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.85)
        addChild(titleTop)

        let titleBot = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleBot.text = "BASTION"
        titleBot.fontSize = 36
        titleBot.fontColor = GamePalette.solarGold
        titleBot.position = CGPoint(x: size.width * 0.5, y: size.height * 0.805)
        addChild(titleBot)

        let tagline = SKLabelNode(fontNamed: "AvenirNext-Medium")
        tagline.text = "ONE-THUMB TACTICAL TOWER DEFENSE"
        tagline.fontSize = 11
        tagline.fontColor = SKColor.lightGray
        tagline.position = CGPoint(x: size.width * 0.5, y: size.height * 0.78)
        addChild(tagline)
    }

    private func buildStageCards() {
        stageCards.removeAll()
        let progress = SaveManager.shared.progress
        let startY = size.height * 0.45
        let cardWidth = size.width - 48.0
        let cardHeight: CGFloat = 68.0

        for (idx, stage) in StageCatalog.stages.enumerated() {
            let isUnlocked = stage.id <= progress.unlockedStage
            let yPos = startY - CGFloat(idx) * (cardHeight + 14.0)

            let card = SKShapeNode(rectOf: CGSize(width: cardWidth, height: cardHeight), cornerRadius: 14)
            card.name = "stage_\(stage.id)"
            card.position = CGPoint(x: size.width * 0.5, y: yPos)
            card.fillColor = isUnlocked
                ? SKColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 0.95)
                : SKColor.black.withAlphaComponent(0.45)
            card.strokeColor = isUnlocked ? GamePalette.cyanElectric : GamePalette.ringMetal
            card.lineWidth = isUnlocked ? 1.8 : 1.0

            let title = SKLabelNode(fontNamed: "AvenirNext-Bold")
            title.text = isUnlocked ? stage.title : "🔒 \(stage.title)"
            title.fontSize = 14
            title.fontColor = isUnlocked ? .white : .gray
            title.horizontalAlignmentMode = .left
            title.position = CGPoint(x: -cardWidth * 0.5 + 18, y: 6)
            card.addChild(title)

            let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
            sub.text = stage.subtitle
            sub.fontSize = 11
            sub.fontColor = isUnlocked ? GamePalette.cyanElectric : .darkGray
            sub.horizontalAlignmentMode = .left
            sub.position = CGPoint(x: -cardWidth * 0.5 + 18, y: -14)
            card.addChild(sub)

            let starsEarned = progress.bestStars[stage.id] ?? 0
            let starStr = String(repeating: "★", count: starsEarned) + String(repeating: "☆", count: 3 - starsEarned)
            let starLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
            starLabel.text = isUnlocked ? starStr : "LOCKED"
            starLabel.fontSize = isUnlocked ? 15 : 11
            starLabel.fontColor = isUnlocked ? GamePalette.solarGold : .darkGray
            starLabel.horizontalAlignmentMode = .right
            starLabel.position = CGPoint(x: cardWidth * 0.5 - 18, y: -5)
            card.addChild(starLabel)

            addChild(card)
            stageCards.append(card)
        }
    }

    private func buildFooterStats() {
        let p = SaveManager.shared.progress
        let stats = SKLabelNode(fontNamed: "AvenirNext-Medium")
        stats.text = "HIGH SCORE: \(p.highScore)   •   VOID SLAIN: \(p.totalDefeated)"
        stats.fontSize = 11
        stats.fontColor = SKColor.lightGray.withAlphaComponent(0.8)
        stats.position = CGPoint(x: size.width * 0.5, y: 54)
        addChild(stats)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        for (idx, card) in stageCards.enumerated() {
            if card.contains(location) {
                let stage = StageCatalog.stages[idx]
                guard stage.id <= SaveManager.shared.progress.unlockedStage else { return }
                SoundEngine.shared.play(.levelUp)

                let gameScene = GameScene(size: size)
                gameScene.scaleMode = .aspectFill
                gameScene.selectedStage = stage
                view?.presentScene(gameScene, transition: SKTransition.fade(withDuration: 0.35))
                return
            }
        }
    }
}
