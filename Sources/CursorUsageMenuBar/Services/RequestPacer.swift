import Foundation

/// API 节奏控制：轮次之间拉开间隔；**同一次同步波次内**不再逐请求等待。
///
/// 历史问题：并发 `async let` 会串行排队在 actor 上，每个请求各睡 10–20s，
/// 导致一轮同步拖到一分钟以上。现改为「波次前等一次，波次内 burst」。
actor RequestPacer {
    static let shared = RequestPacer()

    /// 后台整轮指标同步的间隔（秒）
    private let cycleMinSeconds = 5.0
    private let cycleMaxSeconds = 8.0

    private var skipNextWait = true
    private var burstCount = 0
    private var waveActive = false

    func beginBurst() {
        burstCount += 1
    }

    func endBurst() {
        burstCount = max(0, burstCount - 1)
    }

    func withBurst<T>(_ operation: () async throws -> T) async rethrows -> T {
        burstCount += 1
        defer { burstCount = max(0, burstCount - 1) }
        return try await operation()
    }

    /// 一整轮 dashboard 同步：先按轮次间隔等待（或跳过首次），波次内所有请求免等待。
    func withSyncWave<T>(_ operation: () async throws -> T) async rethrows -> T {
        await waitForNextWaveGate()
        waveActive = true
        defer { waveActive = false }
        return try await operation()
    }

    func waitBeforeRequest() async {
        if burstCount > 0 || waveActive { return }
        if skipNextWait {
            skipNextWait = false
            return
        }
        await sleep(seconds: nextCycleDelaySeconds())
    }

    func nextDelaySeconds() -> Double {
        nextCycleDelaySeconds()
    }

    func sleepUntilNextCycle() async {
        await sleep(seconds: nextCycleDelaySeconds())
    }

    private func waitForNextWaveGate() async {
        if skipNextWait {
            skipNextWait = false
            return
        }
        await sleep(seconds: nextCycleDelaySeconds())
    }

    private func nextCycleDelaySeconds() -> Double {
        Double.random(in: cycleMinSeconds...cycleMaxSeconds)
    }

    private func sleep(seconds: Double) async {
        let nanoseconds = UInt64(seconds * 1_000_000_000)
        try? await Task.sleep(nanoseconds: nanoseconds)
    }
}
