import React, { useRef } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import { ownerCounts } from "../../Scene/read/owner-counts";
import {
  tiltArrowBytes, pairsArrowBytes, TILT_SHAFT_NAMES, TILT_HEAD_NAMES,
} from "./tilt-leaves";
import type { TiltValueName } from "./tilt-values-gen";

const VECTOR_COLOR = "#FF2E88";

const RECEIVED_VECTOR_COLOR = "#00E5FF";

const START_VECTOR_COLOR = "#9C5CFF";

const REF_VECTOR_COLOR = "#FFD23F";

const ARROW_RECEIVED = 1;
const ARROW_START = 2;
const ARROW_REF = 4;

function copyMatrix(
  cols: Array<DataView | undefined>, arrow: number,
  mesh: THREE.InstancedMesh, slot: number,
): void {
  const out = mesh.instanceMatrix.array;
  const b = slot * 16;
  const o = arrow * 4;
  for (let m = 0; m < 16; m++) {
    const col = cols[m];
    out[b + m] = col && col.byteLength >= o + 4 ? col.getFloat32(o, true) : 0;
  }
}

export function TiltVectors({ capacity, receivedCapacity, startCapacity }: { capacity: number; receivedCapacity: number; startCapacity: number }) {
  const startShaftRef = useRef<THREE.InstancedMesh>(null);
  const startHeadRef = useRef<THREE.InstancedMesh>(null);
  const refShaftRef = useRef<THREE.InstancedMesh>(null);
  const refHeadRef = useRef<THREE.InstancedMesh>(null);
  const shaftRef = useRef<THREE.InstancedMesh>(null);
  const headRef = useRef<THREE.InstancedMesh>(null);
  const receivedShaftRef = useRef<THREE.InstancedMesh>(null);
  const receivedHeadRef = useRef<THREE.InstancedMesh>(null);

  useFrame(() => {
    const shaft = shaftRef.current;
    const head = headRef.current;
    const receivedShaft = receivedShaftRef.current;
    const receivedHead = receivedHeadRef.current;
    const startShaft = startShaftRef.current;
    const startHead = startHeadRef.current;
    const refShaft = refShaftRef.current;
    const refHead = refHeadRef.current;
    if (!shaft || !head || !receivedShaft || !receivedHead || !startShaft || !startHead || !refShaft || !refHead) return;
    let startDrawn = 0;
    let refDrawn = 0;

    let drawn = 0;
    let receivedDrawn = 0;

    const draw = (bytes: (name: TiltValueName) => DataView | undefined): void => {
      const received = bytes("received");
      if (!received || received.byteLength === 0) return;
      const shaftCols = TILT_SHAFT_NAMES.map(bytes);
      const headCols = TILT_HEAD_NAMES.map(bytes);

      for (let arrow = 0; arrow < received.byteLength; arrow++) {
        const kind = received.getUint8(arrow);
        if (kind === ARROW_START) {
          if (startDrawn >= startCapacity) continue;
          copyMatrix(shaftCols, arrow, startShaft, startDrawn);
          copyMatrix(headCols, arrow, startHead, startDrawn);
          startDrawn++;
          continue;
        }
        if (kind === ARROW_REF) {
          if (refDrawn >= startCapacity) continue;
          copyMatrix(shaftCols, arrow, refShaft, refDrawn);
          copyMatrix(headCols, arrow, refHead, refDrawn);
          refDrawn++;
          continue;
        }
        if (kind === ARROW_RECEIVED) {
          if (receivedDrawn >= receivedCapacity) continue;
          copyMatrix(shaftCols, arrow, receivedShaft, receivedDrawn);
          copyMatrix(headCols, arrow, receivedHead, receivedDrawn);
          receivedDrawn++;
          continue;
        }
        if (drawn >= capacity) continue;
        copyMatrix(shaftCols, arrow, shaft, drawn);
        copyMatrix(headCols, arrow, head, drawn);
        drawn++;
      }
    };

    const { nodes } = ownerCounts();
    for (let row = 0; row < nodes; row++) draw((name) => tiltArrowBytes(row, name));
    draw(pairsArrowBytes);

    shaft.count = drawn;
    head.count = drawn;
    shaft.instanceMatrix.needsUpdate = true;
    head.instanceMatrix.needsUpdate = true;
    receivedShaft.count = receivedDrawn;
    receivedHead.count = receivedDrawn;
    receivedShaft.instanceMatrix.needsUpdate = true;
    receivedHead.instanceMatrix.needsUpdate = true;
    startShaft.count = startDrawn;
    startHead.count = startDrawn;
    startShaft.instanceMatrix.needsUpdate = true;
    startHead.instanceMatrix.needsUpdate = true;
    refShaft.count = refDrawn;
    refHead.count = refDrawn;
    refShaft.instanceMatrix.needsUpdate = true;
    refHead.instanceMatrix.needsUpdate = true;
  });

  return (
    <>
      {}
      <instancedMesh ref={shaftRef} args={[undefined, undefined, capacity]} frustumCulled={false} raycast={() => null}>
        <cylinderGeometry args={[1, 1, 1, 12]} />
        <meshBasicMaterial color={VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={headRef} args={[undefined, undefined, capacity]} frustumCulled={false} raycast={() => null}>
        <coneGeometry args={[1, 1, 14]} />
        <meshBasicMaterial color={VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={receivedShaftRef} args={[undefined, undefined, receivedCapacity]} frustumCulled={false} raycast={() => null}>
        <cylinderGeometry args={[1, 1, 1, 12]} />
        <meshBasicMaterial color={RECEIVED_VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={receivedHeadRef} args={[undefined, undefined, receivedCapacity]} frustumCulled={false} raycast={() => null}>
        <coneGeometry args={[1, 1, 14]} />
        <meshBasicMaterial color={RECEIVED_VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={startShaftRef} args={[undefined, undefined, startCapacity]} frustumCulled={false} raycast={() => null}>
        <cylinderGeometry args={[1, 1, 1, 12]} />
        <meshBasicMaterial color={START_VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={startHeadRef} args={[undefined, undefined, startCapacity]} frustumCulled={false} raycast={() => null}>
        <coneGeometry args={[1, 1, 14]} />
        <meshBasicMaterial color={START_VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={refShaftRef} args={[undefined, undefined, startCapacity]} frustumCulled={false} raycast={() => null}>
        <cylinderGeometry args={[1, 1, 1, 12]} />
        <meshBasicMaterial color={REF_VECTOR_COLOR} />
      </instancedMesh>
      <instancedMesh ref={refHeadRef} args={[undefined, undefined, startCapacity]} frustumCulled={false} raycast={() => null}>
        <coneGeometry args={[1, 1, 14]} />
        <meshBasicMaterial color={REF_VECTOR_COLOR} />
      </instancedMesh>
    </>
  );
}
