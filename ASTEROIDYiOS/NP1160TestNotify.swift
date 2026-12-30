#if targetEnvironment(simulator)
import Darwin

// Test-only adapter for the public Darwin notify C API. Swift's Darwin
// module in Xcode 16.4 does not expose these functions on iOS simulator.
// Resolve the exact C signatures from libSystem at runtime; missing
// symbols return a nonzero error rather than simulating readiness.
enum NP1160TestNotify {
    private static let handle = dlopen(nil, RTLD_LAZY)
    private static func resolve<T>(_ name: String, _ type: T.Type) -> T? {
        guard let h = handle, let p = dlsym(h, name) else { return nil }
        return unsafeBitCast(p, to: type)
    }
    private typealias Register = @convention(c) (UnsafePointer<CChar>, UnsafeMutablePointer<Int32>) -> UInt32
    private typealias Cancel = @convention(c) (Int32) -> UInt32
    private typealias SetState = @convention(c) (Int32, UInt64) -> UInt32
    private typealias GetState = @convention(c) (Int32, UnsafeMutablePointer<UInt64>) -> UInt32
    private typealias Post = @convention(c) (UnsafePointer<CChar>) -> UInt32
    private static let registerFn = resolve("notify_register_check", Register.self)
    private static let cancelFn = resolve("notify_cancel", Cancel.self)
    private static let setFn = resolve("notify_set_state", SetState.self)
    private static let getFn = resolve("notify_get_state", GetState.self)
    private static let postFn = resolve("notify_post", Post.self)
    static func register(_ name: String, _ token: UnsafeMutablePointer<Int32>) -> UInt32 {
        guard let f = registerFn else { return UInt32.max }
        return name.withCString { f($0, token) }
    }
    @discardableResult static func cancel(_ token: Int32) -> UInt32 {
        cancelFn?(token) ?? UInt32.max
    }
    static func set(_ token: Int32, _ value: UInt64) -> UInt32 {
        setFn?(token, value) ?? UInt32.max
    }
    static func get(_ token: Int32, _ value: UnsafeMutablePointer<UInt64>) -> UInt32 {
        getFn?(token, value) ?? UInt32.max
    }
    static func post(_ name: String) -> UInt32 {
        guard let f = postFn else { return UInt32.max }
        return name.withCString { f($0) }
    }
}
#endif
