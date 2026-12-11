import Foundation

struct StageInfo {
    let id: Int
    let title: String
    let subtitle: String
    let enemyScale: CGFloat
}

enum StageCatalog {
    static let stages: [StageInfo] = [
        StageInfo(id: 1, title: "STAGE 01 // SUNLIT RUIN", subtitle: "5 Waves • Standard Swarm", enemyScale: 1.0),
        StageInfo(id: 2, title: "STAGE 02 // OBSIDIAN CANYON", subtitle: "5 Waves • Armored Vanguard", enemyScale: 1.35),
        StageInfo(id: 3, title: "STAGE 03 // ECLIPSE SANCTUM", subtitle: "5 Waves • Void Overdrive", enemyScale: 1.75)
    ]
}

struct PlayerProgress: Codable {
    var unlockedStage: Int = 1
    var bestStars: [Int: Int] = [:]
    var highScore: Int = 0
    var totalDefeated: Int = 0
}

final class SaveManager {
    static let shared = SaveManager()
    private let storageKey = "orbital_bastion_progress_v1"
    private(set) var progress: PlayerProgress

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(PlayerProgress.self, from: data) {
            self.progress = decoded
        } else {
            self.progress = PlayerProgress()
        }
    }

    func recordStageClear(stageId: Int, remainingHPPercent: Int, score: Int, kills: Int) {
        let stars: Int
        if remainingHPPercent >= 80 { stars = 3 }
        else if remainingHPPercent >= 45 { stars = 2 }
        else { stars = 1 }

        let prevStars = progress.bestStars[stageId] ?? 0
        progress.bestStars[stageId] = max(prevStars, stars)
        if stageId >= progress.unlockedStage && stageId < StageCatalog.stages.count {
            progress.unlockedStage = stageId + 1
        }
        progress.highScore = max(progress.highScore, score)
        progress.totalDefeated += kills
        save()
    }

    func recordRunStats(score: Int, kills: Int) {
        progress.highScore = max(progress.highScore, score)
        progress.totalDefeated += kills
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
