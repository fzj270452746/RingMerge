import Foundation
import CoreGraphics

/// 表示一个持续旋转的麻将圆环，负责维护半径、速度、方向和牌数组。
struct RingModel: Identifiable, Codable {
    let id: Int
    var name: String
    var radius: CGFloat
    var speed: Double
    var direction: Double
    var tiles: [TileModel]
    var isFrozen: Bool

    /// 根据圆环配置创建均匀分布的牌。
    init(id: Int, name: String, radius: CGFloat, speed: Double, direction: Double, tileCount: Int, generator: inout SeededRandomGenerator, specialChance: Double) {
        self.id = id
        self.name = name
        self.radius = radius
        self.speed = speed
        self.direction = direction
        self.isFrozen = false
        self.tiles = (0..<tileCount).map { index in
            let angle = (Double.pi * 2.0 / Double(tileCount)) * Double(index)
            return TileFactory.makeTile(ringIndex: id, angle: angle, generator: &generator, specialChance: specialChance)
        }
    }
}

/// 提供牌生成逻辑，确保普通数字牌和特殊牌概率集中管理。
enum TileFactory {
    /// 生成一张新牌，特殊牌仍保留 1 到 9 的基础数值以支持稳定匹配。
    static func makeTile(ringIndex: Int, angle: Double, generator: inout SeededRandomGenerator, specialChance: Double) -> TileModel {
        let value = Int.random(in: 1...9, using: &generator)
        let roll = Double.random(in: 0...1, using: &generator)
        let type: TileType
        if roll < specialChance {
            type = [.wild, .freeze, .bomb, .doubleScore, .shuffle].randomElement(using: &generator) ?? .wild
        } else {
            type = .normal
        }
        return TileModel(value: value, ringIndex: ringIndex, angle: angle, type: type)
    }
}

/// 一个轻量级可复现随机数生成器，用于每日挑战和固定关卡布局。
struct SeededRandomGenerator: RandomNumberGenerator {
    private var state: UInt64

    /// 使用传入种子初始化生成器，避免零状态导致随机序列退化。
    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    /// 生成下一个随机 UInt64。
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
