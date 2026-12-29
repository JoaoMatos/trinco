import Darwin
import Foundation

/// One running process of the current user.
public struct ProcessEntry: Identifiable, Sendable, Equatable {
    /// macOS reuses process numbers, so a process is only the same one if it also started at the same time.
    public struct ID: Hashable, Sendable {
        public let pid: pid_t
        let started: UInt64
    }

    public let id: ID
    public let path: String
    /// Tells apart processes with the same name, such as several `node` servers.
    public let folder: String?
    /// TCP ports it is listening on.
    public let ports: [UInt16]
    public let memory: UInt64
    /// Share of one processor core, as in Activity Monitor. Nil until it has been measured twice.
    public let cpu: Double?

    public var pid: pid_t { id.pid }
    public var name: String { (path as NSString).lastPathComponent }

    public init(id: ID, path: String, folder: String?, ports: [UInt16], memory: UInt64, cpu: Double?) {
        self.id = id
        self.path = path
        self.folder = folder
        self.ports = ports
        self.memory = memory
        self.cpu = cpu
    }
}

/// Lists the current user's processes by asking the kernel directly. This needs no permission.
/// Processes of the system and of other users are left out, because they cannot be quit from here.
public struct ProcessSampler: Sendable {
    private var previous: [ProcessEntry.ID: UInt64] = [:]
    private var previousTime: UInt64 = 0

    public init() {}

    public mutating func sample() -> [ProcessEntry] {
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsed = Double(now - previousTime)
        var times: [ProcessEntry.ID: UInt64] = [:]
        var entries: [ProcessEntry] = []
        for pid in Self.allPIDs() where pid != getpid() {
            guard let id = Self.identify(pid), let path = Self.path(of: pid), let usage = Self.usage(of: pid) else { continue }
            // Quitting this one logs the user out.
            if path.hasSuffix("/loginwindow") { continue }
            times[id] = usage.time
            let cpu = previous[id].map { usage.time > $0 ? Double(usage.time - $0) / elapsed : 0 }
            entries.append(ProcessEntry(
                id: id, path: path, folder: Self.folder(of: pid), ports: Self.listeningPorts(of: pid),
                memory: usage.memory, cpu: cpu
            ))
        }
        previous = times
        previousTime = now
        return entries
    }

    public enum QuitResult: Sendable { case sent, gone, refused }

    /// Asks a process to quit, or ends it at once when `force` is true.
    public static func quit(_ id: ProcessEntry.ID, force: Bool) -> QuitResult {
        guard identify(id.pid) == id else { return .gone }
        if kill(id.pid, force ? SIGKILL : SIGTERM) == 0 { return .sent }
        return errno == ESRCH ? .gone : .refused
    }

    /// Nil when the process is gone, is only waiting to be cleaned up, or belongs to someone else.
    static func identify(_ pid: pid_t) -> ProcessEntry.ID? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size,
              info.pbi_uid == getuid(), info.pbi_status != UInt32(SZOMB) else { return nil }
        return .init(pid: pid, started: info.pbi_start_tvsec * 1_000_000 + info.pbi_start_tvusec)
    }

    private static func allPIDs() -> [pid_t] {
        // Leave room for processes that start in between the two calls.
        var pids = [pid_t](repeating: 0, count: Int(max(0, proc_listallpids(nil, 0))) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.stride))
        return pids.prefix(Int(max(0, count))).filter { $0 > 0 }
    }

    private static func path(of pid: pid_t) -> String? {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        return length > 0 ? String(decoding: buffer.prefix(Int(length)), as: UTF8.self) : nil
    }

    private static func usage(of pid: pid_t) -> (time: UInt64, memory: UInt64)? {
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        guard result == 0 else { return nil }
        let ticks = info.ri_user_time + info.ri_system_time
        return (ticks * UInt64(timebase.numer) / UInt64(timebase.denom), info.ri_phys_footprint)
    }

    private static let timebase: mach_timebase_info_data_t = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return info
    }()

    private static func folder(of pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return path.isEmpty || path == "/" ? nil : path
    }

    private static func listeningPorts(of pid: pid_t) -> [UInt16] {
        let stride = MemoryLayout<proc_fdinfo>.stride
        let needed = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0)
        guard needed > 0 else { return [] }
        var files = [proc_fdinfo](repeating: proc_fdinfo(), count: Int(needed) / stride + 16)
        let used = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, &files, Int32(files.count * stride))
        var ports: Set<UInt16> = []
        for file in files.prefix(Int(max(0, used)) / stride) where file.proc_fdtype == UInt32(PROX_FDTYPE_SOCKET) {
            var socket = socket_fdinfo()
            let size = Int32(MemoryLayout<socket_fdinfo>.size)
            guard proc_pidfdinfo(pid, file.proc_fd, PROC_PIDFDSOCKETINFO, &socket, size) == size,
                  socket.psi.soi_kind == Int32(SOCKINFO_TCP) else { continue }
            let tcp = socket.psi.soi_proto.pri_tcp
            guard tcp.tcpsi_state == Int32(TSI_S_LISTEN) else { continue }
            ports.insert(UInt16(truncatingIfNeeded: tcp.tcpsi_ini.insi_lport).byteSwapped)
        }
        return ports.sorted()
    }
}
