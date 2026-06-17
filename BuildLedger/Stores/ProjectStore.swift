//
//  ProjectStore.swift
//  BuildLedger
//
//  Single source of truth for the whole project. Holds every record collection,
//  persists the entire ledger to a JSON file in Documents, exposes analytics and
//  CRUD intents. Injected app-wide as an EnvironmentObject.
//

import SwiftUI
import Combine

// MARK: - Codable snapshot persisted to disk

struct ProjectData: Codable {
    var createdAt = Date()
    var targetEndDate = Date().addingTimeInterval(60 * 60 * 24 * 60)
    var budgetTotal: Double = 15000
    var estimateSurplus: Double = 10      // % waste allowance on the estimate
    var estimateDelivery: Double = 0      // flat delivery / logistics fee

    var rooms: [Room] = []
    var measurements: [Measurement] = []
    var materials: [Material] = []
    var stages: [Stage] = []
    var tasks: [WorkTask] = []
    var issues: [Issue] = []
    var permits: [PermitDoc] = []
    var milestones: [Milestone] = []
    var quality: [QualityCriterion] = []
    var punch: [PunchItem] = []
    var estimate: [EstimateLine] = []
    var limits: [BudgetLimit] = []
    var tools: [Tool] = []
    var quotes: [Quote] = []
    var safety: [SafetyItem] = []
    var photos: [PhotoNote] = []
}

final class ProjectStore: ObservableObject {

    @Published var data: ProjectData {
        didSet { saveSubject.send() }
    }

    private static let fileName = "buildledger-project.json"
    private let saveSubject = PassthroughSubject<Void, Never>()
    private var cancellable: AnyCancellable?

    // MARK: Init / persistence

