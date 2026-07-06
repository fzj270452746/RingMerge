import SpriteKit
import SwiftUI

/// 负责 SpriteKit 游戏画面，包含三圈牌节点、旋转更新、点击检测和消除动画。
final class GameScene: SKScene {
    private let manager: GameManager
    private var tileNodes: [UUID: SKNode] = [:]
    private var selectedIDs: [UUID] = []
    private var lastUpdateTime: TimeInterval = 0
    private let ringLayer = SKNode()
    private let tileLayer = SKNode()
    private let effectLayer = SKNode()

    /// 使用外部游戏管理器创建场景，保证 SwiftUI 与 SpriteKit 状态一致。
    init(size: CGSize, manager: GameManager) {
        self.manager = manager
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = UIColor(red: 0.02, green: 0.04, blue: 0.07, alpha: 1)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("不支持从 storyboard 初始化 GameScene")
    }

    /// 场景加载后创建固定层级。
    override func didMove(to view: SKView) {
        removeAllChildren()
        addChild(ringLayer)
        addChild(tileLayer)
        addChild(effectLayer)
        drawRingGuides()
        syncTileNodes(animated: false)
    }

    /// 尺寸变化时重绘圆环辅助线。
    override func didChangeSize(_ oldSize: CGSize) {
        drawRingGuides()
    }

