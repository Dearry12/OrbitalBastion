import SpriteKit

enum GamePalette {
    static let bgObsidian     = SKColor(red: 0.04, green: 0.06, blue: 0.10, alpha: 1.0)
    static let radarLine      = SKColor(red: 0.10, green: 0.22, blue: 0.34, alpha: 0.45)
    static let cardSurface    = SKColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 0.94)
    static let ringMetal      = SKColor(red: 0.18, green: 0.23, blue: 0.32, alpha: 1.0)
    static let cyanElectric   = SKColor(red: 0.00, green: 0.85, blue: 1.00, alpha: 1.0)
    static let solarGold      = SKColor(red: 1.00, green: 0.78, blue: 0.20, alpha: 1.0)
    static let frostIce       = SKColor(red: 0.42, green: 0.94, blue: 1.00, alpha: 1.0)
    static let crimsonAlert   = SKColor(red: 1.00, green: 0.24, blue: 0.38, alpha: 1.0)
    static let voidPurple     = SKColor(red: 0.56, green: 0.26, blue: 0.96, alpha: 1.0)
    static let emeraldPassive = SKColor(red: 0.18, green: 0.92, blue: 0.58, alpha: 1.0)

    // Rarity Colors
    static let commonSilver   = SKColor(red: 0.72, green: 0.78, blue: 0.86, alpha: 1.0)
    static let rareAzure      = SKColor(red: 0.12, green: 0.76, blue: 1.00, alpha: 1.0)
    static let epicAmethyst   = SKColor(red: 0.84, green: 0.36, blue: 1.00, alpha: 1.0)
}

enum SocketAttachmentType: String, CaseIterable {
    case rapidGatling
    case goldenLaser
    case cyanFrost
    case deflectorShield

    var displayName: String {
        switch self {
        case .rapidGatling:   return "Rapid Gatling"
        case .goldenLaser:    return "Solar Laser"
        case .cyanFrost:      return "Frost Cone"
        case .deflectorShield: return "Aegis Shield"
        }
    }

    var accentColor: SKColor {
        switch self {
        case .rapidGatling:   return .orange
        case .goldenLaser:    return GamePalette.solarGold
        case .cyanFrost:      return GamePalette.frostIce
        case .deflectorShield: return GamePalette.cyanElectric
        }
    }

    var baseCooldown: TimeInterval {
        switch self {
        case .rapidGatling:   return 0.42
        case .goldenLaser:    return 1.35
        case .cyanFrost:      return 0.95
        case .deflectorShield: return 0.0
        }
    }
}

enum EnemyType {
    case swarmer
    case golem
    case sniper
    case boss
}

enum UpgradeCategory: String {
    case ringMount   = "RING MOUNT"
    case turretMod   = "TURRET MOD"
    case keeperMod   = "KEEPER MOD"
    case passive     = "CORE PASSIVE"

    var badgeColor: SKColor {
        switch self {
        case .ringMount: return GamePalette.solarGold
        case .turretMod: return GamePalette.cyanElectric
        case .keeperMod: return GamePalette.crimsonAlert
        case .passive:   return GamePalette.emeraldPassive
        }
    }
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
        case .common: return 38
        case .rare:   return 40
        case .epic:   return 22
        }
    }
}

struct UpgradeCard {
    let id: String
    let title: String
    let description: String
    let category: UpgradeCategory
    let rarity: CardRarity
}

struct AcquiredUpgradeEntry {
    let card: UpgradeCard
    var count: Int
}

