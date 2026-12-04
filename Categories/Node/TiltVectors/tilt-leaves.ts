import { nodeBytes } from "../Block/read/node-leaves";
import { makeLeafValues } from "./leaf-values";
import { TILT_VALUE_NAMES, type TiltValueName } from "./tilt-values-gen";

export const tiltArrowBytes = (row: number, name: TiltValueName) => nodeBytes(row, name);

const pairsArrows = makeLeafValues<TiltValueName>("Categories/Node/Pairs/paths", TILT_VALUE_NAMES, "frame");

export const pairsArrowBytes = pairsArrows.bytes;

export const TILT_SHAFT_NAMES = TILT_VALUE_NAMES.slice(1, 17) as readonly TiltValueName[];
export const TILT_HEAD_NAMES = TILT_VALUE_NAMES.slice(17) as readonly TiltValueName[];