    init() {
        if let loaded = ProjectStore.load() {
            data = loaded
        } else {
            data = ProjectStore.makeSample()
        }
        cancellable = saveSubject
            .debounce(for: .milliseconds(350), scheduler: RunLoop.main)
            .sink { [weak self] in self?.persist() }
    }

    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }

    private static func load() -> ProjectData? {
        guard let raw = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(ProjectData.self, from: raw)
    }

    func persist() {
        if let raw = try? JSONEncoder().encode(data) {
            try? raw.write(to: ProjectStore.fileURL)
        }
    }

    /// Replaces all data with a fresh sample set (Settings → Reset Sample Data).
    func resetToSample() {
        data = ProjectStore.makeSample()
        persist()
    }

    /// Wipes everything to an empty project.
    func wipeAll() {
        data = ProjectData(rooms: [])
        persist()
    }

    // MARK: Onboarding seed

    /// Builds the starting project from onboarding choices.
    func seedFromOnboarding(type: ProjectType, roomNames: [String], budget: Double, mode: BudgetMode) {
        var d = ProjectData()
        d.budgetTotal = budget

        let palette = Room.palette
        d.rooms = roomNames.enumerated().map { idx, name in
            Room(name: name, kind: .room, area: 0, status: .planned,
                 priority: .medium, colorHex: palette[idx % palette.count])
        }
        // Default stages for every project.
        d.stages = StageKind.allCases.enumerated().map { idx, kind in
            Stage(name: kind.label, kind: kind, status: idx == 0 ? .active : .planned, order: idx)
        }
        // Budget limits split evenly across rooms when tracking by room.
        if mode == .byRoom, !d.rooms.isEmpty {
            let share = budget / Double(d.rooms.count)
            d.limits = d.rooms.map { BudgetLimit(name: $0.name, roomId: $0.id, limit: share) }
        } else if mode == .byStage {
            let share = budget / Double(max(1, d.stages.count))
            d.limits = d.stages.map { BudgetLimit(name: $0.name, roomId: nil, limit: share) }
        }
        d.safety = ProjectStore.defaultSafety()
        d.quality = ProjectStore.defaultQuality()
        data = d
        persist()
    }

    // MARK: Lookups

    func room(_ id: UUID?) -> Room? { data.rooms.first { $0.id == id } }
    func roomName(_ id: UUID?) -> String { room(id)?.name ?? "Unassigned" }
    func stage(_ id: UUID?) -> Stage? { data.stages.first { $0.id == id } }
    func stageName(_ id: UUID?) -> String { stage(id)?.name ?? "No stage" }

    // MARK: Analytics

    var totalBudget: Double { data.budgetTotal }

    /// Money committed (materials ordered/received) + chosen quotes.
    var committedSpend: Double {
        let mat = data.materials.filter { $0.status != .toBuy }.reduce(0) { $0 + $1.lineTotal }
        let quotes = data.quotes.filter { $0.chosen }.reduce(0) { $0 + $1.price }
        return mat + quotes
    }

    /// Forecast = all materials + all estimate lines.
    var forecastSpend: Double {
        let mat = data.materials.reduce(0) { $0 + $1.lineTotal }
        let est = data.estimate.reduce(0) { $0 + $1.lineTotal }
        return mat + est
    }

    var budgetRemaining: Double { totalBudget - committedSpend }
    var budgetUsedFraction: Double { totalBudget <= 0 ? 0 : min(1, committedSpend / totalBudget) }
    var isOverBudget: Bool { forecastSpend > totalBudget }

    var taskProgress: Double {
        guard !data.tasks.isEmpty else { return 0 }
        return Double(data.tasks.filter { $0.status == .done }.count) / Double(data.tasks.count)
    }

    var openIssues: Int { data.issues.filter { !$0.resolved }.count }
    var blockedTasks: Int { data.tasks.filter { $0.status == .blocked }.count }
    var hazards: Int { data.safety.filter { $0.hazardFlagged }.count }
    var openPunch: Int { data.punch.filter { !$0.closed }.count }

    /// Spend committed within a specific room (materials ordered/received).
    func roomSpend(_ roomId: UUID) -> Double {
        data.materials.filter { $0.roomId == roomId && $0.status != .toBuy }
            .reduce(0) { $0 + $1.lineTotal }
    }

    func roomProgress(_ roomId: UUID) -> Double {
        let roomTasks = data.tasks.filter { $0.roomId == roomId }
        guard !roomTasks.isEmpty else { return 0 }
        return Double(roomTasks.filter { $0.status == .done }.count) / Double(roomTasks.count)
    }

    func stageProgress(_ stageId: UUID) -> Double {
        let stageTasks = data.tasks.filter { $0.stageId == stageId }
        guard !stageTasks.isEmpty else { return stage(stageId)?.status == .done ? 1 : 0 }
        return Double(stageTasks.filter { $0.status == .done }.count) / Double(stageTasks.count)
    }

    var upcomingTasks: [WorkTask] {
        data.tasks
            .filter { $0.status != .done && $0.dueDate != nil }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
    }

    // MARK: - CRUD: Rooms
    func addRoom(_ r: Room) { data.rooms.append(r) }
    func updateRoom(_ r: Room) { if let i = data.rooms.firstIndex(where: { $0.id == r.id }) { data.rooms[i] = r } }
    func deleteRoom(_ r: Room) {
        data.rooms.removeAll { $0.id == r.id }
        // detach dependents
        for i in data.tasks.indices where data.tasks[i].roomId == r.id { data.tasks[i].roomId = nil }
        for i in data.materials.indices where data.materials[i].roomId == r.id { data.materials[i].roomId = nil }
    }

    // MARK: - CRUD: Measurements
    func addMeasurement(_ m: Measurement) { data.measurements.append(m) }
    func updateMeasurement(_ m: Measurement) { if let i = data.measurements.firstIndex(where: { $0.id == m.id }) { data.measurements[i] = m } }
    func deleteMeasurement(_ m: Measurement) { data.measurements.removeAll { $0.id == m.id } }

    // MARK: - CRUD: Materials
    func addMaterial(_ m: Material) { data.materials.append(m) }
    func updateMaterial(_ m: Material) { if let i = data.materials.firstIndex(where: { $0.id == m.id }) { data.materials[i] = m } }
    func deleteMaterial(_ m: Material) { data.materials.removeAll { $0.id == m.id } }
    func cycleMaterialStatus(_ m: Material) {
        guard let i = data.materials.firstIndex(where: { $0.id == m.id }) else { return }
        switch data.materials[i].status {
        case .toBuy:    data.materials[i].status = .ordered
        case .ordered:  data.materials[i].status = .received
        case .received: data.materials[i].status = .toBuy
        }
    }

    // MARK: - CRUD: Stages
    func addStage(_ s: Stage) { data.stages.append(s) }
    func updateStage(_ s: Stage) { if let i = data.stages.firstIndex(where: { $0.id == s.id }) { data.stages[i] = s } }
    func deleteStage(_ s: Stage) { data.stages.removeAll { $0.id == s.id } }
    func advanceStage(_ s: Stage) {
        guard let i = data.stages.firstIndex(where: { $0.id == s.id }) else { return }
        let order: [WorkStatus] = [.planned, .active, .done]
        if let idx = order.firstIndex(of: data.stages[i].status), idx < order.count - 1 {
            data.stages[i].status = order[idx + 1]
        }
    }

    // MARK: - CRUD: Tasks
    func addTask(_ t: WorkTask) { data.tasks.append(t); scheduleTaskNotification(t) }
    func updateTask(_ t: WorkTask) {
        if let i = data.tasks.firstIndex(where: { $0.id == t.id }) { data.tasks[i] = t }
        scheduleTaskNotification(t)
    }
    func deleteTask(_ t: WorkTask) {
        data.tasks.removeAll { $0.id == t.id }
        NotificationManager.shared.cancel(id: "task-\(t.id.uuidString)")
    }
    func setTaskStatus(_ t: WorkTask, _ status: WorkStatus) {
        if let i = data.tasks.firstIndex(where: { $0.id == t.id }) { data.tasks[i].status = status }
    }
    private func scheduleTaskNotification(_ t: WorkTask) {
        let id = "task-\(t.id.uuidString)"
        NotificationManager.shared.cancel(id: id)
        if t.notify, let due = t.dueDate, due.timeIntervalSinceNow > 0 {
            NotificationManager.shared.schedule(
                id: id, title: "Task due: \(t.title)",
                body: roomName(t.roomId), date: due)
        }
    }

    // MARK: - CRUD: Issues
    func addIssue(_ i: Issue) { data.issues.append(i) }
    func updateIssue(_ i: Issue) { if let idx = data.issues.firstIndex(where: { $0.id == i.id }) { data.issues[idx] = i } }
    func deleteIssue(_ i: Issue) { data.issues.removeAll { $0.id == i.id } }
    func toggleIssueResolved(_ i: Issue) { if let idx = data.issues.firstIndex(where: { $0.id == i.id }) { data.issues[idx].resolved.toggle() } }

    // MARK: - CRUD: Permits
    func addPermit(_ p: PermitDoc) { data.permits.append(p) }
    func updatePermit(_ p: PermitDoc) { if let i = data.permits.firstIndex(where: { $0.id == p.id }) { data.permits[i] = p } }
    func deletePermit(_ p: PermitDoc) { data.permits.removeAll { $0.id == p.id } }

    // MARK: - CRUD: Milestones
    func addMilestone(_ m: Milestone) { data.milestones.append(m) }
    func updateMilestone(_ m: Milestone) { if let i = data.milestones.firstIndex(where: { $0.id == m.id }) { data.milestones[i] = m } }
    func deleteMilestone(_ m: Milestone) { data.milestones.removeAll { $0.id == m.id } }
    func shiftMilestones(by days: Int) {
        let delta = TimeInterval(days * 86400)
        for i in data.milestones.indices { data.milestones[i].date.addTimeInterval(delta) }
        data.targetEndDate.addTimeInterval(delta)
    }

    // MARK: - CRUD: Quality
    func addQuality(_ q: QualityCriterion) { data.quality.append(q) }
    func updateQuality(_ q: QualityCriterion) { if let i = data.quality.firstIndex(where: { $0.id == q.id }) { data.quality[i] = q } }
    func deleteQuality(_ q: QualityCriterion) { data.quality.removeAll { $0.id == q.id } }

    // MARK: - CRUD: Punch
    func addPunch(_ p: PunchItem) { data.punch.append(p) }
    func updatePunch(_ p: PunchItem) { if let i = data.punch.firstIndex(where: { $0.id == p.id }) { data.punch[i] = p } }
    func deletePunch(_ p: PunchItem) { data.punch.removeAll { $0.id == p.id } }

    // MARK: - CRUD: Estimate
    func addEstimate(_ e: EstimateLine) { data.estimate.append(e) }
    func updateEstimate(_ e: EstimateLine) { if let i = data.estimate.firstIndex(where: { $0.id == e.id }) { data.estimate[i] = e } }
    func deleteEstimate(_ e: EstimateLine) { data.estimate.removeAll { $0.id == e.id } }

    // MARK: - CRUD: Limits
    func addLimit(_ l: BudgetLimit) { data.limits.append(l) }
    func updateLimit(_ l: BudgetLimit) { if let i = data.limits.firstIndex(where: { $0.id == l.id }) { data.limits[i] = l } }
    func deleteLimit(_ l: BudgetLimit) { data.limits.removeAll { $0.id == l.id } }

    // MARK: - CRUD: Tools
    func addTool(_ t: Tool) { data.tools.append(t) }
    func updateTool(_ t: Tool) { if let i = data.tools.firstIndex(where: { $0.id == t.id }) { data.tools[i] = t } }
    func deleteTool(_ t: Tool) { data.tools.removeAll { $0.id == t.id } }

    // MARK: - CRUD: Quotes
    func addQuote(_ q: Quote) { data.quotes.append(q) }
    func updateQuote(_ q: Quote) { if let i = data.quotes.firstIndex(where: { $0.id == q.id }) { data.quotes[i] = q } }
    func deleteQuote(_ q: Quote) { data.quotes.removeAll { $0.id == q.id } }
    func chooseQuote(_ q: Quote) {
        for i in data.quotes.indices where data.quotes[i].item == q.item {
            data.quotes[i].chosen = (data.quotes[i].id == q.id)
        }
    }

    // MARK: - CRUD: Safety
    func addSafety(_ s: SafetyItem) { data.safety.append(s) }
    func updateSafety(_ s: SafetyItem) { if let i = data.safety.firstIndex(where: { $0.id == s.id }) { data.safety[i] = s } }
    func deleteSafety(_ s: SafetyItem) { data.safety.removeAll { $0.id == s.id } }

    // MARK: - CRUD: Photos
    func addPhoto(_ p: PhotoNote) { data.photos.append(p) }
    func updatePhoto(_ p: PhotoNote) { if let i = data.photos.firstIndex(where: { $0.id == p.id }) { data.photos[i] = p } }
    func deletePhoto(_ p: PhotoNote) {
        ImageStore.delete(p.imageFileName)
        data.photos.removeAll { $0.id == p.id }
    }

    // MARK: - Defaults

    static func defaultSafety() -> [SafetyItem] {
        ["Electrical isolated before work", "Ladders & scaffolding secured",
         "Dust extraction / mask in use", "Power tools inspected",
         "Clear site access & exits", "First-aid kit on site"]
            .map { SafetyItem(label: $0) }
    }

    static func defaultQuality() -> [QualityCriterion] {
        ["Surfaces level and even", "Work fully completed",
         "Photo evidence captured", "Client sign-off comment"]
            .map { QualityCriterion(label: $0) }
    }

    // MARK: - Sample project

    static func makeSample() -> ProjectData {
        var d = ProjectData()
        d.budgetTotal = 18500

        let living = Room(name: "Living Room", kind: .room, area: 24, status: .active, priority: .high, colorHex: "5EC8E5")
        let kitchen = Room(name: "Kitchen", kind: .room, area: 14, status: .active, priority: .high, colorHex: "FFC400")
        let bath = Room(name: "Bathroom", kind: .room, area: 6, status: .planned, priority: .medium, colorHex: "3FB984")
        let hall = Room(name: "Hallway", kind: .room, area: 9, status: .planned, priority: .low, colorHex: "9B8CFF")
        d.rooms = [living, kitchen, bath, hall]

        d.stages = StageKind.allCases.enumerated().map { idx, kind in
            Stage(name: kind.label, kind: kind,
                  status: idx == 0 ? .done : (idx == 1 ? .active : .planned), order: idx)
        }
        let prep = d.stages[0], rough = d.stages[1], finish = d.stages[2]

        d.measurements = [
            Measurement(roomId: living.id, label: "Floor", length: 6, width: 4, height: 2.7, surplusPercent: 10),
            Measurement(roomId: kitchen.id, label: "Floor", length: 3.5, width: 4, height: 2.7, surplusPercent: 12),
            Measurement(roomId: bath.id, label: "Walls", length: 2, width: 3, height: 2.5, surplusPercent: 15)
        ]

        d.materials = [
            Material(roomId: living.id, name: "Oak laminate", quantity: 26, unit: "m²", unitPrice: 22, status: .ordered, remaining: 4),
            Material(roomId: living.id, name: "Wall paint (matte)", quantity: 18, unit: "L", unitPrice: 9, status: .received, remaining: 3),
            Material(roomId: kitchen.id, name: "Wall tiles", quantity: 12, unit: "m²", unitPrice: 31, status: .toBuy, remaining: 0),
            Material(roomId: bath.id, name: "Waterproof membrane", quantity: 8, unit: "m²", unitPrice: 14, status: .toBuy, remaining: 0),
            Material(roomId: kitchen.id, name: "Adhesive", quantity: 6, unit: "bag", unitPrice: 11, status: .ordered, remaining: 1)
        ]

        d.tasks = [
            WorkTask(title: "Strip old flooring", roomId: living.id, stageId: prep.id, status: .done, dueDate: Date().addingTimeInterval(-86400 * 3), assignee: "Contractor A", role: .contractor),
            WorkTask(title: "Level subfloor", roomId: living.id, stageId: rough.id, status: .active, dueDate: Date().addingTimeInterval(86400 * 2), assignee: "Contractor A", role: .contractor),
            WorkTask(title: "Tile kitchen wall", roomId: kitchen.id, stageId: rough.id, status: .planned, dueDate: Date().addingTimeInterval(86400 * 5), assignee: "Tiler", role: .helper),
            WorkTask(title: "Waterproof bathroom", roomId: bath.id, stageId: rough.id, status: .blocked, dueDate: Date().addingTimeInterval(86400 * 4), assignee: "Owner", role: .owner),
            WorkTask(title: "Paint living room", roomId: living.id, stageId: finish.id, status: .planned, dueDate: Date().addingTimeInterval(86400 * 9), assignee: "Owner", role: .owner)
        ]

        d.issues = [
            Issue(title: "Tiles back-ordered", detail: "Supplier delay ~1 week", kind: .shortage, priority: .high, roomId: kitchen.id),
            Issue(title: "Damp patch on wall", detail: "Check before waterproofing", kind: .defect, priority: .high, roomId: bath.id),
            Issue(title: "Confirm paint finish", detail: "Matte vs satin?", kind: .question, priority: .low, roomId: living.id, resolved: true)
        ]

        d.permits = [
            PermitDoc(name: "Renovation notice", category: "Permit", expiry: Date().addingTimeInterval(86400 * 120)),
            PermitDoc(name: "Boiler warranty", category: "Warranty", expiry: Date().addingTimeInterval(86400 * 20)),
            PermitDoc(name: "Contractor agreement", category: "Contract", expiry: nil)
        ]

        d.milestones = [
            Milestone(title: "Demolition complete", date: Date().addingTimeInterval(-86400 * 2), stageId: prep.id, done: true),
            Milestone(title: "Rough work done", date: Date().addingTimeInterval(86400 * 12), stageId: rough.id),
            Milestone(title: "Final handover", date: Date().addingTimeInterval(86400 * 38), stageId: finish.id)
        ]

        d.quality = defaultQuality()
        d.quality[0].passed = true; d.quality[0].hasEvidence = true

        d.punch = [
            PunchItem(title: "Touch up skirting paint", roomId: living.id),
            PunchItem(title: "Silicone bathroom edges", roomId: bath.id),
            PunchItem(title: "Adjust cabinet door", roomId: kitchen.id, closed: true)
        ]

        d.estimate = [
            EstimateLine(name: "Flooring labor", category: "Labor", quantity: 26, unitCost: 12),
            EstimateLine(name: "Tiling labor", category: "Labor", quantity: 12, unitCost: 18),
            EstimateLine(name: "Laminate", category: "Material", quantity: 26, unitCost: 22),
            EstimateLine(name: "Tiles", category: "Material", quantity: 12, unitCost: 31)
        ]

        let share = d.budgetTotal / Double(d.rooms.count)
        d.limits = d.rooms.map { BudgetLimit(name: $0.name, roomId: $0.id, limit: share) }

        d.tools = [
            Tool(name: "Cordless drill", status: .available),
            Tool(name: "Tile cutter", status: .needed, isRental: true, notes: "Rent for 2 days"),
            Tool(name: "Laser level", status: .missing),
            Tool(name: "Dust extractor", status: .available, isRental: true)
        ]

        d.quotes = [
            Quote(supplier: "BuildMart", item: "Wall tiles", price: 372, leadDays: 7, delivery: "Delivery", notes: "Free over $300"),
            Quote(supplier: "TileWorld", item: "Wall tiles", price: 348, leadDays: 12, delivery: "Pickup", notes: "Cheaper, slower", chosen: true),
            Quote(supplier: "ProSupply", item: "Laminate", price: 560, leadDays: 4, delivery: "Delivery")
        ]

        d.safety = defaultSafety()
        d.safety[0].checked = true; d.safety[3].checked = true
        d.safety[1].hazardFlagged = true

        return d
    }
}
