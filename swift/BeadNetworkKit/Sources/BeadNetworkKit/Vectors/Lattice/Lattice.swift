public enum lattice {
    public static let pulseSpeedWuPerMs = 0.04

    public static let pulseSpeedWuPerTick = pulseSpeedWuPerMs * Double(clock.msPerTick)

    public static let beadRadius = 4.0

    public static let beadRingTubeRatio = 0.12

    public static let beadTorusOuterR = beadRadius * (1 + beadRingTubeRatio)

    public static let beadStepR = 2 * beadTorusOuterR

    public static let slotsPerBead = 14

    public static let slotR = beadStepR / Double(slotsPerBead)

    public static let pulsesPerSlot = 1
}
