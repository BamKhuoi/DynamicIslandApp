import SwiftUI
import UIKit
import CoreBluetooth
import Darwin

// MARK: - Ảnh chụp thông tin hệ thống
//
// Những gì iOS cho app thường (không jailbreak) đọc được:
// - Pin: BatteryHelper (đã có sẵn)
// - Độ sáng: UIScreen.main.brightness
// - Dung lượng đĩa: FileManager attributesOfFileSystem
// - Model máy + chip: mã máy (vd iPhone18,3) tra bảng, không có API tên thương mại
// - Phiên bản iOS: UIDevice.systemVersion
// - Bluetooth bật/tắt: CBCentralManager.state (cần quyền Bluetooth, xem project.yml)
//
// Những gì iOS KHÔNG cho biết trực tiếp:
// - Wi-Fi / Dữ liệu di động đang BẬT hay TẮT trong Cài đặt.
//   Ở đây suy ra từ interface mạng đang hoạt động (en0 có IP = đang nối Wi-Fi,
//   pdp_ip* = đang dùng mạng di động), nên nhãn On/Off nghĩa là "đang kết nối"
//   chứ không phải trạng thái công tắc. Bật Wi-Fi nhưng chưa nối mạng nào
//   thì sẽ hiện Off.

struct SystemInfoSnapshot {
    var wifiConnected: Bool
    var bluetoothOn: Bool?          // nil = chưa cấp quyền / không đọc được
    var cellularConnected: Bool
    var brightnessPercent: Int
    var diskUsedGB: Double
    var diskTotalGB: Double
    var deviceName: String          // tên thương mại tra từ mã máy của chính máy này
    var chipName: String            // chip tra từ mã máy
    var osVersion: String           // UIDevice.systemVersion, không kèm chữ iOS
}

enum SystemInfoHelper {
    static func snapshot() async -> SystemInfoSnapshot {
        let bluetooth = await BluetoothStateReader.read()
        let brightness = await MainActor.run { UIScreen.main.brightness }
        let disk = diskUsage()
        let identity = deviceIdentity()
        let interfaces = activeInterfaces()

        return SystemInfoSnapshot(
            wifiConnected: interfaces.wifi,
            bluetoothOn: bluetooth,
            cellularConnected: interfaces.cellular,
            brightnessPercent: Int(round(max(0, min(1, brightness)) * 100)),
            diskUsedGB: disk.usedGB,
            diskTotalGB: disk.totalGB,
            deviceName: identity.name,
            chipName: identity.chip,
            osVersion: UIDevice.current.systemVersion
        )
    }

    // MARK: Mạng (en0 = Wi-Fi, pdp_ip* = di động)
    private static func activeInterfaces() -> (wifi: Bool, cellular: Bool) {
        var wifi = false
        var cellular = false
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else {
            return (false, false)
        }
        defer { freeifaddrs(ifaddr) }

        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let current = pointer {
            let interface = current.pointee
            if let address = interface.ifa_addr {
                let family = address.pointee.sa_family
                let name = String(cString: interface.ifa_name)
                let flags = Int32(interface.ifa_flags)
                let isUp = (flags & IFF_UP) != 0 && (flags & IFF_RUNNING) != 0
                if isUp {
                    // en0 chỉ tính IPv4: IPv6 link-local vẫn có kể cả khi chưa nối Wi-Fi.
                    if name == "en0" && family == UInt8(AF_INET) {
                        wifi = true
                    }
                    if name.hasPrefix("pdp_ip")
                        && (family == UInt8(AF_INET) || family == UInt8(AF_INET6)) {
                        cellular = true
                    }
                }
            }
            pointer = interface.ifa_next
        }
        return (wifi, cellular)
    }

