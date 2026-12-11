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
    static let commonSilver    = SKColor(red: 0.68, green: 0.76, blue: 0.86, alpha: 1.0)
    static let rareAzure       = SKColor(red: 0.12, green: 0.72, blue: 1.00, alpha: 1.0)
    static let epicAmethyst    = SKColor(red: 0.78, green: 0.36, blue: 1.00, alpha: 1.0)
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
        case .rapidGatling:    return 0.42
        case .goldenLaser:     return 1.25
        case .cyanFrost:       return 0.88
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
    case weaponUpgrade = "TURRET"
    case keeperAttr    = "KEEPER"
    case passiveSkill  = "PASSIVE"
}

enum CardRarity: String {
    case common = "COMMON"
    case rare   = "RARE"
    case epic   = "EPIC"

    var color: SKColor {
        switch self {
        case .common: return GamePalette.commonSilver
        case .rare:   return GamePalette.rareAzure
        case .epic:   return GamePalette.epicAmethyst
        }
    }

    var dropWeight: Int {
        switch self {
        case .common: return 55
        case .rare:   return 32
        case .epic:   return 13
        }
    }
}

struct UpgradeCard {
    let id: String
    let title: String
    let subtitle: String
    let category: CardCategory
    let rarity: CardRarity

    var accentColor: SKColor { rarity.color }
}

enum UpgradeCatalog {
    static let allCards: [UpgradeCard] = [
        // COMMON CARDS (55% Weight — Reliable Foundation)
        UpgradeCard(id: "mount_gatling", title: "Mount Gatling", subtitle: "Attach auto-firing kinetic turret to ring", category: .weaponUnlock, rarity: .common),
        UpgradeCard(id: "mount_frost", title: "Mount Frost Cone", subtitle: "Attach cryo emitter that chills enemies", category: .weaponUnlock, rarity: .common),
        UpgradeCard(id: "keeper_haste", title: "Keeper Haste", subtitle: "+30% Keeper attack speed", category: .keeperAttr, rarity: .common),
        UpgradeCard(id: "vampiric_core", title: "Core Restoration", subtitle: "Heal +30 HP now & +8 HP per level up", category: .passiveSkill, rarity: .common),

        // RARE CARDS (32% Weight — Tactical Power Spikes)
        UpgradeCard(id: "mount_laser", title: "Mount Solar Laser", subtitle: "Attach piercing golden beam turret", category: .weaponUnlock, rarity: .rare),
        UpgradeCard(id: "mount_shield", title: "Mount Aegis Shield", subtitle: "Attach curved barrier to block & parry", category: .weaponUnlock, rarity: .rare),
        UpgradeCard(id: "turret_overclock", title: "Turret Overclock", subtitle: "+32% fire rate for all ring turrets", category: .weaponUpgrade, rarity: .rare),
        UpgradeCard(id: "turret_caliber", title: "Heavy Ordnance", subtitle: "+38% damage for all ring turrets", category: .weaponUpgrade, rarity: .rare),
        UpgradeCard(id: "keeper_power", title: "Plasma Core Bolts", subtitle: "+38% Keeper bolt damage", category: .keeperAttr, rarity: .rare),
        UpgradeCard(id: "overdrive_amp", title: "Pulse Capacitor", subtitle: "+45% faster Overdrive Pulse recharge", category: .passiveSkill, rarity: .rare),

        // EPIC CARDS (13% Weight — Build-Defining Upgrades)
        UpgradeCard(id: "turret_multishot", title: "Split Barrel", subtitle: "Ring turrets fire +1 extra projectile", category: .weaponUpgrade, rarity: .epic),
        UpgradeCard(id: "wide_shield", title: "Wide Aegis Arc", subtitle: "+45% shield arc width & parry window", category: .weaponUpgrade, rarity: .epic),
        UpgradeCard(id: "keeper_triple", title: "Multi-Volley", subtitle: "+2 spread bolts fired by The Keeper", category: .keeperAttr, rarity: .epic),
        UpgradeCard(id: "keeper_ricochet", title: "Ricochet Bolts", subtitle: "Keeper bolts bounce to nearby foes", category: .keeperAttr, rarity: .epic),
        UpgradeCard(id: "orbit_blades", title: "Twin Orbit Blades", subtitle: "2 crimson blades continuously slice foes", category: .passiveSkill, rarity: .epic),
        UpgradeCard(id: "frost_nova_spin", title: "Frost Nova Spin", subtitle: "Spin ring 180° to release freezing wave", category: .passiveSkill, rarity: .epic)
    ]

    /// Mengambil kartu acak dengan bobot Rarity & menjamin minimal 1 kartu Rare/Epic setiap level-up
    static func drawDraft(from pool: [UpgradeCard], count: Int = 3) -> [UpgradeCard] {
        guard pool.count > count else { return pool.shuffled() }
        var remaining = pool
        var picked: [UpgradeCard] = []

        for slot in 0..<count {
            let candidates: [UpgradeCard]
            if slot == count - 1 && !picked.contains(where: { $0.rarity != .common }) {
                let highTier = remaining.filter { $0.rarity != .common }
                candidates = highTier.isEmpty ? remaining : highTier
            } else {
                candidates = remaining
            }

            let totalWeight = candidates.reduce(0) { $0 + $1.rarity.dropWeight }
            var roll = Int.random(in: 1...max(1, totalWeight))
            var chosen = candidates[0]
            for card in candidates {
                roll -= card.rarity.dropWeight
                if roll <= 0 {
                    chosen = card
                    break
                }
            }

            picked.append(chosen)
            remaining.removeAll { $0.id == chosen.id }
        }
        return picked.shuffled()
    }
}