enum UpgradeCatalog {
    static let allCards: [UpgradeCard] = [
        // Ring Attachments
        UpgradeCard(id: "mount_gatling", title: "Mount Rapid Gatling", description: "Install or upgrade Gatling turret on ring", category: .ringMount, rarity: .common),
        UpgradeCard(id: "mount_frost", title: "Mount Frost Emitter", description: "Install or upgrade Frost Cone turret on ring", category: .ringMount, rarity: .common),
        UpgradeCard(id: "mount_shield", title: "Mount Aegis Shield", description: "Install or upgrade curved Parry Shield arc", category: .ringMount, rarity: .common),
        UpgradeCard(id: "mount_laser", title: "Mount Solar Laser", description: "Install or upgrade piercing Laser Cannon", category: .ringMount, rarity: .rare),

        // Turret & Shield Modifiers
        UpgradeCard(id: "turret_overclock", title: "Overclock Servos", description: "+34% fire rate for all mounted ring turrets", category: .turretMod, rarity: .common),
        UpgradeCard(id: "turret_caliber", title: "Heavy Caliber", description: "+40% damage for all mounted ring turrets", category: .turretMod, rarity: .rare),
        UpgradeCard(id: "wide_shield", title: "Aegis Expansion", description: "Widen all Deflector Shield arcs by +45%", category: .turretMod, rarity: .rare),
        UpgradeCard(id: "turret_multishot", title: "Split Barrels", description: "Ring turrets fire +1 extra parallel projectile", category: .turretMod, rarity: .epic),

        // Keeper Modifiers
        UpgradeCard(id: "keeper_haste", title: "Keeper Haste", description: "+26% Keeper firing cadence", category: .keeperMod, rarity: .common),
        UpgradeCard(id: "keeper_power", title: "Prisma Overload", description: "+32% Keeper bolt damage", category: .keeperMod, rarity: .common),
        UpgradeCard(id: "keeper_triple", title: "Triple Split Bolts", description: "Keeper fires +2 angled energy bolts", category: .keeperMod, rarity: .rare),
        UpgradeCard(id: "keeper_ricochet", title: "Chain Ricochet", description: "Keeper bolts bounce to +1 nearby enemy", category: .keeperMod, rarity: .epic),

        // Core Passives
        UpgradeCard(id: "vampiric_core", title: "Vampiric Matrix", description: "+30 Max HP & heal +8 HP on every level-up", category: .passive, rarity: .common),
        UpgradeCard(id: "overdrive_amp", title: "Pulse Capacitor", description: "+45% Overdrive energy gained from kills, orbs & parries", category: .passive, rarity: .rare),
        UpgradeCard(id: "orbit_blades", title: "Crimson Sawblades", description: "2 orbiting blades shred foes & enemy orbs", category: .passive, rarity: .epic),
        UpgradeCard(id: "frost_nova_spin", title: "Kinetic Frost Nova", description: "Spinning ring fast unleashes a Frost Nova", category: .passive, rarity: .epic)
    ]

    /// Mengambil kartu dengan peluang Rare & Epic lebih tinggi, serta mode khusus Boss Relic (hanya Rare & Epic)
    static func drawDraft(from pool: [UpgradeCard], count: Int = 3, playerLevel: Int = 1, bossRewardOnly: Bool = false) -> [UpgradeCard] {
        var filteredPool = bossRewardOnly ? pool.filter { $0.rarity != .common } : pool
        if filteredPool.count < count {
            filteredPool = pool
        }
        guard filteredPool.count > count else { return filteredPool.shuffled() }

        var remaining = filteredPool
        var picked: [UpgradeCard] = []

        for slot in 0..<count {
            let candidates: [UpgradeCard]
            if slot == count - 1 && !picked.contains(where: { $0.rarity != .common }) {
                let highTier = remaining.filter { $0.rarity != .common }
                candidates = highTier.isEmpty ? remaining : highTier
            } else {
                candidates = remaining
            }

            let levelEpicBonus = min(16, max(0, (playerLevel - 1) * 2))
            let totalWeight = candidates.reduce(0) { sum, card in
                let weight: Int
                if bossRewardOnly {
                    weight = (card.rarity == .epic) ? 45 : 55
                } else {
                    weight = (card.rarity == .epic) ? (card.rarity.dropWeight + levelEpicBonus) : card.rarity.dropWeight
                }
                return sum + weight
            }

            var roll = Int.random(in: 1...max(1, totalWeight))
            var chosen = candidates[0]
            for card in candidates {
                let weight: Int
                if bossRewardOnly {
                    weight = (card.rarity == .epic) ? 45 : 55
                } else {
                    weight = (card.rarity == .epic) ? (card.rarity.dropWeight + levelEpicBonus) : card.rarity.dropWeight
                }
                roll -= weight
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
