import Foundation
import Darwin

/// Wraps dpkg and apt-get at /var/jb/usr/bin/ for real package management.
/// Used by PackageManagerVM after bootstrap is installed.
final class DpkgManager: ObservableObject {
    static let shared = DpkgManager()

    static let dpkgPath = "/var/jb/usr/bin/dpkg"
    static let aptPath = "/var/jb/usr/bin/apt-get"
    static let aptCachePath = "/var/jb/usr/bin/apt-cache"
    static let statusFile = "/var/jb/var/lib/dpkg/status"

    @Published var isAvailable = false
    @Published var output: [String] = []

    struct InstalledPackage: Identifiable {
        let id: String
        let name: String
        let version: String
        let description: String
        let section: String
        let author: String
        let size: Int64
        let depends: String
    }

    private init() {
        isAvailable = FileManager.default.isExecutableFile(atPath: Self.dpkgPath)
    }

    func refresh() {
        isAvailable = FileManager.default.isExecutableFile(atPath: Self.dpkgPath)
    }

    // MARK: - dpkg status parsing

    func listInstalled() -> [InstalledPackage] {
        // Parse /var/jb/var/lib/dpkg/status
        guard let content = try? String(contentsOfFile: Self.statusFile, encoding: .utf8) else {
            return []
        }

        var packages: [InstalledPackage] = []
        let blocks = content.components(separatedBy: "\n\n")

        for block in blocks {
            guard !block.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }

            var fields: [String: String] = [:]
            var currentKey = ""
            for line in block.components(separatedBy: "\n") {
                if line.hasPrefix(" ") || line.hasPrefix("\t") {
                    fields[currentKey, default: ""] += "\n" + line.trimmingCharacters(in: .whitespaces)
                } else if let colon = line.firstIndex(of: ":") {
                    currentKey = String(line[line.startIndex..<colon]).trimmingCharacters(in: .whitespaces)
                    let val = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                    fields[currentKey] = val
                }
            }

            let status = fields["Status"] ?? ""
            guard status.contains("installed") && !status.contains("deinstall") else { continue }

            let pkg = InstalledPackage(
                id: fields["Package"] ?? "",
                name: fields["Name"] ?? fields["Package"] ?? "",
                version: fields["Version"] ?? "",
                description: fields["Description"] ?? "",
                section: fields["Section"] ?? "Other",
                author: fields["Author"] ?? fields["Maintainer"] ?? "",
                size: Int64(fields["Installed-Size"] ?? "0") ?? 0,
                depends: fields["Depends"] ?? ""
            )
            if !pkg.id.isEmpty {
                packages.append(pkg)
            }
        }

        return packages.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - Install .deb

    func installDeb(at path: String) -> (success: Bool, output: String) {
        return runDpkg(["--install", "--force-depends", path])
    }

    func removePkg(_ identifier: String) -> (success: Bool, output: String) {
        return runDpkg(["--remove", "--force-depends", identifier])
    }

    func purge(_ identifier: String) -> (success: Bool, output: String) {
        return runDpkg(["--purge", identifier])
    }

    // MARK: - apt operations

    func aptUpdate() -> (success: Bool, output: String) {
        return runApt(["update"])
    }

    func aptInstall(_ package: String) -> (success: Bool, output: String) {
        return runApt(["install", "-y", "--allow-unauthenticated", package])
    }

    func aptRemove(_ package: String) -> (success: Bool, output: String) {
        return runApt(["remove", "-y", package])
    }

    func aptUpgrade() -> (success: Bool, output: String) {
        return runApt(["upgrade", "-y", "--allow-unauthenticated"])
    }

    func aptSearch(_ query: String) -> [String] {
        let result = runCommand(Self.aptCachePath, ["search", query])
        return result.output.components(separatedBy: "\n").filter { !$0.isEmpty }
    }

    // MARK: - Exec helpers

    private func runDpkg(_ args: [String]) -> (success: Bool, output: String) {
        return runCommand(Self.dpkgPath, args)
    }

    private func runApt(_ args: [String]) -> (success: Bool, output: String) {
        return runCommand(Self.aptPath, args)
    }

    private func runCommand(_ path: String, _ args: [String]) -> (success: Bool, output: String) {
        guard FileManager.default.isExecutableFile(atPath: path) else {
            return (false, "\(path) not found — install bootstrap first")
        }

        // Trust the binary before executing
        trust_binary(path)

        // Use posix_spawn since Process/NSTask is not available on iOS
        var outPipe: [Int32] = [0, 0]
        pipe(&outPipe)

        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)
        posix_spawn_file_actions_adddup2(&fileActions, outPipe[1], STDOUT_FILENO)
        posix_spawn_file_actions_adddup2(&fileActions, outPipe[1], STDERR_FILENO)
        posix_spawn_file_actions_addclose(&fileActions, outPipe[0])

        let cPath = strdup(path)
        var cArgs: [UnsafeMutablePointer<CChar>?] = [cPath]
        let argDups = args.map { strdup($0) }
        cArgs.append(contentsOf: argDups.map { $0 as UnsafeMutablePointer<CChar>? })
        cArgs.append(nil)

        let envVars = [
            "PATH=/var/jb/usr/bin:/var/jb/usr/sbin:/var/jb/bin:/var/jb/sbin:/usr/bin:/usr/sbin:/bin:/sbin",
            "DPKG_ADMINDIR=/var/jb/var/lib/dpkg",
            "HOME=/var/mobile",
            "TERM=xterm-256color"
        ]
        var cEnv: [UnsafeMutablePointer<CChar>?] = envVars.map { strdup($0) }
        cEnv.append(nil)

        var pid: pid_t = 0
        let spawnResult = posix_spawn(&pid, path, &fileActions, nil, &cArgs, &cEnv)
        posix_spawn_file_actions_destroy(&fileActions)
        close(outPipe[1])

        // Free C strings
        free(cPath)
        argDups.forEach { free($0) }
        cEnv.compactMap({ $0 }).forEach { free($0) }

        guard spawnResult == 0 else {
            close(outPipe[0])
            return (false, "posix_spawn failed: \(spawnResult)")
        }

        // Read output
        var outputData = Data()
        let bufSize = 4096
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: bufSize)
        defer { buf.deallocate() }
        while true {
            let n = read(outPipe[0], buf, bufSize)
            if n <= 0 { break }
            outputData.append(buf, count: n)
        }
        close(outPipe[0])

        var status: Int32 = 0
        waitpid(pid, &status, 0)

        let combined = String(data: outputData, encoding: .utf8) ?? ""
        DispatchQueue.main.async {
            self.output.append(contentsOf: combined.components(separatedBy: "\n").filter { !$0.isEmpty })
        }

        let exitCode = (status & 0x7f) == 0 ? Int32((status >> 8) & 0xff) : -1
        return (exitCode == 0, combined)
    }
}
