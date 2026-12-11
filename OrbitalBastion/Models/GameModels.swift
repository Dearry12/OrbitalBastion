import SpriteKit

enum GamePalette {
    static let bgObsidian   = SKColor(red: 0.047, green: 0.059, blue: 0.094, alpha: 1.0) // #0C0F18
    static let radarLine    = SKColor(red: 0.110, green: 0.145, blue: 0.220, alpha: 0.55)
    static let ringMetal    = SKColor(red: 0.220, green: 0.260, blue: 0.350, alpha: 1.0)
    static let cyanElectric = SKColor(red: 0.000, green: 0.824, blue: 1.000, alpha: 1.0) // #00D2FF
    static let solarGold    = SKColor(red: 1.000, green: 0.820, blue: 0.251, alpha: 1.0) // #FFD140
    static let frostIce     = SKColor(red: 0.450, green: 0.940, blue: 1.000, alpha: 1.0)
    static let voidPurple   = SKColor(red: 0.686, green: 0.275, blue: 0.961, alpha: 1.0)
    static let crimsonAlert = SKColor(red: 1.000, green: 0.235, blue: 0.353, alpha: 1.0)
    static let emeraldCore  = SKColor(red: 0.180, green: 0.920, blue: 0.580, alpha: 1.0)
}

enum RingAttachmentType: String, CaseIterable {
    case deflectorShield = "Aegis Shield"
    case rapidGatling   = "Rapid Gatling"
    case goldenLaser    = "Golden Laser"
    case cyanFrost      = "Frost Cone"

    var accentColor: SKColor {
        switch self {
        case .deflectorShield: return GamePalette.cyanElectric
        case .rapidGatling:   return SKColor.orange
        case .goldenLaser:    return GamePalette.solarGold
        case .cyanFrost:      return GamePalette.frostIce
        }
    }

    var baseCooldown: TimeInterval {
        switch self {
        case .deflectorShield: return 0.0
        case .rapidGatling:   return 0.28
        case .goldenLaser:    return 0.95
        case .cyanFrost:      return 0.45
        }
    }

    var range: CGFloat {
        switch self {
        case .deflectorShield: return 0.0
        case .rapidGatling:   return 220.0
        case .goldenLaser:    return 290.0
        case .cyanFrost:      return 155.0
        }
    }
}

struct RingSocket {
    let index: Int
    let localAngle: CGFloat // Radians relative to ring rotation
    var attachment: RingAttachmentType?
    var tier: Int = 1
    var cooldownTimer: TimeInterval = 0
}

enum EnemyType {
    case swarmer   // Fast purple void creature
    case golem     // Heavy crimson tank
    case sniper    // Ranged eye-drone (shoots deflectable bolts)
    case boss      // Wave 5 Eclipse Boss
}

enum UpgradeCategory {
    case turret
    case keeper
    case ringPassive
}

struct UpgradeCard: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let category: UpgradeCategory
    let accentColor: SKColor
}

enum UpgradeCatalog {
    static let allCards: [UpgradeCard] = [
        // Turret Cards
        UpgradeCard(id: "add_laser", title: "GOLDEN LASER", subtitle: "Mounts a piercing sniper laser spire to the orbital ring.", category: .turret, accentColor: GamePalette.solarGold),
        UpgradeCard(id: "add_frost", title: "FROST CONE", subtitle: "Mounts a cryo emitter that slows foes & enables Shatter Crits.", category: .turret, accentColor: GamePalette.frostIce),
        UpgradeCard(id: "add_gatling", title: "RAPID GATLING", subtitle: "Mounts a high-cadence kinetic turret to an open socket.", category: .turret, accentColor: .orange),
        UpgradeCard(id: "turret_overclock", title: "RING OVERCLOCK", subtitle: "Increases fire rate of all mounted turrets by +25%.", category: .turret, accentColor: GamePalette.solarGold),

        // Keeper Cards
        UpgradeCard(id: "keeper_triple", title: "TRIPLE SHOT", subtitle: "The Keeper fires three light bolts in a spread.", category: .keeper, accentColor: GamePalette.voidPurple),
        UpgradeCard(id: "keeper_ricochet", title: "RICOCHET BOLTS", subtitle: "Keeper projectiles bounce to 1 nearby enemy.", category: .keeper, accentColor: GamePalette.cyanElectric),
        UpgradeCard(id: "keeper_pierce", title: "SOLAR PIERCE", subtitle: "Keeper bolts pierce through up to 2 enemies.", category: .keeper, accentColor: GamePalette.solarGold),
        UpgradeCard(id: "keeper_haste", title: "KEEPER HASTE", subtitle: "Increases The Keeper's attack speed by +35%.", category: .keeper, accentColor: GamePalette.voidPurple),

        // Ring Passive Cards
        UpgradeCard(id: "frost_nova_spin", title: "FROST NOVA SPIN", subtitle: "Spinning 180° releases a freezing shockwave around the ring.", category: .ringPassive, accentColor: GamePalette.frostIce),
        UpgradeCard(id: "wide_shield", title: "WIDE AEGIS ARC", subtitle: "Expands Deflector Shield arc width by +40%.", category: .ringPassive, accentColor: GamePalette.cyanElectric),
        UpgradeCard(id: "orbit_blades", title: "TWIN ORBIT BLADES", subtitle: "Two energy blades orbit outside the ring, slicing foes.", category: .ringPassive, accentColor: GamePalette.crimsonAlert),
        UpgradeCard(id: "vampiric_core", title: "CORE RESTORE", subtitle: "Restores +20 Prisma Core HP immediately & +5 per level.", category: .ringPassive, accentColor: GamePalette.emeraldCore)
    ]
}
