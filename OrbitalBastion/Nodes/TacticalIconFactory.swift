import SpriteKit

enum TacticalIconType {
    case coreCrystal
    case shardDiamond
    case gearCog
    case fusionBolt
    case playArrow
    case reloadCycle
    case closeCross
    case checkMark
    case starBadge(filled: Bool)
}

enum TacticalIconFactory {
    static func make(_ type: TacticalIconType, size: CGFloat = 14.0, color: SKColor) -> SKShapeNode {
        let half = size * 0.5
        let path = CGMutablePath()
        let node = SKShapeNode()
        node.strokeColor = color
        node.lineWidth = 1.4
        node.lineCap = .round
        node.lineJoin = .round

        switch type {
        case .coreCrystal:
            // Hexagonal Core Shield Glyph
            path.move(to: CGPoint(x: 0, y: half))
            path.addLine(to: CGPoint(x: half * 0.85, y: half * 0.42))
            path.addLine(to: CGPoint(x: half * 0.85, y: -half * 0.42))
            path.addLine(to: CGPoint(x: 0, y: -half))
            path.addLine(to: CGPoint(x: -half * 0.85, y: -half * 0.42))
            path.addLine(to: CGPoint(x: -half * 0.85, y: half * 0.42))
            path.closeSubpath()
            node.fillColor = color.withAlphaComponent(0.28)

        case .shardDiamond:
            // Cut Octahedron Shard Glyph
            path.move(to: CGPoint(x: 0, y: half))
            path.addLine(to: CGPoint(x: half * 0.72, y: 0))
            path.addLine(to: CGPoint(x: 0, y: -half))
            path.addLine(to: CGPoint(x: -half * 0.72, y: 0))
            path.closeSubpath()
            path.move(to: CGPoint(x: -half * 0.72, y: 0))
            path.addLine(to: CGPoint(x: half * 0.72, y: 0))
            node.fillColor = color.withAlphaComponent(0.25)

        case .gearCog:
            // Precision 6-Tooth Mechanical Gear
            let outerR = half
            let innerR = half * 0.68
            for i in 0..<12 {
                let r = (i % 2 == 0) ? outerR : innerR
                let a = CGFloat(i) * (.pi / 6.0)
                let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            path.addEllipse(in: CGRect(x: -half * 0.28, y: -half * 0.28, width: half * 0.56, height: half * 0.56))
            node.fillColor = color.withAlphaComponent(0.20)

        case .fusionBolt:
            // Sharp Geometric Energy Prism Bolt
            path.move(to: CGPoint(x: half * 0.15, y: half))
            path.addLine(to: CGPoint(x: -half * 0.55, y: -half * 0.08))
            path.addLine(to: CGPoint(x: -half * 0.05, y: -half * 0.08))
            path.addLine(to: CGPoint(x: -half * 0.20, y: -half))
            path.addLine(to: CGPoint(x: half * 0.55, y: half * 0.08))
            path.addLine(to: CGPoint(x: half * 0.05, y: half * 0.08))
            path.closeSubpath()
            node.fillColor = color.withAlphaComponent(0.35)

        case .playArrow:
            // Tactical Right Chevron Triangle
            path.move(to: CGPoint(x: -half * 0.55, y: half * 0.78))
            path.addLine(to: CGPoint(x: half * 0.78, y: 0))
            path.addLine(to: CGPoint(x: -half * 0.55, y: -half * 0.78))
            path.closeSubpath()
            node.fillColor = color

        case .reloadCycle:
            // Open Circular Arc + Arrowhead
            path.addArc(center: .zero, radius: half * 0.75, startAngle: .pi * 0.25, endAngle: .pi * 1.85, clockwise: false)
            let tipX = cos(.pi * 0.25) * half * 0.75
            let tipY = sin(.pi * 0.25) * half * 0.75
            path.move(to: CGPoint(x: tipX - 3.5, y: tipY + 1.5))
            path.addLine(to: CGPoint(x: tipX, y: tipY))
            path.addLine(to: CGPoint(x: tipX - 1.0, y: tipY - 3.8))
            node.fillColor = .clear

        case .closeCross:
            // Precision X Crosshair
            let d = half * 0.65
            path.move(to: CGPoint(x: -d, y: d))
            path.addLine(to: CGPoint(x: d, y: -d))
            path.move(to: CGPoint(x: d, y: d))
            path.addLine(to: CGPoint(x: -d, y: -d))
            node.fillColor = .clear

        case .checkMark:
            // Crisp Check Vector
            path.move(to: CGPoint(x: -half * 0.65, y: 0))
            path.addLine(to: CGPoint(x: -half * 0.15, y: -half * 0.55))
            path.addLine(to: CGPoint(x: half * 0.75, y: half * 0.55))
            node.fillColor = .clear

        case .starBadge(let filled):
            // 5-Point Sharp Tactical Star
            for i in 0..<10 {
                let r = (i % 2 == 0) ? half : (half * 0.42)
                let a = (.pi * 0.5) + CGFloat(i) * (.pi / 5.0)
                let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            node.fillColor = filled ? color : .clear
            node.strokeColor = filled ? color : color.withAlphaComponent(0.45)
        }

        node.path = path
        return node
    }
}
