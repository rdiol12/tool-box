import SwiftUI
import CoreNFC

struct NFCToolsView: View {
    var body: some View {
        List {
            Section("Read & Write") {
                FeatureRow(icon: "sensor.tag.radiowaves.forward", title: "Tag Reader",
                           subtitle: "Read any NFC tag (NDEF, MIFARE, ISO)",
                           destination: AnyView(NFCReaderView()))
                FeatureRow(icon: "pencil", title: "Tag Writer",
                           subtitle: "Write NDEF records to tags",
                           destination: AnyView(NFCWriterView()))
                FeatureRow(icon: "doc.on.doc", title: "Tag Cloner",
                           subtitle: "Full memory dump & restore",
                           destination: AnyView(NFCClonerView()))
            }

            Section("Automation") {
                FeatureRow(icon: "bolt.fill", title: "NFC Triggers",
                           subtitle: "Tap tag → run custom action",
                           destination: AnyView(NFCTriggersView()))
                FeatureRow(icon: "wifi", title: "Wi-Fi Provisioning",
                           subtitle: "Write Wi-Fi config to NFC tag",
                           destination: AnyView(NFCWifiProvisionView()))
            }

            Section("IT Admin") {
                FeatureRow(icon: "barcode.viewfinder", title: "Asset Tags",
                           subtitle: "Write inventory info to NFC stickers",
                           destination: AnyView(NFCAssetTagView()))
            }

            Section("Fun") {
                FeatureRow(icon: "gamecontroller", title: "Amiibo Manager",
                           subtitle: "Read & manage Amiibo data",
                           destination: AnyView(PlaceholderView(title: "Amiibo")))
            }
        }
        .navigationTitle("NFC Tools")
    }
}

// MARK: – NFC Reader

struct NFCReaderView: View {
    @StateObject private var nfc = NFCManager()

    var body: some View {
        VStack(spacing: 20) {
            if let tag = nfc.lastTag {
                List {
                    Section("Tag Info") {
                        InfoRow(label: "Type", value: tag.type)
                        InfoRow(label: "UID", value: tag.uid)
                        InfoRow(label: "Size", value: "\(tag.size) bytes")
                        InfoRow(label: "Technology", value: tag.technology)
                    }

                    if !tag.records.isEmpty {
                        Section("NDEF Records") {
                            ForEach(tag.records, id: \.id) { record in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.type)
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(.cyan)
                                    Text(record.payload)
                                        .font(.system(.caption, design: .monospaced))
                                }
                            }
                        }
                    }

                    if let hexDump = tag.hexDump {
                        Section("Raw Data") {
                            Text(hexDump)
                                .font(.system(size: 10, design: .monospaced))
                                .lineLimit(nil)
                        }
                    }
                }
            } else {
                Spacer()
                Image(systemName: "sensor.tag.radiowaves.forward")
                    .font(.system(size: 64))
                    .foregroundColor(.cyan.opacity(0.5))
                Text("Tap a tag to read it")
                    .foregroundColor(.secondary)
                Spacer()
            }

            Button(action: { nfc.startReading() }) {
                HStack {
                    Image(systemName: "sensor.tag.radiowaves.forward")
                    Text("Scan Tag")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(GlowButtonStyle(color: .cyan))
            .padding()
        }
        .navigationTitle("Tag Reader")
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(.body, design: .monospaced))
        }
    }
}

// MARK: – NFC Writer

struct NFCWriterView: View {
    @State private var recordType = "Text"
    @State private var payload = ""
    @State private var urlScheme = "https://"

    var body: some View {
        Form {
            Section("Record Type") {
                Picker("Type", selection: $recordType) {
                    Text("Text").tag("Text")
                    Text("URL").tag("URL")
                    Text("vCard").tag("vCard")
                    Text("Wi-Fi").tag("Wi-Fi")
                    Text("Custom").tag("Custom")
                }
                .pickerStyle(.segmented)
            }

            Section("Payload") {
                if recordType == "URL" {
                    HStack {
                        TextField("https://", text: $urlScheme)
                            .frame(width: 80)
                        TextField("example.com", text: $payload)
                    }
                } else {
                    TextEditor(text: $payload)
                        .frame(minHeight: 100)
                        .font(.system(.body, design: .monospaced))
                }
            }

            Section {
                Button(action: writeTag) {
                    HStack {
                        Spacer()
                        Label("Write to Tag", systemImage: "pencil")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.cyan)
            }
        }
        .navigationTitle("Tag Writer")
    }

    private func writeTag() {
        // Start NFC session in write mode
    }
}

// MARK: – NFC Cloner

struct NFCClonerView: View {
    @State private var sourceData: Data?
    @State private var status = "Ready to scan source tag"

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "doc.on.doc")
                .font(.system(size: 48))
                .foregroundColor(.cyan)

