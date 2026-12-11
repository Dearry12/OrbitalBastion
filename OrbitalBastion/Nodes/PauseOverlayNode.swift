import SpriteKit

struct AcquiredUpgradeEntry {
    let card: UpgradeCard
    var count: Int
}

final class PauseOverlayNode: SKNode {
    private var resumeButton: SKShapeNode!
    private var restartButton: SKShapeNode!
    private var menuButton: SKShapeNode!

    var onResume: (() -> Void)?
    var onRestart: (() -> Void)?
    var onMainMenu: (() -> Void)?

    init(
        sceneSize: CGSize,
        stageTitle: String,
        waveText: String,
        statsSummary: String,
        acquiredUpgrades: [AcquiredUpgradeEntry]
    ) {
        super.init()
        self.zPosition = 220

        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.07, alpha: 0.88)
        dim.strokeColor = .clear
        addChild(dim)

        let panelWidth = sceneSize.width - 36.0
        let panelHeight = min(560.0, sceneSize.height * 0.78)
        let panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 20)
        panel.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        panel.fillColor = GamePalette.cardSurface
        panel.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.65)
        panel.lineWidth = 2.0
        addChild(panel)

        // Title
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "TACTICAL PAUSE"
        title.fontSize = 22
        title.fontColor = GamePalette.cyanElectric
        title.position = CGPoint(x: 0, y: panelHeight * 0.5 - 38)
        panel.addChild(title)

        let sub = SKLabelNode(fontNamed: "AvenirNext-Bold")
        sub.text = "\(stageTitle)  •  \(waveText)"
        sub.fontSize = 11
        sub.fontColor = SKColor.lightGray
        sub.position = CGPoint(x: 0, y: panelHeight * 0.5 - 58)
        panel.addChild(sub)

        // Stats Bar
        let statBox = SKShapeNode(rectOf: CGSize(width: panelWidth - 28, height: 32), cornerRadius: 8)
        statBox.position = CGPoint(x: 0, y: panelHeight * 0.5 - 88)
        statBox.fillColor = SKColor.black.withAlphaComponent(0.45)
        statBox.strokeColor = GamePalette.ringMetal
        statBox.lineWidth = 1.0
        panel.addChild(statBox)

        let statLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        statLabel.text = statsSummary
        statLabel.fontSize = 10.5
        statLabel.fontColor = GamePalette.solarGold
        statLabel.verticalAlignmentMode = .center
        statLabel.position = statBox.position
        panel.addChild(statLabel)

        // Acquired Skills Header
        let listHeader = SKLabelNode(fontNamed: "AvenirNext-Bold")
        listHeader.text = "ACTIVE MODULES & SKILLS (\(acquiredUpgrades.count))"
        listHeader.fontSize = 11
        listHeader.fontColor = .white
        listHeader.horizontalAlignmentMode = .left
        listHeader.position = CGPoint(x: -panelWidth * 0.5 + 18, y: panelHeight * 0.5 - 122)
        panel.addChild(listHeader)

        // Grid of Acquired Skills (2 Columns)
        if acquiredUpgrades.isEmpty {
            let emptyLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
            emptyLabel.text = "No upgrades acquired yet — defeat enemies to level up!"
            emptyLabel.fontSize = 11
            emptyLabel.fontColor = .gray
            emptyLabel.position = CGPoint(x: 0, y: 20)
            panel.addChild(emptyLabel)
        } else {
            let colWidth = (panelWidth - 44.0) * 0.5
            let rowHeight: CGFloat = 38.0
            let maxVisible = min(acquiredUpgrades.count, 10)
            let startY = panelHeight * 0.5 - 152

            for i in 0..<maxVisible {
                let entry = acquiredUpgrades[i]
                let col = i % 2
                let row = i / 2
                let xPos = (col == 0) ? (-colWidth * 0.5 - 4) : (colWidth * 0.5 + 4)
                let yPos = startY - CGFloat(row) * (rowHeight + 6.0)

                let chip = SKShapeNode(rectOf: CGSize(width: colWidth, height: rowHeight), cornerRadius: 9)
                chip.position = CGPoint(x: xPos, y: yPos)
                chip.fillColor = entry.card.accentColor.withAlphaComponent(0.12)
                chip.strokeColor = entry.card.accentColor.withAlphaComponent(0.75)
                chip.lineWidth = 1.2
                panel.addChild(chip)

                let nameLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
                nameLabel.text = entry.card.title
                nameLabel.fontSize = 10.5
                nameLabel.fontColor = .white
                nameLabel.horizontalAlignmentMode = .left
                nameLabel.verticalAlignmentMode = .center
                nameLabel.position = CGPoint(x: -colWidth * 0.5 + 10, y: 0)
                chip.addChild(nameLabel)

                if entry.count > 1 {
                    let countLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                    countLabel.text = "x\(entry.count)"
                    countLabel.fontSize = 10.5
                    countLabel.fontColor = entry.card.accentColor
                    countLabel.horizontalAlignmentMode = .right
                    countLabel.verticalAlignmentMode = .center
                    countLabel.position = CGPoint(x: colWidth * 0.5 - 10, y: 0)
                    chip.addChild(countLabel)
                }
            }
        }

        // Action Buttons at Bottom of Panel
        let btnYBase = -panelHeight * 0.5 + 36
        let btnWidth = panelWidth - 36.0

        resumeButton = makeActionButton(
            text: "RESUME COMBAT",
            width: btnWidth,
            height: 42,
            fill: GamePalette.cyanElectric.withAlphaComponent(0.24),
            stroke: GamePalette.cyanElectric,
            textColor: GamePalette.cyanElectric
        )
        resumeButton.position = CGPoint(x: 0, y: btnYBase + 96)
        panel.addChild(resumeButton)

        restartButton = makeActionButton(
            text: "RESTART STAGE",
            width: btnWidth,
            height: 38,
            fill: GamePalette.solarGold.withAlphaComponent(0.16),
            stroke: GamePalette.solarGold,
            textColor: GamePalette.solarGold
        )
        restartButton.position = CGPoint(x: 0, y: btnYBase + 48)
        panel.addChild(restartButton)

        menuButton = makeActionButton(
            text: "EXIT TO MAIN MENU",
            width: btnWidth,
            height: 38,
            fill: GamePalette.crimsonAlert.withAlphaComponent(0.16),
            stroke: GamePalette.crimsonAlert,
            textColor: GamePalette.crimsonAlert
        )
        menuButton.position = CGPoint(x: 0, y: btnYBase)
        panel.addChild(menuButton)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeActionButton(text: String, width: CGFloat, height: CGFloat, fill: SKColor, stroke: SKColor, textColor: SKColor) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: height * 0.5)
        btn.fillColor = fill
        btn.strokeColor = stroke
        btn.lineWidth = 1.6

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 13
        label.fontColor = textColor
        label.verticalAlignmentMode = .center
        btn.addChild(label)
        return btn
    }

    func handleTap(at sceneLocation: CGPoint) -> Bool {
        guard let panel = resumeButton.parent else { return false }
        let localPos = panel.convert(sceneLocation, from: self)

        if resumeButton.contains(localPos) {
            onResume?()
            return true
        }
        if restartButton.contains(localPos) {
            onRestart?()
            return true
        }
        if menuButton.contains(localPos) {
            onMainMenu?()
            return true
        }
        return false
    }
}
