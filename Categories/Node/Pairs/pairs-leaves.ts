import { makeLeafValues } from "./leaf-values";
import { PAIRS_VALUE_NAMES, type PairsValueName } from "./pairs-values-gen";

const values = makeLeafValues<PairsValueName>("Categories/Node/Pairs/paths", PAIRS_VALUE_NAMES, "frame");

export const pairsBytes = values.bytes;

const PER_NODE = new Set<string>(PAIRS_VALUE_NAMES.slice(PAIRS_VALUE_NAMES.indexOf("row") + 1)
  .filter((n) => !n.startsWith("tick")));

function pairsSlot(row: number): number {
  const rows = pairsBytes("row");
  if (!rows) return -1;
  for (let k = 0; k * 4 + 4 <= rows.byteLength; k++) {
    if (rows.getInt32(k * 4, true) === row) return k;
  }
  return -1;
}

export function pairsF32(row: number, name: string): number | undefined {
  if (!PER_NODE.has(name)) return undefined;
  const k = pairsSlot(row);
  if (k < 0) return undefined;
  const col = pairsBytes(name as PairsValueName);
  return col && col.byteLength >= k * 4 + 4 ? col.getFloat32(k * 4, true) : undefined;
}
