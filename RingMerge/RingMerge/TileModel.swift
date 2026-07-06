import Foundation
import SwiftUI

/// 表示麻将环合并游戏中的牌类型，包含普通数字牌和原创特殊牌。
enum TileType: String, Codable, CaseIterable, Identifiable {
    case normal
    case wild
    case freeze
    case bomb
    case doubleScore
    case shuffle

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .normal: return "Number"
        case .wild: return "Wild"
        case .freeze: return "Freeze"
        case .bomb: return "Bomb"
        case .doubleScore: return "Double"
        case .shuffle: return "Shuffle"
        }
    }
}

/// 表示一张原创数字麻将风格牌，保存数值、圆环来源、角度和选中状态。
struct TileModel: Identifiable, Codable, Equatable {
    let id: UUID
    var value: Int
    var ringIndex: Int
    var angle: Double
    var type: TileType
    var isSelected: Bool

    var effectiveValue: Int? {
        type == .wild ? nil : value
    }

    var label: String {
        type == .normal ? "\(value)" : type.displayName
    }

    var shortLabel: String {
        switch type {
        case .normal: return "\(value)"
        case .wild: return "W"
        case .freeze: return "F"
        case .bomb: return "B"
        case .doubleScore: return "2x"
        case .shuffle: return "S"
        }
    }

    var themeColor: Color {
        switch type {
        case .wild: return .cyan
        case .freeze: return .blue
        case .bomb: return .orange
        case .doubleScore: return .yellow
        case .shuffle: return .purple
        case .normal:
            switch value {
            case 1...3: return .green
            case 4...6: return .mint
            default: return .red
            }
        }
    }

    /// 创建一张指定圆环和角度的牌。
    init(id: UUID = UUID(), value: Int, ringIndex: Int, angle: Double, type: TileType = .normal, isSelected: Bool = false) {
        self.id = id
        self.value = max(1, min(9, value))
        self.ringIndex = ringIndex
        self.angle = angle
        self.type = type
        self.isSelected = isSelected
    }
}

/// 表示一次消除判断的结果，用于场景动画、得分和成就统计。
struct MatchResult {
    let isMatch: Bool
    let isTriple: Bool
    let isSequence: Bool
    let usesWild: Bool
    let baseScore: Int

    static let failed = MatchResult(isMatch: false, isTriple: false, isSequence: false, usesWild: false, baseScore: 0)
}
