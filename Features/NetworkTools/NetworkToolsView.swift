import SwiftUI

struct NetworkToolsView: View {
    var body: some View {
        List {
            Section("Analysis") {
                FeatureRow(icon: "network", title: "Traffic Monitor",
                           subtitle: "Real-time per-app network stats",
                           destination: AnyView(TrafficMonitorView()))
                FeatureRow(icon: "magnifyingglass", title: "Port Scanner",
                           subtitle: "Scan hosts for open ports",
                           destination: AnyView(PortScannerView()))
                FeatureRow(icon: "bonjour", title: "mDNS Browser",
                           subtitle: "Discover local network services",
                           destination: AnyView(MDNSBrowserView()))
            }

            Section("Configuration") {
                FeatureRow(icon: "globe", title: "DNS Override",
                           subtitle: "Custom DNS servers",
                           destination: AnyView(DNSOverrideView()))
                FeatureRow(icon: "shield.checkered", title: "Hosts Editor",
                           subtitle: "System-wide ad blocking",
                           destination: AnyView(HostsEditorView()))
                FeatureRow(icon: "antenna.radiowaves.left.and.right", title: "APN Editor",
                           subtitle: "Hidden cellular APN settings",
                           destination: AnyView(PlaceholderView(title: "APN Editor")))
                FeatureRow(icon: "wifi", title: "Proxy Manager",
                           subtitle: "Quick-switch proxy configs",
                           destination: AnyView(PlaceholderView(title: "Proxy")))
            }

            Section("Wi-Fi") {
                FeatureRow(icon: "wifi.exclamationmark", title: "Wi-Fi Passwords",
                           subtitle: "View saved Wi-Fi passwords",
                           destination: AnyView(WifiPasswordsView()))
                FeatureRow(icon: "personalhotspot", title: "Hotspot Tweaks",
                           subtitle: "Max clients, throttle flags",
                           destination: AnyView(PlaceholderView(title: "Hotspot")))
            }

            Section("Server") {
                FeatureRow(icon: "server.rack", title: "Local Web Server",
                           subtitle: "Serve files on your LAN",
                           destination: AnyView(PlaceholderView(title: "Web Server")))
            }
        }
        .navigationTitle("Network")
    }
}

// MARK: – Port Scanner

struct PortScannerView: View {
    @State private var host = ""
    @State private var portRange = "1-1024"
    @State private var results: [(Int, Bool)] = []
    @State private var isScanning = false
    @State private var progress: Double = 0

