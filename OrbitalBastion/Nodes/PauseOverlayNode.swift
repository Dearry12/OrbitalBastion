import SpriteKit
import UIKit

final class PauseOverlayNode: SKNode {
    private var resumeButton: SKShapeNode!
    private var restartButton: SKShapeNode!
    private var menuButton: SKShapeNode!
    private let panel: SKShapeNode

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
        let panelWidth = sceneSize.width - 32.0
        let panelHeight = min(560.0, sceneSize.height * 0.78)
        self.panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 22)
        super.init()
        self.zPosition = 200

        // Backdrop Dim
        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.88)
        dim.strokeColor = .clear
        addChild(dim)

        // Main Tactical Glass Panel
        panel.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        panel.fillColor = GamePalette.cardSurface
        panel.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.55)
        panel.lineWidth = 1.8
        panel.glowWidth = 2.0
        addChild(panel)

        let topY = panelHeight * 0.5

        // Top Status Pill
        let statusPill = SKShapeNode(rectOf: CGSize(width: 146, height: 22), cornerRadius: 11)
        statusPill.position = CGPoint(x: 0, y: topY - 24)
        statusPill.fillColor = GamePalette.solarGold.withAlphaComponent(0.16)
        statusPill.strokeColor = GamePalette.solarGold.withAlphaComponent(0.75)
        statusPill.lineWidth = 1.0
        panel.addChild(statusPill)

        let statusLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        statusLbl.text = "⏸ TACTICAL PAUSE"
        statusLbl.fontSize = 9.5
        statusLbl.fontColor = GamePalette.solarGold
        statusLbl.verticalAlignmentMode = .center
        statusLbl.position = statusPill.position
        panel.addChild(statusLbl)

        // Sector & Wave Title
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = stageTitle
        title.fontSize = 18
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: topY - 54)
        panel.addChild(title)

        let waveBadge = SKLabelNode(fontNamed: "AvenirNext-Bold")
        waveBadge.text = "CURRENT PROGRESS  •  \(waveText)"
        waveBadge.fontSize = 11
        waveBadge.fontColor = GamePalette.cyanElectric
        waveBadge.position = CGPoint(x: 0, y: topY - 74)
        panel.addChild(waveBadge)

        // 3-Column Telemetry Stat Cards (Parsing statsSummary components)
        let statParts = statsSummary.components(separatedBy: "  •  ")
        let cardGap: CGFloat = 8.0
        let statCardW = (panelWidth - 32.0 - cardGap * 2) / 3.0
        let statY = topY - 114.0

        for idx in 0..<3 {
            let rawText = idx < statParts.count ? statParts[idx] : "-"
            let pieces = rawText.components(separatedBy: ": ")
            let labelStr = pieces.first ?? "STAT"
            let valueStr = pieces.count > 1 ? pieces[1] : rawText

            let centerX = (-panelWidth * 0.5 + 16.0) + statCardW * 0.5 + CGFloat(idx) * (statCardW + cardGap)
            let statBox = SKShapeNode(rectOf: CGSize(width: statCardW, height: 46), cornerRadius: 10)
            statBox.position = CGPoint(x: centerX, y: statY)
            statBox.fillColor = SKColor.black.withAlphaComponent(0.32)
            statBox.strokeColor = GamePalette.ringMetal
            statBox.lineWidth = 1.1
            panel.addChild(statBox)

            let valLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            valLbl.text = valueStr
            valLbl.fontSize = 14
            valLbl.fontColor = idx == 0 ? GamePalette.cyanElectric : (idx == 1 ? GamePalette.solarGold : GamePalette.emeraldPassive)
            valLbl.position = CGPoint(x: 0, y: 4)
            statBox.addChild(valLbl)

            let keyLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
            keyLbl.text = labelStr
            keyLbl.fontSize = 8.2
            keyLbl.fontColor = SKColor.lightGray
            keyLbl.position = CGPoint(x: 0, y: -13)
            statBox.addChild(keyLbl)
        }

        // Divider Line
        let divider = SKShapeNode(rectOf: CGSize(width: panelWidth - 32.0, height: 1.0))
        divider.position = CGPoint(x: 0, y: topY - 148)
        divider.fillColor = GamePalette.ringMetal
        divider.strokeColor = .clear
        panel.addChild(divider)

        // Active Upgrades Grid Section
        let totalStacks = acquiredUpgrades.reduce(0) { $0 + $1.count }
        let listHeader = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        listHeader.text = "INSTALLED AUGMENTS (\(acquiredUpgrades.count) TYPES  •  \(totalStacks) STACKS)"
        listHeader.fontSize = 10.2
        listHeader.fontColor = .white
        listHeader.horizontalAlignmentMode = .left
        listHeader.position = CGPoint(x: -panelWidth * 0.5 + 18, y: topY - 168)
        panel.addChild(listHeader)

        if acquiredUpgrades.isEmpty {
            let emptyBox = SKShapeNode(rectOf: CGSize(width: panelWidth - 32.0, height: 64), cornerRadius: 12)
            emptyBox.position = CGPoint(x: 0, y: topY - 214)
            emptyBox.fillColor = SKColor.black.withAlphaComponent(0.24)
            emptyBox.strokeColor = GamePalette.ringMetal.withAlphaComponent(0.6)
            emptyBox.lineWidth = 1.0
            panel.addChild(emptyBox)

            let emptyLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            emptyLbl.text = "No augments installed yet. Defeat foes to level up!"
            emptyLbl.fontSize = 11
            emptyLbl.fontColor = .gray
            emptyLbl.verticalAlignmentMode = .center
            emptyBox.addChild(emptyLbl)
        } else {
            let colGap: CGFloat = 8.0
            let chipWidth = (panelWidth - 32.0 - colGap) * 0.5
            let chipHeight: CGFloat = 38.0
            let maxChips = min(8, acquiredUpgrades.count)

            for idx in 0..<maxChips {
                let entry = acquiredUpgrades[idx]
                let col = idx % 2
                let row = idx / 2
                let chipX = (-panelWidth * 0.5 + 16.0) + chipWidth * 0.5 + CGFloat(col) * (chipWidth + colGap)
                let chipY = (topY - 196.0) - CGFloat(row) * (chipHeight + 7.0)

                let chip = SKShapeNode(rectOf: CGSize(width: chipWidth, height: chipHeight), cornerRadius: 9)
                chip.position = CGPoint(x: chipX, y: chipY)
                chip.fillColor = entry.card.rarity.color.withAlphaComponent(0.10)
                chip.strokeColor = entry.card.rarity.color.withAlphaComponent(0.55)
                chip.lineWidth = 1.1
                panel.addChild(chip)

                // Left Rarity Stripe
                let stripe = SKShapeNode(rectOf: CGSize(width: 3.5, height: 22), cornerRadius: 1.75)
                stripe.position = CGPoint(x: -chipWidth * 0.5 + 7, y: 0)
                stripe.fillColor = entry.card.rarity.color
                stripe.strokeColor = .clear
                chip.addChild(stripe)

                // Card Title
                let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
                nameLbl.text = entry.card.title
                nameLbl.fontSize = 9.6
                nameLbl.fontColor = .white
                nameLbl.horizontalAlignmentMode = .left
                nameLbl.verticalAlignmentMode = .center
                nameLbl.position = CGPoint(x: -chipWidth * 0.5 + 14, y: 5)
                chip.addChild(nameLbl)

                // Rarity Subtext
                let rarLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                rarLbl.text = entry.card.rarity.rawValue
                rarLbl.fontSize = 7.6
                rarLbl.fontColor = entry.card.rarity.color
                rarLbl.horizontalAlignmentMode = .left
                rarLbl.verticalAlignmentMode = .center
                rarLbl.position = CGPoint(x: -chipWidth * 0.5 + 14, y: -8)
                chip.addChild(rarLbl)

                // Stack Counter Badge (Right)
                let badge = SKShapeNode(rectOf: CGSize(width: 24, height: 18), cornerRadius: 6)
                badge.position = CGPoint(x: chipWidth * 0.5 - 16, y: 0)
                badge.fillColor = entry.card.rarity.color.withAlphaComponent(0.25)
                badge.strokeColor = .clear
                chip.addChild(badge)

                let countLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                countLbl.text = "x\(entry.count)"
                countLbl.fontSize = 9.5
                countLbl.fontColor = .white
                countLbl.verticalAlignmentMode = .center
                badge.addChild(countLbl)
            }

            if acquiredUpgrades.count > 8 {
                let moreLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
                moreLbl.text = "+ \(acquiredUpgrades.count - 8) MORE AUGMENTS ACTIVE"
                moreLbl.fontSize = 9.5
                moreLbl.fontColor = GamePalette.solarGold
                moreLbl.position = CGPoint(x: 0, y: topY - 368)
                panel.addChild(moreLbl)
            }
        }

        // Bottom Compact Action Dock
        let bottomY = -panelHeight * 0.5
        let fullBtnWidth = panelWidth - 32.0

        resumeButton = makeButton(
            title: "▶ RESUME COMBAT",
            color: GamePalette.cyanElectric,
            width: fullBtnWidth,
            height: 46,
            y: bottomY + 86,
            isPrimary: true
        )
        panel.addChild(resumeButton)

        let halfBtnWidth = (fullBtnWidth - 10.0) * 0.5
        restartButton = makeButton(
            title: "↻ RESTART",
            color: GamePalette.solarGold,
            width: halfBtnWidth,
            height: 40,
            y: bottomY + 34,
            isPrimary: false
        )
        restartButton.position.x = -halfBtnWidth * 0.5 - 5.0
        panel.addChild(restartButton)

        menuButton = makeButton(
            title: "✕ MAIN MENU",
            color: GamePalette.crimsonAlert,
            width: halfBtnWidth,
            height: 40,
            y: bottomY + 34,
            isPrimary: false
        )
        menuButton.position.x = halfBtnWidth * 0.5 + 5.0
        panel.addChild(menuButton)

        // Subtle Pop-In Entrance Animation
        panel.setScale(0.92)
        panel.alpha = 0.0
        panel.run(SKAction.group([
            SKAction.scale(to: 1.0, duration: 0.16),
            SKAction.fadeIn(withDuration: 0.16)
        ]))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeButton(
        title: String,
        color: SKColor,
        width: CGFloat,
        height: CGFloat,
        y: CGFloat,
        isPrimary: Bool
    ) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: height * 0.5)
        btn.position = CGPoint(x: 0, y: y)
        btn.fillColor = color.withAlphaComponent(isPrimary ? 0.26 : 0.15)
        btn.strokeColor = color
        btn.lineWidth = isPrimary ? 2.0 : 1.4
        if isPrimary { btn.glowWidth = 2.0 }

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = title
        lbl.fontSize = isPrimary ? 13.5 : 11.5
        lbl.fontColor = isPrimary ? .white : color
        lbl.verticalAlignmentMode = .center
        btn.addChild(lbl)
        return btn
    }

    func handleTap(at sceneLocation: CGPoint) -> Bool {
        let local = panel.convert(sceneLocation, from: self)
        if resumeButton.contains(local) {
            onResume?()
            return true
        }
        if restartButton.contains(local) {
            onRestart?()
            return true
        }
        if menuButton.contains(local) {
            onMainMenu?()
            return true
        }
        return false
    }
}
