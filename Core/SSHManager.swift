import Foundation
import Darwin

/// Manages dropbear SSH server on the jailbroken device.
final class SSHManager: ObservableObject {
    static let shared = SSHManager()

    static let dropbearPath = "/var/jb/usr/bin/dropbear"
    static let dropbearKeyPath = "/var/jb/etc/dropbear"
    static let sshPort: UInt16 = 2222 // Non-standard port to avoid conflicts

    @Published var isRunning = false
    @Published var isAvailable = false
    @Published var ipAddress: String = ""
    @Published var log: [String] = []

    private var dropbearPID: pid_t = 0

    private init() {
        isAvailable = FileManager.default.isExecutableFile(atPath: Self.dropbearPath)
        refreshIP()
    }

    func refresh() {
        isAvailable = FileManager.default.isExecutableFile(atPath: Self.dropbearPath)
        refreshIP()
        checkRunning()
    }

    func start() -> Bool {
        guard isAvailable else {
            appendLog("dropbear not found — install openssh package first")
            return false
        }

        // Trust the binary
        trust_binary(Self.dropbearPath)

        // Generate host keys if needed
        generateHostKeys()

        // Start dropbear via posix_spawn
        appendLog("Starting SSH on port \(Self.sshPort)...")

        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)

        let cArgs: [UnsafeMutablePointer<CChar>?] = [
            strdup(Self.dropbearPath),
            strdup("-E"),
            strdup("-p"), strdup(String(Self.sshPort)),
            strdup("-R"),
            nil
        ]

        let envVars = [
            "PATH=/var/jb/usr/bin:/var/jb/bin:/usr/bin:/bin",
            "HOME=/var/root"
        ]
        var cEnv: [UnsafeMutablePointer<CChar>?] = envVars.map { strdup($0) }
        cEnv.append(nil)

        var pid: pid_t = 0
        let result = posix_spawn(&pid, Self.dropbearPath, &fileActions, nil,
                                 UnsafeMutablePointer(mutating: cArgs), &cEnv)
        posix_spawn_file_actions_destroy(&fileActions)
        cArgs.compactMap({ $0 }).forEach { free($0) }
        cEnv.compactMap({ $0 }).forEach { free($0) }

        if result == 0 {
            dropbearPID = pid
            DispatchQueue.main.async { self.isRunning = true }
            appendLog("SSH started (PID \(pid))")
            appendLog("Connect: ssh root@\(ipAddress) -p \(Self.sshPort)")
            appendLog("Default password: alpine")
            return true
        } else {
            appendLog("Failed to start dropbear: posix_spawn error \(result)")
            return false
        }
    }

    func stop() {
        if dropbearPID > 0 {
            kill(dropbearPID, SIGTERM)
            appendLog("SSH stopped")
        }
        dropbearPID = 0
        isRunning = false
    }

    // MARK: - Helpers

    private func generateHostKeys() {
        let keyDir = Self.dropbearKeyPath
        let fm = FileManager.default

        try? fm.createDirectory(atPath: keyDir, withIntermediateDirectories: true)

        let dbkeygenPath = "/var/jb/usr/bin/dropbearkey"
        guard fm.isExecutableFile(atPath: dbkeygenPath) else {
            appendLog("dropbearkey not found — keys will be generated on first connection")
            return
        }

        trust_binary(dbkeygenPath)

        let keyTypes = [("rsa", "dropbear_rsa_host_key"), ("ecdsa", "dropbear_ecdsa_host_key"), ("ed25519", "dropbear_ed25519_host_key")]
        for (type, keyFile) in keyTypes {
            let keyPath = keyDir + "/" + keyFile
            if !fm.fileExists(atPath: keyPath) {
                var pid: pid_t = 0
                let cArgs: [UnsafeMutablePointer<CChar>?] = [
                    strdup(dbkeygenPath), strdup("-t"), strdup(type), strdup("-f"), strdup(keyPath), nil
                ]
                let spawnResult = posix_spawn(&pid, dbkeygenPath, nil, nil,
                                              UnsafeMutablePointer(mutating: cArgs), nil)
                cArgs.compactMap({ $0 }).forEach { free($0) }
                if spawnResult == 0 {
                    var status: Int32 = 0
                    waitpid(pid, &status, 0)
                    if (status & 0x7f) == 0 && ((status >> 8) & 0xff) == 0 {
                        appendLog("Generated \(type) host key")
                    }
                }
            }
        }
    }

    private func checkRunning() {
        // Check if dropbear is in process list
        let result = kill(dropbearPID, 0)
        isRunning = (result == 0 && dropbearPID > 0)
    }

    private func refreshIP() {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return }
        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let iface = ptr.pointee
            guard iface.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: iface.ifa_name)
            guard name == "en0" else { continue }

            var addr = iface.ifa_addr.pointee
            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(&addr, socklen_t(addr.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST)
            ipAddress = String(cString: hostname)
            return
        }
    }

    private func appendLog(_ msg: String) {
        let entry = "[\(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium))] \(msg)"
        DispatchQueue.main.async { self.log.append(entry) }
        NSLog("[SSHManager] %@", msg)
    }
}