    var body: some View {
        Form {
            Section("Target") {
                TextField("Host or IP", text: $host)
                    .autocapitalization(.none)
                    .keyboardType(.URL)
                TextField("Port range (e.g. 1-1024)", text: $portRange)
                    .keyboardType(.numbersAndPunctuation)
            }

            Section {
                Button(action: scan) {
                    HStack {
                        Spacer()
                        if isScanning {
                            ProgressView()
                            Text("Scanning... \(Int(progress * 100))%")
                        } else {
                            Label("Scan", systemImage: "magnifyingglass")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(host.isEmpty || isScanning)
            }

            if !results.isEmpty {
                Section("Open Ports") {
                    ForEach(results.filter(\.1), id: \.0) { port, _ in
                        HStack {
                            Text("Port \(port)")
                                .font(.system(.body, design: .monospaced))
                            Spacer()
                            Text(serviceName(port))
                                .foregroundColor(.secondary)
                            Circle()
                                .fill(.green)
                                .frame(width: 8, height: 8)
                        }
                    }
                }
            }
        }
        .navigationTitle("Port Scanner")
    }

    private func scan() {
        guard !host.isEmpty else { return }
        isScanning = true
        results = []
        let parts = portRange.split(separator: "-").compactMap { Int($0) }
        let start = parts.first ?? 1
        let end = parts.count > 1 ? parts[1] : start
        let total = Double(end - start + 1)

        DispatchQueue.global(qos: .utility).async {
            var found: [(Int, Bool)] = []
            for port in start...end {
                let open = checkPort(host: host, port: port, timeout: 0.5)
                if open { found.append((port, true)) }
                DispatchQueue.main.async {
                    progress = Double(port - start) / total
                    if open { results = found }
                }
            }
            DispatchQueue.main.async {
                isScanning = false
                results = found
            }
        }
    }

    private func checkPort(host: String, port: Int, timeout: TimeInterval) -> Bool {
        let sock = socket(AF_INET, SOCK_STREAM, 0)
        guard sock >= 0 else { return false }
        defer { close(sock) }

        var flags = fcntl(sock, F_GETFL, 0)
        fcntl(sock, F_SETFL, flags | O_NONBLOCK)

        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = in_port_t(port).bigEndian
        inet_pton(AF_INET, host, &addr.sin_addr)

        let result = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(sock, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }

        if result == 0 { return true }
        if errno != EINPROGRESS { return false }

        var fdset = fd_set()
        __darwin_fd_zero(&fdset)
        __darwin_fd_set(sock, &fdset)
        var tv = timeval(tv_sec: Int(timeout), tv_usec: Int((timeout.truncatingRemainder(dividingBy: 1)) * 1_000_000))
        return select(sock + 1, nil, &fdset, nil, &tv) > 0
    }

    private func serviceName(_ port: Int) -> String {
        switch port {
        case 22: return "SSH"
        case 53: return "DNS"
        case 80: return "HTTP"
        case 443: return "HTTPS"
        case 8080: return "HTTP-Alt"
        case 3389: return "RDP"
        case 5900: return "VNC"
        case 21: return "FTP"
        case 25: return "SMTP"
        case 445: return "SMB"
        default: return ""
        }
    }
}

// MARK: – Traffic Monitor

struct TrafficMonitorView: View {
    var body: some View {
        PlaceholderView(title: "Traffic Monitor")
    }
}

struct MDNSBrowserView: View {
    @StateObject private var browser = BonjourBrowser()

    var body: some View {
        List {
            ForEach(browser.services, id: \.name) { svc in
                VStack(alignment: .leading) {
                    Text(svc.name)
                        .font(.subheadline.weight(.medium))
                    Text(svc.type)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("mDNS Browser")
        .overlay {
            if browser.services.isEmpty {
                VStack {
                    ProgressView()
                    Text("Scanning network...")
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear { browser.start() }
        .onDisappear { browser.stop() }
    }
}

class BonjourBrowser: NSObject, ObservableObject, NetServiceBrowserDelegate, NetServiceDelegate {
    @Published var services: [NetService] = []
    private var browser = NetServiceBrowser()
    private let serviceTypes = ["_http._tcp.", "_ssh._tcp.", "_smb._tcp.", "_airplay._tcp."]

    func start() {
        browser.delegate = self
        for type in serviceTypes {
            browser.searchForServices(ofType: type, inDomain: "")
        }
    }

    func stop() { browser.stop() }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        DispatchQueue.main.async {
            if !self.services.contains(where: { $0.name == service.name }) {
                self.services.append(service)
            }
        }
    }
}

struct DNSOverrideView: View {
    @State private var primary = "1.1.1.1"
    @State private var secondary = "8.8.8.8"

    var body: some View {
        Form {
            Section("DNS Servers") {
                TextField("Primary", text: $primary)
                    .keyboardType(.decimalPad)
                TextField("Secondary", text: $secondary)
                    .keyboardType(.decimalPad)
            }

            Section("Presets") {
                Button("Cloudflare (1.1.1.1)") { primary = "1.1.1.1"; secondary = "1.0.0.1" }
                Button("Google (8.8.8.8)") { primary = "8.8.8.8"; secondary = "8.8.4.4" }
                Button("Quad9 (9.9.9.9)") { primary = "9.9.9.9"; secondary = "149.112.112.112" }
                Button("AdGuard (94.140.14.14)") { primary = "94.140.14.14"; secondary = "94.140.15.15" }
            }

            Section {
                Button("Apply") { }
                    .frame(maxWidth: .infinity)
                    .tint(.cyan)
            }
        }
        .navigationTitle("DNS Override")
    }
}

struct WifiPasswordsView: View {
    @State private var networks: [(String, String)] = []

    var body: some View {
        List {
            ForEach(networks, id: \.0) { name, password in
                VStack(alignment: .leading) {
                    Text(name).font(.subheadline.weight(.medium))
                    Text(password)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.cyan)
                }
            }
        }
        .navigationTitle("Wi-Fi Passwords")
        .onAppear { loadPasswords() }
        .overlay {
            if networks.isEmpty {
                Text("Reading keychain...")
                    .foregroundColor(.secondary)
            }
        }
    }

    private func loadPasswords() {
        // Read from /var/Keychains/keychain-2.db or WiFiKnownNetworks via VFS
        // Parse out SSID + password pairs
    }
}