    // MARK: Đĩa (GB thập phân, khớp cách Cài đặt hiển thị: 256GB -> ~253,5GB)
    private static func diskUsage() -> (usedGB: Double, totalGB: Double) {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = (attrs[.systemSize] as? NSNumber)?.doubleValue,
              let free = (attrs[.systemFreeSize] as? NSNumber)?.doubleValue,
              total > 0 else {
            return (0, 0)
        }
        let gb = 1_000_000_000.0
        func rounded(_ value: Double) -> Double { (value * 100).rounded() / 100 }
        return (rounded(max(0, total - free) / gb), rounded(total / gb))
    }

    // MARK: Model máy + chip theo mã máy
    private static func deviceIdentity() -> (name: String, chip: String) {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machine = Mirror(reflecting: systemInfo.machine).children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }

        let table: [String: (String, String)] = [
            "iPhone14,2": ("iPhone 13 Pro", "A15"),
            "iPhone14,3": ("iPhone 13 Pro Max", "A15"),
            "iPhone14,4": ("iPhone 13 mini", "A15"),
            "iPhone14,5": ("iPhone 13", "A15"),
            "iPhone14,6": ("iPhone SE 3", "A15"),
            "iPhone14,7": ("iPhone 14", "A15"),
            "iPhone14,8": ("iPhone 14 Plus", "A15"),
            "iPhone15,2": ("iPhone 14 Pro", "A16"),
            "iPhone15,3": ("iPhone 14 Pro Max", "A16"),
            "iPhone15,4": ("iPhone 15", "A16"),
            "iPhone15,5": ("iPhone 15 Plus", "A16"),
            "iPhone16,1": ("iPhone 15 Pro", "A17 Pro"),
            "iPhone16,2": ("iPhone 15 Pro Max", "A17 Pro"),
            "iPhone17,1": ("iPhone 16 Pro", "A18 Pro"),
            "iPhone17,2": ("iPhone 16 Pro Max", "A18 Pro"),
            "iPhone17,3": ("iPhone 16", "A18"),
            "iPhone17,4": ("iPhone 16 Plus", "A18"),
            "iPhone17,5": ("iPhone 16e", "A18"),
            "iPhone18,1": ("iPhone 17 Pro", "A19 Pro"),
            "iPhone18,2": ("iPhone 17 Pro Max", "A19 Pro"),
            "iPhone18,3": ("iPhone 17", "A19"),
            "iPhone18,4": ("iPhone Air", "A19 Pro"),
            "iPhone18,5": ("iPhone 17e", "A19"),
            "iPhone19,2": ("iPhone 18 Pro", "A20 Pro"),
            "iPhone19,3": ("iPhone 18 Pro Max", "A20 Pro"),
            "iPhone19,4": ("iPhone Duo", "A20 Pro")
        ]
        if let known = table[machine] {
            return (known.0, known.1)
        }
        // Máy mới chưa có trong bảng (hoặc Simulator): hiện mã máy,
        // người dùng sửa tay tên máy/chip ngay trong app được.
        let fallback = machine.isEmpty ? UIDevice.current.model : machine
        return (fallback, "")
    }
}

// MARK: - Đọc trạng thái Bluetooth (chờ delegate, tối đa 1,5 giây)

final class BluetoothStateReader: NSObject, CBCentralManagerDelegate, @unchecked Sendable {
    private var manager: CBCentralManager?
    private var continuation: CheckedContinuation<Bool?, Never>?
    private var finished = false
    private let lock = NSLock()

    static func read() async -> Bool? {
        let reader = BluetoothStateReader()
        return await reader.readState()
    }

