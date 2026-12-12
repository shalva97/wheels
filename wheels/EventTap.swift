import CoreGraphics
import Foundation

/// Lines scrolled per wheel notch.
nonisolated let MULTIPLIER_Y: Int64 = 4
nonisolated let MULTIPLIER_X: Int64 = 4

// The tap callback is a C function pointer and runs on the main run loop,
// so these are only touched from the main thread.
nonisolated(unsafe) private var eventTap: CFMachPort?
nonisolated(unsafe) private var runLoopSource: CFRunLoopSource?

/// Installs the scroll-wheel event tap. Returns false when Accessibility
/// permission is missing (`CGEvent.tapCreate` returns nil).
/// Calling it again after a successful install is a no-op.
@discardableResult
func setupEventTap() -> Bool {
    if eventTap != nil { return true }

    let mask = CGEventMask(1) << CGEventType.scrollWheel.rawValue
    guard let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: mask,
        callback: scrollCallback,
        userInfo: nil
    ) else {
        return false
    }

    let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
    CGEvent.tapEnable(tap: tap, enable: true)

    eventTap = tap
    runLoopSource = source
    return true
}

/// C-compatible callback: no captured context.
nonisolated private func scrollCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    // macOS disables a tap that is too slow or when the user toggles secure input.
    // Turn it straight back on so scrolling doesn't silently revert.
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
        return Unmanaged.passUnretained(event)
    }

    guard type == .scrollWheel else {
        return Unmanaged.passUnretained(event)
    }

    // 0 = real mouse wheel, 1 = trackpad / Magic Mouse (left untouched).
    if event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 {
        let dy = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
        let dx = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)
        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -dy.signum() * MULTIPLIER_Y)
        event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: -dx.signum() * MULTIPLIER_X)
    }
    return Unmanaged.passUnretained(event)
}
