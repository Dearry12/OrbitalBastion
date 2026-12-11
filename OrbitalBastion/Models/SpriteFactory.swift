import SpriteKit
import UIKit

enum SpriteAssetName: String {
    case keeper        = "keeper_character"
    case prismaCore    = "prisma_core"
    case turretGatling = "turret_gatling"
    case turretLaser   = "turret_laser"
    case turretFrost   = "turret_frost"
    case shieldArc     = "shield_arc"
    case enemySwarmer  = "enemy_swarmer"
    case enemyGolem    = "enemy_golem"
    case enemySniper   = "enemy_sniper"
    case enemyBoss     = "enemy_boss"
}

enum SpriteFactory {
    static func makeSprite(_ asset: SpriteAssetName, targetSize: CGSize) -> SKSpriteNode? {
        guard UIImage(named: asset.rawValue) != nil else {
            return nil
        }
        let texture = SKTexture(imageNamed: asset.rawValue)
        texture.filteringMode = .linear
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = targetSize
        return sprite
    }
}
