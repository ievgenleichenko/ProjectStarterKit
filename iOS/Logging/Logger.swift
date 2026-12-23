import Foundation
import os.log

final class Logger: NSObject {

    @MainActor private static var isLoggingEnabled = false

    @objc static func enableLogging(_ enable: Bool) {
        DispatchQueue.main.async { isLoggingEnabled = enable }
    }

    /// Messages are public in the system log. Never pass sensitive data.
    @objc static func log(_ message: String, toCategory category: String, as type: LogType) {
        DispatchQueue.main.async {
            guard Logger.isLoggingEnabled else { return }

            let logger = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName, category: category)
            logger.log(level: type.osLogType, "\(message, privacy: .public)")
        }
    }
}

// MARK: - LogType

extension Logger {

    @objc enum LogType: Int {
        case info
        case debug
        case error
        case critical

        var osLogType: OSLogType {
            switch self {
            case .info:
                return .info
            case .debug:
                return .debug
            case .error:
                return .error
            case .critical:
                return .fault
            }
        }
    }
}
