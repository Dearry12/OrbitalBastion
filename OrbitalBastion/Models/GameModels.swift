import SpriteKit

enum GamePalette {
    static let bgObsidian      = SKColor(red: 0.04, green: 0.05, blue: 0.09, alpha: 1.0)
    static let cardSurface     = SKColor(red: 0.07, green: 0.09, blue: 0.15, alpha: 0.97)
    static let cyanElectric    = SKColor(red: 0.00, green: 0.85, blue: 1.00, alpha: 1.0)
    static let solarGold       = SKColor(red: 1.00, green: 0.78, blue: 0.18, alpha: 1.0)
    static let frostIce        = SKColor(red: 0.42, green: 0.93, blue: 1.00, alpha: 1.0)
    static let crimsonAlert    = SKColor(red: 1.00, green: 0.25, blue: 0.38, alpha: 1.0)
    static let emeraldPassive  = SKColor(red: 0.18, green: 0.90, blue: 0.58, alpha: 1.0)
    static let voidPurple      = SKColor(red: 0.65, green: 0.30, blue: 1.00, alpha: 1.0)
    static let ringMetal       = SKColor(red: 0.20, green: 0.25, blue: 0.34, alpha: 1.0)
    static let radarLine       = SKColor(red: 0.11, green: 0.16, blue: 0.24, alpha: 0.55)
}

enum RingAttachmentType: String, CaseIterable {
    case deflectorShield
    case rapidGatling
    case goldenLaser
    case cyanFrost

    var displayName: String {
        switch self {
        case .deflectorShield: return "Deflector Shield"
        case .rapidGatling:    return "Rapid Gatling"
        case .goldenLaser:     return "Golden Laser"
        case .cyanFrost:       return "Frost Cone"
        }
    }

    var baseCooldown: TimeInterval {
        switch self {
        case .deflectorShield: return 0
        case .rapidGatling:    return 0.44
        case .goldenLaser:     return 1.30
        case .cyanFrost:       return 0.90
        }
    }

    var accentColor: SKColor {
        switch self {
        case .deflectorShield: return GamePalette.cyanElectric
        case .rapidGatling:    return .orange
        case .goldenLaser:     return GamePalette.solarGold
        case .cyanFrost:       return GamePalette.frostIce
        }
    }
}

struct RingSocket {
    let index: Int
    let localAngle: CGFloat
    var attachment: RingAttachmentType?
    var tier: Int = 1
    var cooldownTimer: TimeInterval = 0
}

enum EnemyType {
    case swarmer
    case golem
    case sniper
    case boss
}

enum CardCategory: String {
    case weaponUnlock  = "WEAPON"
    case weaponUpgrade = "TURRET UPGRADE"
    case keeperAttr    = "KEEPER"
    case passiveSkill  = "PASSIVE"

    var badgeColor: SKColor {
        switch self {
        case .weaponUnlock:  return GamePalette.solarGold
        case .weaponUpgrade: return SKColor.orange
        case .keeperAttr:    return GamePalette.cyanElectric
        case .passiveSkill:  return GamePalette.emeraldPassive
        }
    }
}

struct UpgradeCard {
    let id: String
    let title: String
    let subtitle: String
    let category: CardCategory

    var accentColor: SKColor { category.badgeColor }
}

enum UpgradeCatalog {
    static let allCards: [UpgradeCard] = [
        // 1. WEAPON UNLOCK / MOUNT (Mendapatkan Senjata / Perisai di Cincin)
        UpgradeCard(id: "mount_gatling", title: "Mount Gatling", subtitle: "Attach auto-firing kinetic turret to ring", category: .weaponUnlock),
        UpgradeCard(id: "mount_laser", title: "Mount Solar Laser", subtitle: "Attach piercing golden beam turret", category: .weaponUnlock),
        UpgradeCard(id: "mount_frost", title: "Mount Frost Cone", subtitle: "Attach cryo emitter that slows enemies", category: .weaponUnlock),
        UpgradeCard(id: "mount_shield", title: "Mount Aegis Shield", subtitle: "Attach curved barrier to block & parry", category: .weaponUnlock),

        // 2. WEAPON UPGRADE (Upgrade Atribut & Skill Senjata Cincin)
        UpgradeCard(id: "turret_overclock", title: "Turret Overclock", subtitle: "+30% fire rate for all ring turrets", category: .weaponUpgrade),
        UpgradeCard(id: "turret_caliber", title: "Heavy Ordnance", subtitle: "+35% damage for all ring turrets", category: .weaponUpgrade),
        UpgradeCard(id: "turret_multishot", title: "Split Barrel", subtitle: "Ring turrets fire +1 extra projectile", category: .weaponUpgrade),
        UpgradeCard(id: "wide_shield", title: "Wide Aegis Arc", subtitle: "+40% shield arc width & parry window", category: .weaponUpgrade),

        // 3. KEEPER ATTRIBUTES & SKILL (Upgrade Karakter Utama di Tengah)
        UpgradeCard(id: "keeper_triple", title: "Multi-Volley", subtitle: "+2 spread bolts fired by The Keeper", category: .keeperAttr),
        UpgradeCard(id: "keeper_haste", title: "Keeper Haste", subtitle: "+35% Keeper attack speed", category: .keeperAttr),
        UpgradeCard(id: "keeper_power", title: "Plasma Core Bolts", subtitle: "+35% Keeper bolt damage", category: .keeperAttr),
        UpgradeCard(id: "keeper_ricochet", title: "Ricochet Bolts", subtitle: "Keeper bolts bounce to nearby foes", category: .keeperAttr),

        // 4. PASSIVE & UTILITY SKILLS
        UpgradeCard(id: "orbit_blades", title: "Twin Orbit Blades", subtitle: "2 crimson blades continuously slice foes", category: .passiveSkill),
        UpgradeCard(id: "frost_nova_spin", title: "Frost Nova Spin", subtitle: "Spin ring 180° to release freezing wave", category: .passiveSkill),
        UpgradeCard(id: "vampiric_core", title: "Core Restoration", subtitle: "Heal +25% HP now & +6% per level up", category: .passiveSkill),
        UpgradeCard(id: "overdrive_amp", title: "Pulse Capacitor", subtitle: "+45% faster Overdrive Pulse recharge", category: .passiveSkill)
    ]
}
