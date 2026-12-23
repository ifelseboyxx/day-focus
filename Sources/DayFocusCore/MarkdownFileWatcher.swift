import Dispatch
import Foundation

/// Which of the files DayFocus shows were touched.
public struct StorageChange: OptionSet, Equatable, Sendable {
    public let rawValue: Int

    public static let today = StorageChange(rawValue: 1 << 0)
    public static let pastDays = StorageChange(rawValue: 1 << 1)
    public static let routines = StorageChange(rawValue: 1 << 2)
    public static let everything: StorageChange = [.today, .pastDays, .routines]

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

/// Watches the notes folder for edits made by other apps.
///
/// FSEvents reports files saved in place, files swapped by an atomic save, and the folder itself moving away or
/// coming back, all from one stream. Watching descriptors would need one per file and miss some of these.
public final class DirectoryChangeWatcher: @unchecked Sendable {
    private static let latency: CFTimeInterval = 0.05

    private final class Listener {
        let todayFileName: String
        let onChange: @Sendable (StorageChange) -> Void

        init(todayFileName: String, onChange: @escaping @Sendable (StorageChange) -> Void) {
            self.todayFileName = todayFileName
            self.onChange = onChange
        }
    }

    private var stream: FSEventStreamRef?
    private let queue = DispatchQueue(label: AppMetadata.directoryWatcherQueueLabel, qos: .utility)

    public init() {}

    deinit {
        stopStream()
    }

    public func watch(directoryURL: URL, todayFileName: String, onChange: @escaping @Sendable (StorageChange) -> Void) {
        queue.sync {
            stopStream()
            stream = makeStream(directoryURL, listener: Listener(todayFileName: todayFileName, onChange: onChange))
        }
    }

    public func stop() {
        queue.sync { stopStream() }
    }

    private func makeStream(_ directoryURL: URL, listener: Listener) -> FSEventStreamRef? {
        // The stream owns the listener, so a callback in flight never outlives it.
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passRetained(listener).toOpaque(),
            retain: nil,
            release: { info in info.map { Unmanaged<Listener>.fromOpaque($0).release() } },
            copyDescription: nil
        )
        let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
            guard let info, let paths = unsafeBitCast(paths, to: NSArray.self) as? [String] else { return }
            let listener = Unmanaged<Listener>.fromOpaque(info).takeUnretainedValue()
            let change = (0..<count).reduce(into: StorageChange()) { change, index in
                change.formUnion(DirectoryChangeWatcher.change(at: paths[index], flags: flags[index], today: listener.todayFileName))
            }
            if !change.isEmpty { listener.onChange(change) }
        }
        let options = kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes
            | kFSEventStreamCreateFlagWatchRoot | kFSEventStreamCreateFlagNoDefer
        guard let stream = FSEventStreamCreate(
            nil, callback, &context, [directoryURL.path] as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow), Self.latency, FSEventStreamCreateFlags(options)
        ) else { return nil }
        FSEventStreamSetDispatchQueue(stream, queue)
        FSEventStreamStart(stream)
        return stream
    }

    /// A Vault can hold thousands of unrelated notes; anything that is not a DayFocus file is ignored here.
    private static func change(at path: String, flags: FSEventStreamEventFlags, today: String) -> StorageChange {
        let wholeFolder = kFSEventStreamEventFlagRootChanged | kFSEventStreamEventFlagMustScanSubDirs
        if flags & FSEventStreamEventFlags(wholeFolder) != 0 { return .everything }
        if path.hasSuffix("/" + DumpStore.routineFilePath) { return .routines }
        let name = URL(fileURLWithPath: path).lastPathComponent
        if name == today { return .today }
        return name.range(of: "^\\d{4}-\\d{2}-\\d{2}\\.md$", options: .regularExpression) == nil ? [] : .pastDays
    }

    private func stopStream() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }
}
