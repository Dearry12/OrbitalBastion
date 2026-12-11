import SpriteKit
import UIKit

enum SpriteAssetName: String {
    case prismaCore      = "prisma_core"
    case keeper          = "keeper"
    case turretGatling   = "turret_gatling"
    case turretLaser     = "turret_laser"
    case turretFrost     = "turret_frost"
    case shieldArc       = "shield_arc"
    case enemySwarmer    = "enemy_swarmer"
    case enemyGolem      = "enemy_golem"
    case enemySniper     = "enemy_sniper"
    case enemyBoss       = "enemy_boss"

    // Optional Custom Skill Card Icons
    case iconOrbitBlades = "icon_orbit_blades"
    case iconFrostNova   = "icon_frost_nova"
    case iconOverclock   = "icon_overclock"
    case iconCoreHeal    = "icon_core_heal"
}

enum SpriteFactory {
    static func makeSprite(_ asset: SpriteAssetName, targetSize: CGSize) -> SKSpriteNode? {
        guard let uiImage = UIImage(named: asset.rawValue) else {
            return nil
        }
        let texture = SKTexture(image: uiImage)
        texture.filteringMode = .linear
        let node = SKSpriteNode(texture: texture)
        node.size = targetSize
        return node
    }
}