            Text(status)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: 12) {
                Button(action: readSource) {
                    HStack {
                        Image(systemName: "1.circle")
                        Text("Read Source Tag")
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(GlowButtonStyle(color: .cyan))

                Button(action: writeClone) {
                    HStack {
                        Image(systemName: "2.circle")
                        Text("Write to Blank Tag")
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(GlowButtonStyle(color: sourceData != nil ? .green : .gray))
                .disabled(sourceData == nil)
            }
            .padding()
        }
        .navigationTitle("Tag Cloner")
    }

    private func readSource() {
        status = "Hold tag to phone..."
    }

    private func writeClone() {
        guard sourceData != nil else { return }
        status = "Hold blank tag to phone..."
    }
}

// MARK: – NFC Triggers

struct NFCTriggersView: View {
    @State private var triggers: [NFCTrigger] = []
    @State private var showAdd = false

    var body: some View {
        List {
            ForEach(triggers) { trigger in
                VStack(alignment: .leading, spacing: 4) {
                    Text(trigger.name)
                        .font(.subheadline.weight(.medium))
                    Text("UID: \(trigger.tagUID)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Action: \(trigger.action)")
                        .font(.caption)
                        .foregroundColor(.cyan)
                }
            }
        }
        .navigationTitle("NFC Triggers")
        .toolbar {
            Button(action: { showAdd = true }) {
                Image(systemName: "plus")
            }
        }
        .overlay {
            if triggers.isEmpty {
                VStack {
                    Text("No triggers set up")
                        .foregroundColor(.secondary)
                    Text("Scan a tag, then assign an action")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct NFCWifiProvisionView: View {
    @State private var ssid = ""
    @State private var password = ""
    @State private var security = "WPA2"

    var body: some View {
        Form {
            Section("Wi-Fi Network") {
                TextField("SSID", text: $ssid)
                SecureField("Password", text: $password)
                Picker("Security", selection: $security) {
                    Text("WPA2").tag("WPA2")
                    Text("WPA3").tag("WPA3")
                    Text("Open").tag("Open")
                }
            }

            Section {
                Button(action: writeWifiTag) {
                    HStack {
                        Spacer()
                        Label("Write Wi-Fi Tag", systemImage: "wifi.circle")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.cyan)
            }
        }
        .navigationTitle("Wi-Fi Provisioning")
    }

    private func writeWifiTag() { }
}

struct NFCAssetTagView: View {
    @State private var assetID = ""
    @State private var location = ""
    @State private var notes = ""

    var body: some View {
        Form {
            Section("Asset Info") {
                TextField("Asset ID (e.g. PC-LAB3-07)", text: $assetID)
                TextField("Location", text: $location)
                TextField("Notes", text: $notes)
            }

            Section {
                Button("Write to NFC Sticker") { }
                    .frame(maxWidth: .infinity)
                    .tint(.cyan)
            }
        }
        .navigationTitle("Asset Tags")
    }
}

// MARK: – Models

struct NFCTagData {
    let type: String
    let uid: String
    let size: Int
    let technology: String
    var records: [NDEFRecord] = []
    var hexDump: String?
}

struct NDEFRecord: Identifiable {
    let id = UUID()
    let type: String
    let payload: String
}

struct NFCTrigger: Identifiable {
    let id = UUID()
    let name: String
    let tagUID: String
    let action: String
}

// MARK: – NFC Manager

class NFCManager: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {
    @Published var lastTag: NFCTagData?
    private var session: NFCNDEFReaderSession?

    func startReading() {
        guard NFCNDEFReaderSession.readingAvailable else { return }
        session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        session?.alertMessage = "Hold your iPhone near an NFC tag"
        session?.begin()
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        var records: [NDEFRecord] = []
        for msg in messages {
            for rec in msg.records {
                let typeStr = String(data: rec.type, encoding: .utf8) ?? "Unknown"
                let payloadStr = String(data: rec.payload, encoding: .utf8) ?? rec.payload.map { String(format: "%02X", $0) }.joined()
                records.append(NDEFRecord(type: typeStr, payload: payloadStr))
            }
        }
        DispatchQueue.main.async {
            self.lastTag = NFCTagData(type: "NDEF", uid: "—", size: 0, technology: "ISO 14443", records: records)
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) { }
}