    private func readState() async -> Bool? {
        await withCheckedContinuation { cont in
            lock.lock()
            continuation = cont
            lock.unlock()

            // Lần đầu tạo manager sẽ xin quyền Bluetooth (cần
            // NSBluetoothAlwaysUsageDescription trong Info.plist của app).
            // Chạy từ nút bấm trên đảo (app ở nền) thì hộp xin quyền không hiện
            // được, trạng thái trả về nil và ô BT hiện "—" cho tới khi mở app cấp quyền.
            manager = CBCentralManager(delegate: self, queue: nil)
            if let state = manager?.state {
                handle(state)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [self] in
                finish(nil)
            }
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        handle(central.state)
    }

    private func handle(_ state: CBManagerState) {
        switch state {
        case .poweredOn:
            finish(true)
        case .poweredOff:
            finish(false)
        case .unauthorized, .unsupported:
            finish(nil)
        case .unknown, .resetting:
            break // chờ delegate gọi lại, hoặc hết 1,5 giây thì trả nil
        @unknown default:
            finish(nil)
        }
    }

    private func finish(_ value: Bool?) {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        finished = true
        let cont = continuation
        continuation = nil
        lock.unlock()

        manager?.delegate = nil
        manager = nil
        cont?.resume(returning: value)
    }
}

// MARK: - Ghi snapshot vào ContentState

extension MyIslandAttributes.ContentState {
    mutating func applySystemInfo(_ snapshot: SystemInfoSnapshot, preserveDeviceIdentity: Bool = false) {
        sysWifiOn = snapshot.wifiConnected
        sysBluetoothOn = snapshot.bluetoothOn
        sysCellularOn = snapshot.cellularConnected
        sysBrightness = snapshot.brightnessPercent
        sysDiskUsedGB = snapshot.diskUsedGB
        sysDiskTotalGB = snapshot.diskTotalGB
        if !preserveDeviceIdentity || (sysDeviceName?.isEmpty ?? true) {
            sysDeviceName = snapshot.deviceName
        }
        if !preserveDeviceIdentity || (sysChipName?.isEmpty ?? true) {
            sysChipName = snapshot.chipName
        }
        sysOSVersion = snapshot.osVersion
        if expandedTitle.isEmpty || expandedTitle == "iPhone" {
            expandedTitle = sysDeviceName ?? expandedTitle
        }
    }
}

// MARK: - Ô ngày ở cụm trái đảo mở rộng (December / 28 / Mon như trong ảnh)

struct SystemDateTileView: View {
    let state: MyIslandAttributes.ContentState

    var body: some View {
        let now = Date()
        let calendar = Calendar.current
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let month = months[max(0, min(11, calendar.component(.month, from: now) - 1))]
        let weekday = weekdays[max(0, min(6, calendar.component(.weekday, from: now) - 1))]
        let day = calendar.component(.day, from: now)

        // Gọn chiều cao: ô ngày càng thấp thì mặt dưới đảo càng có chỗ,
        // tránh bị cắt hàng thứ hai của lưới như bản đầu.
        VStack(spacing: 0) {
            Text(month)
                .font(.system(size: 8, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.75))
            Text("\(day)")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
            Text(weekday)
                .font(.system(size: 8, weight: .semibold, design: .rounded))
                .foregroundColor(Color(hex: state.iconColorHex))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background {
            if state.activeSkin == .none {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.white.opacity(0.12))
            } else {
                IslandSkinBackground(skin: state.activeSkin, cornerRadius: 11)
            }
        }
    }
}

// MARK: - Lưới 4x2 ở mặt dưới đảo mở rộng / màn hình khóa
//
// Dynamic Island mở rộng thấp hơn widget trong ảnh rất nhiều nên không bê
// nguyên lưới widget lên được; đây là bản nén: mỗi ô chỉ còn icon + nhãn +
// giá trị, pin nằm ở cụm phải (viên xanh), ngày nằm ở cụm trái.

struct SystemInfoGridView: View {
    let state: MyIslandAttributes.ContentState
    /// true khi nằm ở mặt dưới Dynamic Island mở rộng: ô thấp hơn hẳn để
    /// cả hai hàng nằm trọn trong đảo. Màn hình khóa / xem trước trong app
    /// giữ kích thước thoáng hơn (dense = false).
    var dense: Bool = false

