import Foundation

/// 面板打开时高频拉取用量明细第 1 页，尽量贴近官网实时性。
@MainActor
final class UsageLiveHeadSync {
    /// 面板可见时明细头刷新间隔
    static let headPollIntervalNanoseconds: UInt64 = 3_000_000_000
    /// 面板可见时轻量指标刷新间隔（summary / 第 1 页等）
    static let metricsPollIntervalNanoseconds: UInt64 = 8_000_000_000

    private var headTask: Task<Void, Never>?
    private var metricsTask: Task<Void, Never>?
    private var isPanelVisible = false

    var panelVisible: Bool { isPanelVisible }

    func setPanelVisible(
        _ visible: Bool,
        onHeadTick: @escaping @MainActor () async -> Void,
        onMetricsTick: @escaping @MainActor () async -> Void
    ) {
        isPanelVisible = visible
        headTask?.cancel()
        metricsTask?.cancel()
        headTask = nil
        metricsTask = nil

        guard visible else { return }

        headTask = Task { @MainActor in
            await onHeadTick()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: Self.headPollIntervalNanoseconds)
                guard !Task.isCancelled else { break }
                await onHeadTick()
            }
        }

        metricsTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: Self.metricsPollIntervalNanoseconds)
                guard !Task.isCancelled else { break }
                await onMetricsTick()
            }
        }
    }

    func cancel() {
        isPanelVisible = false
        headTask?.cancel()
        metricsTask?.cancel()
        headTask = nil
        metricsTask = nil
    }
}