    /// 每帧更新圆环角度、牌节点位置和视觉状态。
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
        }
        let delta = min(0.05, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime

        syncTileNodes(animated: true)
        updateAngles(deltaTime: delta, currentTime: currentTime)
        updateTilePositions()
        updateTileHighlights()
    }

    /// 处理玩家点击牌节点。
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard manager.endState == .none, let touch = touches.first else { return }
        let location = touch.location(in: self)
        guard let tileID = tileID(at: location),
              let touchedTile = tile(for: tileID) else { return }

        if selectedIDs.contains(tileID) {
            AudioManager.shared.playTileTap()
            deselect(tileID)
            return
        }
        guard !selectedIDs.contains(where: { tile(for: $0)?.ringIndex == touchedTile.ringIndex }) else {
            playWrongRingFeedback(on: tileID)
            return
        }

        selectedIDs.append(tileID)
        manager.setSelected(tileID: tileID, selected: true)
        AudioManager.shared.playTileTap()
        if selectedIDs.count == 3 {
            resolveSelection()
        }
    }

    /// 更新所有牌的逻辑角度。
    private func updateAngles(deltaTime: TimeInterval, currentTime: TimeInterval) {
        let scale = manager.speedScale(at: currentTime)
        guard scale > 0 else { return }
        for ringIndex in manager.rings.indices {
            guard !manager.rings[ringIndex].isFrozen else { continue }
            let ring = manager.rings[ringIndex]
            for tileIndex in manager.rings[ringIndex].tiles.indices {
                manager.rings[ringIndex].tiles[tileIndex].angle += ring.speed * ring.direction * deltaTime * scale
            }
        }
    }

    /// 根据角度把每张牌放置到对应圆环位置。
    private func updateTilePositions() {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let scale = layoutScale
        for ring in manager.rings {
            let radius = ring.radius * scale
            for tile in ring.tiles {
                guard let node = tileNodes[tile.id] else { continue }
                node.position = CGPoint(
                    x: center.x + cos(tile.angle) * radius,
                    y: center.y + sin(tile.angle) * radius
                )
                node.zRotation = CGFloat(tile.angle) + .pi / 2
            }
        }
    }

    /// 同步模型中的牌和场景节点，新增牌使用飞入淡入动画。
    private func syncTileNodes(animated: Bool) {
        let modelIDs = Set(manager.rings.flatMap { $0.tiles.map(\.id) })
        for (id, node) in tileNodes where !modelIDs.contains(id) {
            node.run(.sequence([.group([.scale(to: 0.2, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
            tileNodes.removeValue(forKey: id)
        }

        for tile in manager.rings.flatMap(\.tiles) where tileNodes[tile.id] == nil {
            let node = makeTileNode(for: tile)
            tileLayer.addChild(node)
            tileNodes[tile.id] = node
            if animated {
                node.alpha = 0
                node.setScale(0.2)
                node.run(.group([.fadeIn(withDuration: 0.22), .scale(to: 1, duration: 0.22)]))
            }
        }
    }

    /// 根据选中状态、提示状态更新高亮、缩放和层级。
    private func updateTileHighlights() {
        let hintIDs = manager.highlightedHintIDs
        for tile in manager.rings.flatMap(\.tiles) {
            guard let node = tileNodes[tile.id],
                  let body = node.childNode(withName: "body") as? SKShapeNode,
                  let selectionHalo = node.childNode(withName: "selectionHalo") as? SKShapeNode,
                  let selectionBadge = node.childNode(withName: "selectionBadge") as? SKShapeNode else { continue }
            let isSelected = selectedIDs.contains(tile.id)
            let isHinted = hintIDs.contains(tile.id)
            let shouldHighlight = isSelected || isHinted

            body.lineWidth = shouldHighlight ? 3 : 1.4
            body.strokeColor = isSelected ? .systemYellow : (isHinted ? .systemYellow : tileBorderColor(for: tile))
            selectionHalo.isHidden = !shouldHighlight
            selectionHalo.alpha = isSelected ? 1.0 : 0.72
            selectionHalo.strokeColor = isSelected ? .systemYellow : .systemMint
            selectionBadge.isHidden = !isSelected
            node.zPosition = isSelected ? 30 : (isHinted ? 20 : 0)
            node.setScale(isSelected ? 1.23 : (isHinted ? 1.12 : 1.0))
            node.alpha = isHinted ? 1.0 : 0.96
        }
    }

    /// 判断三张已选牌并播放成功或失败动画。
    private func resolveSelection() {
        let selectedTiles = selectedIDs.compactMap { tile(for: $0) }
        let result = manager.evaluateMatch(selectedTiles)
        if result.isMatch {
            AudioManager.shared.playMatch()
            playMergeAnimation(for: selectedIDs, message: result.isTriple ? "Triple Match!" : "Sequence!")
            let idsToClear = selectedIDs
            selectedIDs.removeAll()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                _ = self.manager.consumeMatchedTiles(selectedTiles, now: self.lastUpdateTime)
                for id in idsToClear {
                    self.manager.setSelected(tileID: id, selected: false)
                }
            }
        } else {
            AudioManager.shared.playError()
            playErrorAnimation(for: selectedIDs)
            let idsToClear = selectedIDs
            selectedIDs.removeAll()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                idsToClear.forEach { self.manager.setSelected(tileID: $0, selected: false) }
                self.manager.registerFailedSelection()
            }
        }
    }

    /// 取消指定牌的选中状态。
    private func deselect(_ tileID: UUID) {
        selectedIDs.removeAll { $0 == tileID }
        manager.setSelected(tileID: tileID, selected: false)
    }

    /// 绘制三圈霓虹辅助环。
    private func drawRingGuides() {
        ringLayer.removeAllChildren()
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        for ring in manager.rings {
            let circle = SKShapeNode(circleOfRadius: ring.radius * layoutScale)
            circle.position = center
            circle.strokeColor = UIColor.systemMint.withAlphaComponent(0.28)
            circle.lineWidth = 2
            circle.glowWidth = 8
            ringLayer.addChild(circle)
        }
    }

    /// 创建单张牌的 SpriteKit 节点。
    private func makeTileNode(for tile: TileModel) -> SKNode {
        let root = SKNode()
        root.name = tile.id.uuidString
        let size = CGSize(width: 42 * layoutScale, height: 58 * layoutScale)

        let shadow = SKShapeNode(rectOf: size, cornerRadius: 8 * layoutScale)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.32)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 2 * layoutScale, y: -3 * layoutScale)
        shadow.zPosition = -1
        root.addChild(shadow)

        let selectionHalo = SKShapeNode(rectOf: CGSize(width: 52 * layoutScale, height: 68 * layoutScale), cornerRadius: 13 * layoutScale)
        selectionHalo.name = "selectionHalo"
        selectionHalo.fillColor = .clear
        selectionHalo.strokeColor = .systemYellow
        selectionHalo.lineWidth = 4 * layoutScale
        selectionHalo.isHidden = true
        selectionHalo.zPosition = -0.5
        root.addChild(selectionHalo)

        let body = SKShapeNode(rectOf: size, cornerRadius: 10 * layoutScale)
        body.name = "body"
        body.fillColor = tileFaceColor(for: tile)
        body.strokeColor = tileBorderColor(for: tile)
        body.lineWidth = 1.4
        body.glowWidth = 0
        root.addChild(body)

        let highlight = SKShapeNode(rectOf: CGSize(width: 30 * layoutScale, height: 5 * layoutScale), cornerRadius: 2.5 * layoutScale)
        highlight.fillColor = UIColor.white.withAlphaComponent(0.58)
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: 0, y: 21 * layoutScale)
        root.addChild(highlight)

        let corner = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        corner.text = tile.type == .normal ? "\(tile.value)" : tile.shortLabel
        corner.fontSize = 8 * layoutScale
        corner.fontColor = tileInkColor(for: tile)
        corner.horizontalAlignmentMode = .left
        corner.verticalAlignmentMode = .center
        corner.position = CGPoint(x: -14 * layoutScale, y: 16 * layoutScale)
        root.addChild(corner)

        let label = SKLabelNode(fontNamed: "PingFangSC-Semibold")
        label.text = tileFaceSymbol(for: tile)
        label.fontSize = 24 * layoutScale
        label.fontColor = tileInkColor(for: tile)
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 1 * layoutScale)
        root.addChild(label)

        let caption = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        caption.text = tile.type == .normal ? "萬" : tile.type.displayName
        caption.fontSize = 7 * layoutScale
        caption.fontColor = tileInkColor(for: tile).withAlphaComponent(0.82)
        caption.verticalAlignmentMode = .center
        caption.position = CGPoint(x: 0, y: -19 * layoutScale)
        root.addChild(caption)

        let selectionBadge = SKShapeNode(circleOfRadius: 6 * layoutScale)
        selectionBadge.name = "selectionBadge"
        selectionBadge.fillColor = .systemYellow
        selectionBadge.strokeColor = .white
        selectionBadge.lineWidth = 1.4 * layoutScale
        selectionBadge.position = CGPoint(x: 16 * layoutScale, y: 23 * layoutScale)
        selectionBadge.isHidden = true
        root.addChild(selectionBadge)
        return root
    }

    /// 播放更醒目的成功合并动画、扩散光圈和粒子光点。
    private func playMergeAnimation(for ids: [UUID], message: String) {
        ids.compactMap { tileNodes[$0] }.forEach { node in
            node.run(.sequence([
                .scale(to: 1.5, duration: 0.08),
                .wait(forDuration: 0.04),
                .scale(to: 0.1, duration: 0.18)
            ]))
            spawnSpark(at: node.position, color: .systemYellow)
            spawnImpactRing(at: node.position, color: .systemMint)
        }
        showSuccessBanner(message)
    }

    /// 播放错误选择红色闪烁动画。
    private func playErrorAnimation(for ids: [UUID]) {
        ids.compactMap { tileNodes[$0]?.childNode(withName: "body") as? SKShapeNode }.forEach { body in
            body.run(.sequence([
                .colorize(with: .systemRed, colorBlendFactor: 0.9, duration: 0.06),
                .colorize(withColorBlendFactor: 0, duration: 0.18)
            ]))
        }
        showFloatingText("Try Again", color: .systemRed)
    }

    /// 播放同圈重复选择的轻微反馈。
    private func playWrongRingFeedback(on id: UUID) {
        tileNodes[id]?.run(.sequence([.moveBy(x: 6, y: 0, duration: 0.04), .moveBy(x: -12, y: 0, duration: 0.08), .moveBy(x: 6, y: 0, duration: 0.04)]))
    }

    /// 在指定位置生成更密集的粒子光点。
    private func spawnSpark(at position: CGPoint, color: UIColor = .systemMint) {
        for index in 0..<14 {
            let dot = SKShapeNode(circleOfRadius: 3 * layoutScale)
            dot.fillColor = index.isMultiple(of: 2) ? color : .white
            dot.strokeColor = .clear
            dot.glowWidth = 5
            dot.position = position
            dot.zPosition = 120
            effectLayer.addChild(dot)
            let angle = Double(index) / 14.0 * Double.pi * 2
            let distance = CGFloat(index.isMultiple(of: 2) ? 52 : 38) * layoutScale
            let vector = CGVector(dx: cos(angle) * distance, dy: sin(angle) * distance)
            dot.run(.sequence([.group([.move(by: vector, duration: 0.42), .fadeOut(withDuration: 0.42)]), .removeFromParent()]))
        }
    }

    /// 在指定位置生成扩散冲击圈，强调成功匹配的瞬间。
    private func spawnImpactRing(at position: CGPoint, color: UIColor) {
        let ring = SKShapeNode(circleOfRadius: 16 * layoutScale)
        ring.fillColor = .clear
        ring.strokeColor = color
        ring.lineWidth = 3 * layoutScale
        ring.glowWidth = 8
        ring.position = position
        ring.zPosition = 110
        effectLayer.addChild(ring)
        ring.run(.sequence([
            .group([
                .scale(to: 2.6, duration: 0.36),
                .fadeOut(withDuration: 0.36)
            ]),
            .removeFromParent()
        ]))
    }

    /// 显示醒目的英文成功提示牌。
    private func showSuccessBanner(_ text: String) {
        let container = SKNode()
        container.position = CGPoint(x: size.width / 2, y: size.height / 2 + 34)
        container.zPosition = 150
        effectLayer.addChild(container)

        let background = SKShapeNode(rectOf: CGSize(width: 230 * layoutScale, height: 58 * layoutScale), cornerRadius: 18 * layoutScale)
        background.fillColor = UIColor.black.withAlphaComponent(0.72)
        background.strokeColor = .systemYellow
        background.lineWidth = 2.5 * layoutScale
        background.glowWidth = 8
        container.addChild(background)

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 30 * layoutScale
        label.fontColor = .systemYellow
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 2 * layoutScale)
        container.addChild(label)

        container.setScale(0.55)
        container.run(.sequence([
            .group([
                .scale(to: 1.08, duration: 0.14),
                .fadeIn(withDuration: 0.1)
            ]),
            .scale(to: 1.0, duration: 0.08),
            .wait(forDuration: 0.42),
            .group([
                .moveBy(x: 0, y: 40 * layoutScale, duration: 0.28),
                .fadeOut(withDuration: 0.28)
            ]),
            .removeFromParent()
        ]))
    }

    /// 显示英文浮动文本。
    private func showFloatingText(_ text: String, color: UIColor) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 24 * layoutScale
        label.fontColor = color
        label.position = CGPoint(x: size.width / 2, y: size.height / 2 + 20)
        label.zPosition = 100
        effectLayer.addChild(label)
        label.run(.sequence([.group([.moveBy(x: 0, y: 54, duration: 0.55), .fadeOut(withDuration: 0.55)]), .removeFromParent()]))
    }

    /// 找到点击位置对应的 tile id。
    private func tileID(at location: CGPoint) -> UUID? {
        nodes(at: location).compactMap { node -> UUID? in
            var current: SKNode? = node
            while let candidate = current {
                if let name = candidate.name, let id = UUID(uuidString: name) {
                    return id
                }
                current = candidate.parent
            }
            return nil
        }.first
    }

    /// 根据 id 在管理器中查找牌模型。
    private func tile(for id: UUID) -> TileModel? {
        manager.rings.flatMap(\.tiles).first { $0.id == id }
    }

    /// 返回数字牌的原创英文系列名。
    private func tileFamilyName(_ value: Int) -> String {
        switch value {
        case 1: return "Bamboo One"
        case 2: return "Bamboo Two"
        case 3: return "Bamboo Three"
        case 4: return "Jade Four"
        case 5: return "Jade Five"
        case 6: return "Jade Six"
        case 7: return "Flame Seven"
        case 8: return "Flame Eight"
        default: return "Dragon Nine"
        }
    }

    /// 返回麻将牌面的主符号。
    private func tileFaceSymbol(for tile: TileModel) -> String {
        switch tile.type {
        case .normal:
            let symbols = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
            return symbols[tile.value - 1]
        case .wild: return "發"
        case .freeze: return "冰"
        case .bomb: return "炮"
        case .doubleScore: return "中"
        case .shuffle: return "轉"
        }
    }

    /// 返回麻将牌身颜色，普通牌使用象牙白，特殊牌使用轻微底色区分。
    private func tileFaceColor(for tile: TileModel) -> UIColor {
        switch tile.type {
        case .normal:
            return UIColor(red: 0.96, green: 0.91, blue: 0.78, alpha: 1)
        case .wild:
            return UIColor(red: 0.82, green: 0.96, blue: 0.88, alpha: 1)
        case .freeze:
            return UIColor(red: 0.80, green: 0.92, blue: 0.98, alpha: 1)
        case .bomb:
            return UIColor(red: 0.98, green: 0.86, blue: 0.78, alpha: 1)
        case .doubleScore:
            return UIColor(red: 0.98, green: 0.92, blue: 0.70, alpha: 1)
        case .shuffle:
            return UIColor(red: 0.90, green: 0.84, blue: 0.98, alpha: 1)
        }
    }

    /// 返回清晰的麻将牌边框颜色，不使用模糊发光边缘。
    private func tileBorderColor(for tile: TileModel) -> UIColor {
        tile.type == .normal
            ? UIColor(red: 0.42, green: 0.34, blue: 0.20, alpha: 1)
            : UIColor(tile.themeColor).withAlphaComponent(0.88)
    }

    /// 返回牌面文字颜色，按麻将常见红绿黑视觉做区分。
    private func tileInkColor(for tile: TileModel) -> UIColor {
        switch tile.type {
        case .normal:
            switch tile.value {
            case 1...3: return UIColor(red: 0.08, green: 0.46, blue: 0.24, alpha: 1)
            case 4...6: return UIColor(red: 0.06, green: 0.12, blue: 0.16, alpha: 1)
            default: return UIColor(red: 0.82, green: 0.08, blue: 0.08, alpha: 1)
            }
        case .wild, .shuffle:
            return UIColor(red: 0.06, green: 0.48, blue: 0.28, alpha: 1)
        case .freeze:
            return UIColor(red: 0.05, green: 0.30, blue: 0.78, alpha: 1)
        case .bomb, .doubleScore:
            return UIColor(red: 0.84, green: 0.08, blue: 0.08, alpha: 1)
        }
    }

    private var layoutScale: CGFloat {
        max(0.72, min(size.width / 430, size.height / 780))
    }
}