    var body: some View {
        VStack(spacing: dense ? 4 : 5) {
            HStack(spacing: dense ? 4 : 5) {
            // Giờ: đếm trực tiếp bằng timer từ đầu ngày (giống chế độ Đồng hồ sẵn có)
            tile(symbol: "clock.fill", symbolText: nil, title: "Time", color: .white) {
                Text(Calendar.current.startOfDay(for: Date()), style: .timer)
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            tile(symbol: "wifi", symbolText: nil, title: "Wi-Fi", color: .blue) {
                onOffText(state.sysWifiOn)
            }

            // SF Symbol không có biểu tượng Bluetooth, dùng chữ BT như trong ảnh.
            tile(symbol: nil, symbolText: "BT", title: "Bluetooth", color: .blue) {
                onOffText(state.sysBluetoothOn)
            }

            tile(symbol: "cellularbars", symbolText: nil, title: "Cell", color: .green) {
                onOffText(state.sysCellularOn)
            }

            }
            HStack(spacing: dense ? 4 : 5) {
            tile(symbol: "sun.max.fill", symbolText: nil, title: "Light", color: .yellow) {
                Text(state.sysBrightness.map { "\($0)%" } ?? "—")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }

            tile(symbol: "internaldrive.fill", symbolText: nil, title: "Disk", color: .green) {
                VStack(spacing: 2) {
                    Text(diskText)
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: 3)
                        .overlay(alignment: .leading) {
                            GeometryReader { geo in
                                Capsule()
                                    .fill(Color.green)
                                    .frame(width: geo.size.width * diskFraction, height: 3)
                            }
                        }
                }
            }

            tile(
                symbol: "iphone",
                symbolText: nil,
                title: (state.sysChipName?.isEmpty ?? true) ? "iPhone" : (state.sysChipName ?? "iPhone"),
                color: .white
            ) {
                Text((state.sysDeviceName?.isEmpty ?? true) ? "iPhone" : (state.sysDeviceName ?? "iPhone"))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }

            tile(symbol: "apple.logo", symbolText: nil, title: "iOS", color: .white) {
                Text(state.sysOSVersion ?? "—")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            }
        }
    }

    private var diskText: String {
        guard let used = state.sysDiskUsedGB, let total = state.sysDiskTotalGB, total > 0 else {
            return "—"
        }
        return String(format: "%.1f/%.0fGB", used, total)
    }

    private var diskFraction: CGFloat {
        guard let used = state.sysDiskUsedGB, let total = state.sysDiskTotalGB, total > 0 else {
            return 0
        }
        return CGFloat(max(0, min(1, used / total)))
    }

    @ViewBuilder
    private func onOffText(_ value: Bool?) -> some View {
        if let value {
            Text(value ? "On" : "Off")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(value ? .green : .white.opacity(0.55))
                .lineLimit(1)
        } else {
            Text("—")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.55))
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func tile<Content: View>(
        symbol: String?,
        symbolText: String?,
        title: String,
        color: Color,
        @ViewBuilder value: () -> Content
    ) -> some View {
        // Icon và nhãn nằm cùng một hàng, giá trị ở hàng dưới: ô chỉ còn
        // hai hàng chữ thay vì ba, đủ thấp để hai hàng lưới vừa trong đảo.
        VStack(spacing: dense ? 2 : 3) {
            HStack(spacing: 3) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: dense ? 10 : 12, weight: .semibold))
                        .foregroundColor(color)
                } else if let symbolText {
                    Text(symbolText)
                        .font(.system(size: dense ? 9 : 11, weight: .heavy, design: .rounded))
                        .foregroundColor(color)
                }
                Text(title)
                    .font(.system(size: dense ? 8 : 9, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.65))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(height: dense ? 12 : 15)
            value()
        }
        .frame(maxWidth: .infinity, minHeight: dense ? 34 : 48)
        .padding(.horizontal, 3)
        .padding(.vertical, dense ? 3 : 5)
        .background(Color.white.opacity(0.11))
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
        }
    }
}
