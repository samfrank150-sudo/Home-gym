import Foundation
import CoreBluetooth
import Combine

final class HeartRateMonitor: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    @Published var status = "Tap Scan to find your chest strap"
    @Published var devices: [CBPeripheral] = []
    @Published var bpm: Int?
    @Published var sampleAt: Date?
    @Published var connected = false
    private var central: CBCentralManager!
    private var selected: CBPeripheral?
    private var scanning = false
    private var deadline: DispatchWorkItem?
    var onChange: (() -> Void)?
    private let service = CBUUID(string: "180D")
    private let measurement = CBUUID(string: "2A37")

    override init() { super.init() }
    func scan() {
        if central == nil { central = CBCentralManager(delegate: self, queue: .main); return }
        guard central.state == .poweredOn else { centralManagerDidUpdateState(central); return }
        disconnect()
        devices = []; scanning = true
        status = "Scanning for Heart Rate Service…"
        central.scanForPeripherals(withServices: [service], options: nil)
        timeout(after: 15) { [weak self] in
            guard let self else { return }; self.central.stopScan(); self.scanning = false
            self.status = self.devices.isEmpty ? "No straps found. Wear/moisten strap, wake it, and close other fitness apps. Try Scan again." : "Select your strap below"
        }
    }
    func connect(_ peripheral: CBPeripheral) {
        deadline?.cancel(); central.stopScan(); scanning = false
        selected = peripheral; peripheral.delegate = self
        status = "Connecting to \(peripheral.name ?? "chest strap")…"
        central.connect(peripheral, options: nil)
        timeout(after: 15) { [weak self] in self?.fail("Connection timed out. Scan to retry.") }
    }
    func disconnect() {
        deadline?.cancel(); central?.stopScan(); scanning = false
        let old = selected; selected = nil
        if let old { central.cancelPeripheralConnection(old) }
        clear(); status = "Disconnected · Scan to reconnect"
    }
    private func clear() { onChange?(); bpm = nil; sampleAt = nil; connected = false }
    private func fail(_ message: String) { disconnect(); status = message }
    private func timeout(after seconds: Double, _ action: @escaping () -> Void) {
        deadline?.cancel(); let item = DispatchWorkItem(block: action); deadline = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn { scan(); return }
        deadline?.cancel(); clear(); devices = []
        switch central.state {
        case .unauthorized: status = "Bluetooth permission denied. Enable Home Gym in Settings → Privacy & Security → Bluetooth."
        case .poweredOff: status = "Bluetooth is off. Turn it on in Settings."
        case .unsupported: status = "Bluetooth LE unavailable on this device (simulator cannot test a strap)."
        default: status = "Bluetooth is starting…"
        }
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard scanning, !devices.contains(where: { $0.identifier == peripheral.identifier }) else { return }
        devices.append(peripheral)
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard selected === peripheral else { return }
        status = "Discovering Heart Rate Service…"; peripheral.discoverServices([service])
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard selected === peripheral else { return }; fail("Could not connect. Scan to retry.")
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard selected === peripheral else { return }
        selected = nil; deadline?.cancel(); clear(); status = "Strap disconnected · tracking continues without HR. Scan to reconnect."
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard selected === peripheral else { return }
        guard error == nil, let found = peripheral.services?.first(where: { $0.uuid == service }) else { fail("Heart Rate Service unavailable. Scan to retry."); return }
        peripheral.discoverCharacteristics([measurement], for: found)
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard selected === peripheral else { return }
        guard error == nil, let characteristic = service.characteristics?.first(where: { $0.uuid == measurement }), characteristic.properties.contains(.notify) else { fail("Strap does not offer heart rate notifications."); return }
        peripheral.setNotifyValue(true, for: characteristic)
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic.uuid == measurement else { return }
        guard error == nil, characteristic.isNotifying else { fail("Unable to subscribe to heart rate. Scan to retry."); return }
        deadline?.cancel(); connected = true; status = "Connected · waiting for heart rate"
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard selected === peripheral, characteristic.uuid == measurement else { return }
        onChange?() // Close the previous sample's accounting interval first.
        guard error == nil, let value = characteristic.value, let reading = HeartMeasurement.parse(value) else {
            bpm = nil; sampleAt = nil; status = "Invalid heart rate packet · waiting for next reading"; return
        }
        guard reading.contact != false else { bpm = nil; sampleAt = nil; status = "Check chest strap skin contact"; return }
        bpm = reading.bpm; sampleAt = Date(); status = "Live · \(peripheral.name ?? "chest strap")"
    }
}
