import RealityKit

extension SceneEntities {
    func marks() { ticks.show(count: Link.turnTicks * (model?.sceneS ?? 1), nodeRadius: r) }

    func added(_ id: String) {
        nodeAt[id] = freeSlots.popLast() ?? slots
        slots = max(slots, nodeAt[id]! + 1)
        labels.chip(id, lit: lit.nodes.contains(id))
        moved(id)
        if let n = model?.drawnNode(id) {
            guides.poles.add(PoleEntities.Node(id: id, center: n.center, radius: r, selected: false), flags)
            guides.place(viewpoint)
        }
    }

    func removed(_ id: String) {
        guard let i = nodeAt[id], let n = model?.drawnNode(id) else {
            return
        }
        nodes.set(i, n.center, radius: 0, kind: "PhiTheta")
        ticks.set(i, n.center, nodeRadius: r, on: false)
        litRings.put(i, litRing(n.center, false), pad: r * 2)
        for k in n.refs.indices {
            refArrows.set(n.refs.count * i + k, nil)
        }
        labels.remove(id)
        guides.poles.remove(id)
        nodeAt[id] = nil
        freeSlots.append(i)
        if selected == id {
            selected = ""
        }
    }
}

extension NodeShape.Instanced {
    func put(_ i: Int, _ m: simd_float4x4, pad: Double) {
        if i < shown.count {
            set(i, m, pad: pad)
            return
        }
        let was = shown.count
        shown += Array(repeating: simd_float4x4(.zero, .zero, .zero, m.columns.3), count: i - was) + [m]
        let grows = data == nil || data!.instanceCapacity < shown.count
        if grows {
            data = try? LowLevelInstanceData(instanceCount: shown.count, instanceCapacity: max(16, shown.count * 2))
        }
        guard let data else {
            return
        }
        data.instanceCount = shown.count
        data.withMutableTransforms { out in
            for k in (grows ? 0 : was)..<shown.count {
                out[k] = shown[k]
            }
        }
        let at = SIMD3(m.columns.3.x, m.columns.3.y, m.columns.3.z), p = SIMD3<Float>(repeating: Float(pad))
        let own = BoundingBox(min: at - p, max: at + p)
        fit(data, was == 0 ? own : (box ?? own).union(own))
    }
}
