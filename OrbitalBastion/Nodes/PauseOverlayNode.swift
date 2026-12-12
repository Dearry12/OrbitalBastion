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
        self.panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 12)
        super.init()
        self.zPosition = 200

        let dim = SKShapeNode(rectOf: sceneSize)
        dim.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        dim.fillColor = SKColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 0.88)
        dim.strokeColor = .clear
        addChild(dim)

        panel.position = CGPoint(x: sceneSize.width * 0.5, y: sceneSize.height * 0.5)
        panel.fillColor = GamePalette.panelElevated
        panel.strokeColor = GamePalette.cyanElectric.withAlphaComponent(0.65)
        panel.lineWidth = 1.6
        addChild(panel)

        let topY = panelHeight * 0.5

        let statusTag = SKLabelNode(fontNamed: "Menlo-Bold")
        statusTag.text = "SYSTEM SUSPENDED // TACTICAL TELEMETRY"
        statusTag.fontSize = 9.5
        statusTag.fontColor = GamePalette.solarGold
        statusTag.position = CGPoint(x: 0, y: topY - 26)
        panel.addChild(statusTag)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = stageTitle
        title.fontSize = 18.5
        title.fontColor = .white
        title.position = CGPoint(x: 0, y: topY - 52)
        panel.addChild(title)

        let waveBadge = SKLabelNode(fontNamed: "Menlo-Bold")
        waveBadge.text = "\(waveText)  |  3-STAR REQ: ≥80% CORE INTEGRITY"
        waveBadge.fontSize = 9.6
        waveBadge.fontColor = GamePalette.cyanElectric
        waveBadge.position = CGPoint(x: 0, y: topY - 72)
        panel.addChild(waveBadge)

        let statParts = statsSummary.components(separatedBy: "  •  ")
        let cardGap: CGFloat = 8.0
        let statCardW = (panelWidth - 32.0 - cardGap * 2) / 3.0
        let statY = topY - 112.0

        for idx in 0..<3 {
            let rawText = idx < statParts.count ? statParts[idx] : "-"
            let pieces = rawText.components(separatedBy: ": ")
            let labelStr = pieces.first ?? "STAT"
            let valueStr = pieces.count > 1 ? pieces[1] : rawText

            let centerX = (-panelWidth * 0.5 + 16.0) + statCardW * 0.5 + CGFloat(idx) * (statCardW + cardGap)
            let statBox = SKShapeNode(rectOf: CGSize(width: statCardW, height: 46), cornerRadius: 8)
            statBox.position = CGPoint(x: centerX, y: statY)
            statBox.fillColor = GamePalette.cardSurface
            statBox.strokeColor = GamePalette.ringMetal
            statBox.lineWidth = 1.1
            panel.addChild(statBox)

            let valLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            valLbl.text = valueStr
            valLbl.fontSize = 14
            valLbl.fontColor = idx == 0 ? GamePalette.cyanElectric : (idx == 1 ? GamePalette.solarGold : GamePalette.emeraldPassive)
            valLbl.position = CGPoint(x: 0, y: 4)
            statBox.addChild(valLbl)

            let keyLbl = SKLabelNode(fontNamed: "Menlo-Bold")
            keyLbl.text = labelStr
            keyLbl.fontSize = 8.0
            keyLbl.fontColor = SKColor.lightGray
            keyLbl.position = CGPoint(x: 0, y: -13)
            statBox.addChild(keyLbl)
        }

        let divider = SKShapeNode(rectOf: CGSize(width: panelWidth - 32.0, height: 1.0))
        divider.position = CGPoint(x: 0, y: topY - 146)
        divider.fillColor = GamePalette.ringMetal
        divider.strokeColor = .clear
        panel.addChild(divider)

        let totalStacks = acquiredUpgrades.reduce(0) { $0 + $1.count }
        let listHeader = SKLabelNode(fontNamed: "Menlo-Bold")
        listHeader.text = "ACTIVE HARDWARE & MODS (\(acquiredUpgrades.count) TYPES | \(totalStacks) STACKS)"
        listHeader.fontSize = 9.5
        listHeader.fontColor = .white
        listHeader.horizontalAlignmentMode = .left
        listHeader.position = CGPoint(x: -panelWidth * 0.5 + 18, y: topY - 166)
        panel.addChild(listHeader)

        if acquiredUpgrades.isEmpty {
            let emptyBox = SKShapeNode(rectOf: CGSize(width: panelWidth - 32.0, height: 64), cornerRadius: 8)
            emptyBox.position = CGPoint(x: 0, y: topY - 212)
            emptyBox.fillColor = GamePalette.cardSurface
            emptyBox.strokeColor = GamePalette.ringMetal
            emptyBox.lineWidth = 1.0
            panel.addChild(emptyBox)

            let emptyLbl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            emptyLbl.text = "No modules installed yet. Defeat hostiles to level up!"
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
                let chipY = (topY - 194.0) - CGFloat(row) * (chipHeight + 7.0)
                let accent = entry.card.category.badgeColor

                let chip = SKShapeNode(rectOf: CGSize(width: chipWidth, height: chipHeight), cornerRadius: 7)
                chip.position = CGPoint(x: chipX, y: chipY)
                chip.fillColor = GamePalette.cardSurface
                chip.strokeColor = accent.withAlphaComponent(0.55)
                chip.lineWidth = 1.1
                panel.addChild(chip)

                let stripe = SKShapeNode(rectOf: CGSize(width: 3.5, height: 24), cornerRadius: 1.5)
                stripe.position = CGPoint(x: -chipWidth * 0.5 + 7, y: 0)
                stripe.fillColor = accent
                stripe.strokeColor = .clear
                chip.addChild(stripe)

                let nameLbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
                nameLbl.text = entry.card.title
                nameLbl.fontSize = 9.8
                nameLbl.fontColor = .white
                nameLbl.horizontalAlignmentMode = .left
                nameLbl.verticalAlignmentMode = .center
                nameLbl.position = CGPoint(x: -chipWidth * 0.5 + 14, y: 5)
                chip.addChild(nameLbl)

                let catLbl = SKLabelNode(fontNamed: "Menlo-Bold")
                catLbl.text = entry.card.category.rawValue
                catLbl.fontSize = 7.4
                catLbl.fontColor = accent
                catLbl.horizontalAlignmentMode = .left
                catLbl.verticalAlignmentMode = .center
                catLbl.position = CGPoint(x: -chipWidth * 0.5 + 14, y: -8)
                chip.addChild(catLbl)

                let badge = SKShapeNode(rectOf: CGSize(width: 24, height: 18), cornerRadius: 4)
                badge.position = CGPoint(x: chipWidth * 0.5 - 16, y: 0)
                badge.fillColor = accent.withAlphaComponent(0.22)
                badge.strokeColor = .clear
                chip.addChild(badge)

                let countLbl = SKLabelNode(fontNamed: "Menlo-Bold")
                countLbl.text = "x\(entry.count)"
                countLbl.fontSize = 9.0
                countLbl.fontColor = .white
                countLbl.verticalAlignmentMode = .center
                badge.addChild(countLbl)
            }

            if acquiredUpgrades.count > 8 {
                let moreLbl = SKLabelNode(fontNamed: "Menlo-Bold")
                moreLbl.text = "+ \(acquiredUpgrades.count - 8) MORE MODULES ACTIVE"
                moreLbl.fontSize = 9.5
                moreLbl.fontColor = GamePalette.solarGold
                moreLbl.position = CGPoint(x: 0, y: topY - 366)
                panel.addChild(moreLbl)
            }
        }

        let bottomY = -panelHeight * 0.5
        let fullBtnWidth = panelWidth - 32.0

        resumeButton = makeButton(
            title: "RESUME COMBAT",
            icon: .playArrow,
            color: GamePalette.cyanElectric,
            width: fullBtnWidth,
            height: 46,
            y: bottomY + 86,
            isPrimary: true
        )
        panel.addChild(resumeButton)

        let halfBtnWidth = (fullBtnWidth - 10.0) * 0.5
        restartButton = makeButton(
            title: "RESTART",
            icon: .reloadCycle,
            color: GamePalette.solarGold,
            width: halfBtnWidth,
            height: 40,
            y: bottomY + 34,
            isPrimary: false
        )
        restartButton.position.x = -halfBtnWidth * 0.5 - 5.0
        panel.addChild(restartButton)

        menuButton = makeButton(
            title: "MAIN MENU",
            icon: .closeCross,
            color: GamePalette.crimsonAlert,
            width: halfBtnWidth,
            height: 40,
            y: bottomY + 34,
            isPrimary: false
        )
        menuButton.position.x = halfBtnWidth * 0.5 + 5.0
        panel.addChild(menuButton)

        panel.setScale(0.94)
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
        icon: TacticalIconType,
        color: SKColor,
        width: CGFloat,
        height: CGFloat,
        y: CGFloat,
        isPrimary: Bool
    ) -> SKShapeNode {
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 9)
        btn.position = CGPoint(x: 0, y: y)
        btn.fillColor = color.withAlphaComponent(isPrimary ? 0.24 : 0.14)
        btn.strokeColor = color
        btn.lineWidth = isPrimary ? 1.8 : 1.3

        let glyphColor = isPrimary ? .white : color
        let glyph = TacticalIconFactory.make(icon, size: 12, color: glyphColor)
        glyph.position = CGPoint(x: isPrimary ? -74 : -48, y: 0)
        btn.addChild(glyph)

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = title
        lbl.fontSize = isPrimary ? 13.5 : 11.5
        lbl.fontColor = glyphColor
        lbl.horizontalAlignmentMode = .left
        lbl.verticalAlignmentMode = .center
        lbl.position = CGPoint(x: isPrimary ? -58 : -36, y: 0)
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
