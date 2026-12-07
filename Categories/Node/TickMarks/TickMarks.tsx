import { useMemo } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import { pairsBytes } from "../Pairs/pairs-leaves";
import { overlayFlag } from "../../Scene/View/Flags/overlay-flags";

const TICK_COLOR = "#8a8a8a";

const COLUMNS = ["tickX0", "tickY0", "tickZ0", "tickX1", "tickY1", "tickZ1"] as const;

export function TickMarks() {
  const { geometry, holder } = useMemo(() => {
    const g = new THREE.BufferGeometry();
    return { geometry: g, holder: { positions: new Float32Array(0) } };
  }, []);

  useFrame(() => {
    const cols = COLUMNS.map((n) => pairsBytes(n));
    const theta = pairsBytes("tickTheta");
    const count = cols[0] ? cols[0].byteLength / 4 : 0;

    if (holder.positions.length < count * 6) {
      holder.positions = new Float32Array(Math.ceil(count * 1.5) * 6);
      geometry.setAttribute("position", new THREE.BufferAttribute(holder.positions, 3));
    }

    const showPhi = overlayFlag("phiTicks");
    const showTheta = overlayFlag("thetaTicks");
    let out = 0;
    for (let i = 0; i < count; i++) {
      const isTheta = theta && theta.byteLength > i ? theta.getUint8(i) === 1 : false;
      if (isTheta ? !showTheta : !showPhi) continue;
      for (let c = 0; c < 6; c++) {
        const col = cols[c];
        holder.positions[out++] = col && col.byteLength >= i * 4 + 4 ? col.getFloat32(i * 4, true) : 0;
      }
    }

    const attr = geometry.getAttribute("position");
    if (attr) attr.needsUpdate = true;
    geometry.setDrawRange(0, out / 3);
  });

  return (
    <lineSegments geometry={geometry} frustumCulled={false} raycast={() => null}>
      <lineBasicMaterial color={TICK_COLOR} />
    </lineSegments>
  );
}
