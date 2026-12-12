import AppKit

// Top-level code runs on the main thread; say so explicitly for the compiler.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)

    // NSApplication.delegate is weak; this local stays alive because run() never returns.
    let appDelegate = AppDelegate()
    app.delegate = appDelegate

    app.run()
    withExtendedLifetime(appDelegate) {}
}
