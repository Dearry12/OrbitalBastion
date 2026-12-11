import Foundation

enum MetaUpgradeType: String, CaseIterable {
    case coreIntegrity   = "meta_core_hp"
    case keeperPower     = "meta_keeper_dmg"
    case tacticalReroll  = "meta_rerolls"
    case expCatalyst     = "meta_exp_gain"

    var title: String {
        switch self {
        case .coreIntegrity:  return "Reinforced Core"
        case .keeperPower:    return "Keeper Calibration"
        case .tacticalReroll: return "Tactical Reroll"
        case .expCatalyst:    return "Aether Catalyst"
        }
    }

    var benefitDescription: String {
        switch self {
        case .coreIntegrity:  return "+10 Starting Core HP"
        case .keeperPower:    return "+8% Base Keeper Damage"
        case .tacticalReroll: return "+1 Card Reroll per Run"
        case .expCatalyst:    return "+10% EXP Gain"
        }
    }

    var maxLevel: Int { 5 }

    func costForNextLevel(currentLevel: Int) -> Int {
        return 60 + (currentLevel * 55)
    }
}

final class SaveManager {
    static let shared = SaveManager()
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let bestScore      = "ob_best_score"
        static let totalKills     = "ob_total_kills"
        static let unlockedStage  = "ob_unlocked_stage"
        static let aetherShards   = "ob_aether_shards"
        static let sfxMuted       = "ob_sfx_muted"
    }

    private init() {
        if defaults.integer(forKey: Keys.unlockedStage) == 0 {
            defaults.set(1, forKey: Keys.unlockedStage)
        }
    }

    var bestScore: Int {
        defaults.integer(forKey: Keys.bestScore)
    }

    var totalKills: Int {
        defaults.integer(forKey: Keys.totalKills)
    }

    var unlockedStageCount: Int {
        max(1, defaults.integer(forKey: Keys.unlockedStage))
    }

    var aetherShards: Int {
        defaults.integer(forKey: Keys.aetherShards)
    }

    var isSFXMuted: Bool {
        get { defaults.bool(forKey: Keys.sfxMuted) }
        set { defaults.set(newValue, forKey: Keys.sfxMuted) }
    }

    func starsForStage(_ stageId: Int) -> Int {
        defaults.integer(forKey: "ob_stage_stars_\(stageId)")
    }

    func metaLevel(for type: MetaUpgradeType) -> Int {
        return min(type.maxLevel, defaults.integer(forKey: type.rawValue))
    }

    @discardableResult
    func purchaseMetaUpgrade(_ type: MetaUpgradeType) -> Bool {
        let current = metaLevel(for: type)
        guard current < type.maxLevel else { return false }
        let cost = type.costForNextLevel(currentLevel: current)
        guard aetherShards >= cost else { return false }

        defaults.set(aetherShards - cost, forKey: Keys.aetherShards)
        defaults.set(current + 1, forKey: type.rawValue)
        return true
    }

    // Computed Permanent Stat Bonuses
    var bonusCoreHP: Int { metaLevel(for: .coreIntegrity) * 10 }
    var bonusKeeperDamageMultiplier: CGFloat { 1.0 + CGFloat(metaLevel(for: .keeperPower)) * 0.08 }
    var bonusRerolls: Int { metaLevel(for: .tacticalReroll) }
    var bonusEXPMultiplier: Double { 1.0 + Double(metaLevel(for: .expCatalyst)) * 0.10 }

    @discardableResult
        func recordStageClear(stageId: Int, remainingHPPercent: Int, score: Int, kills: Int) -> Int {
            let stars = remainingHPPercent >= 80 ? 3 : (remainingHPPercent >= 45 ? 2 : 1)
            let prevStars = bestStarsByStage[stageId] ?? 0
            if stars > prevStars {
                bestStarsByStage[stageId] = stars
            }

            if stageId >= highestUnlockedStage && stageId < StageCatalog.stages.count {
                highestUnlockedStage = stageId + 1
            }

            totalKills += kills
            if score > bestScore { bestScore = score }

            // Rebalanced Shard Economy (Lebih menantang untuk Workshop progression)
            let baseReward = 15 + (stageId * 8)
            let starBonus = (stars > prevStars) ? (stars - prevStars) * 10 : 4
            let killBonus = kills / 12
            let earned = baseReward + starBonus + killBonus

            prismaShards += earned
            save()
            return earned
        }

        @discardableResult
        func recordRunStats(score: Int, kills: Int) -> Int {
            totalKills += kills
            if score > bestScore { bestScore = score }
            let consolation = max(3, kills / 15)
            prismaShards += consolation
            save()
            return consolation
        }

    private func recordRunStatsInternal(score: Int, kills: Int) {
        if score > bestScore {
            defaults.set(score, forKey: Keys.bestScore)
        }
        defaults.set(totalKills + kills, forKey: Keys.totalKills)
    }
}
