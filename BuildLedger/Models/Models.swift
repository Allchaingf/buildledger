//
//  Models.swift
//  BuildLedger
//
//  Domain models for the offline build-ledger. Everything is Codable + Identifiable
//  so the entire project can be persisted to disk as JSON. No accounts, no users —
//  records belong to the local project only.
//

import SwiftUI

// MARK: - Project type (set during onboarding)

enum ProjectType: String, CaseIterable, Identifiable, Codable {
    case repair, renovation, inspection, materials
    var id: String { rawValue }
    var title: String {
        switch self {
        case .repair:      return "Repair"
        case .renovation:  return "Renovation"
        case .inspection:  return "Inspection"
        case .materials:   return "Materials"
        }
    }
    var subtitle: String {
        switch self {
        case .repair:      return "Fix specific defects and worn areas"
        case .renovation:  return "Full remodel across multiple rooms"
        case .inspection:  return "Survey condition and log findings"
        case .materials:   return "Plan and track purchases & stock"
        }
    }
    var icon: String {
        switch self {
        case .repair:      return "wrench.and.screwdriver.fill"
        case .renovation:  return "hammer.fill"
        case .inspection:  return "magnifyingglass.circle.fill"
        case .materials:   return "shippingbox.fill"
        }
    }
}

enum BudgetMode: String, CaseIterable, Identifiable, Codable {
    case byRoom, byStage, byMaterial
    var id: String { rawValue }
    var label: String {
        switch self {
        case .byRoom:     return "By Room"
        case .byStage:    return "By Stage"
        case .byMaterial: return "By Material"
        }
    }
    var icon: String {
        switch self {
        case .byRoom:     return "square.split.bottomrightquarter"
        case .byStage:    return "list.bullet.indent"
        case .byMaterial: return "shippingbox"
        }
    }
}

// MARK: - Shared status enums

enum WorkStatus: String, CaseIterable, Identifiable, Codable {
    case planned, active, blocked, done
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .planned: return BLColor.info
        case .active:  return BLColor.safety
        case .blocked: return BLColor.danger
        case .done:    return BLColor.success
        }
    }
    var icon: String {
        switch self {
        case .planned: return "calendar"
        case .active:  return "bolt.fill"
        case .blocked: return "exclamationmark.octagon.fill"
        case .done:    return "checkmark.circle.fill"
        }
    }
}

enum Priority: String, CaseIterable, Identifiable, Codable {
    case low, medium, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low:    return BLColor.info
        case .medium: return BLColor.safety
        case .high:   return BLColor.danger
        }
    }
}

// MARK: - Room / work area

enum AreaKind: String, CaseIterable, Identifiable, Codable {
    case room, wall, floor, exterior, utility
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .room:     return "bed.double.fill"
        case .wall:     return "rectangle.split.2x1"
        case .floor:    return "square.grid.3x3.fill"
        case .exterior: return "house.fill"
        case .utility:  return "bolt.horizontal.fill"
        }
    }
}

struct Room: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: AreaKind = .room
    var area: Double = 0           // in current unit's area unit
    var status: WorkStatus = .planned
    var priority: Priority = .medium
    var colorHex: String = "5EC8E5"
    var notes: String = ""

    var color: Color { Color(hex: colorHex) }

    static let palette = ["5EC8E5", "FFC400", "3FB984", "E5544B", "9B8CFF", "F4A100", "4C8DD6"]
}

// MARK: - Measurement

struct Measurement: Identifiable, Codable, Equatable {
    var id = UUID()
    var roomId: UUID?
    var label: String
    var length: Double = 0
    var width: Double = 0
    var height: Double = 0
    var surplusPercent: Double = 10   // material waste allowance

    /// Floor area length × width.
    var area: Double { length * width }
    /// Wall area = perimeter × height (2*(l+w)*h).
    var wallArea: Double { 2 * (length + width) * height }
    /// Area including surplus allowance.
    var areaWithSurplus: Double { area * (1 + surplusPercent / 100) }
}

// MARK: - Material

enum MaterialStatus: String, CaseIterable, Identifiable, Codable {
    case toBuy, ordered, received
    var id: String { rawValue }
    var label: String {
        switch self {
        case .toBuy:    return "To Buy"
        case .ordered:  return "Ordered"
        case .received: return "Received"
        }
    }
    var color: Color {
        switch self {
        case .toBuy:    return BLColor.danger
        case .ordered:  return BLColor.safety
        case .received: return BLColor.success
        }
    }
}

struct Material: Identifiable, Codable, Equatable {
    var id = UUID()
    var roomId: UUID?
    var name: String
    var quantity: Double = 1
    var unit: String = "pcs"
    var unitPrice: Double = 0
    var status: MaterialStatus = .toBuy
    var remaining: Double = 0

    var lineTotal: Double { quantity * unitPrice }
}

// MARK: - Stage

enum StageKind: String, CaseIterable, Identifiable, Codable {
    case preparation, rough, finish, verify
    var id: String { rawValue }
    var label: String {
        switch self {
        case .preparation: return "Preparation"
        case .rough:       return "Rough Work"
        case .finish:      return "Finish"
        case .verify:      return "Verify"
        }
    }
    var icon: String {
        switch self {
        case .preparation: return "shippingbox.fill"
        case .rough:       return "hammer"
        case .finish:      return "paintbrush.fill"
        case .verify:      return "checkmark.seal.fill"
        }
    }
}

struct Stage: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: StageKind = .preparation
    var status: WorkStatus = .planned
    var order: Int = 0
}

// MARK: - Task

struct WorkTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String = ""
    var roomId: UUID?
    var stageId: UUID?
    var status: WorkStatus = .planned
    var dueDate: Date?
    var assignee: String = ""
    var role: CrewRole = .owner
    var notify: Bool = false
}

enum CrewRole: String, CaseIterable, Identifiable, Codable {
    case owner, contractor, helper
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .owner:      return "person.fill"
        case .contractor: return "person.2.fill"
        case .helper:     return "hand.raised.fill"
        }
    }
}

// MARK: - Issue / blocker

enum IssueKind: String, CaseIterable, Identifiable, Codable {
    case defect, delay, shortage, question
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .defect:   return "exclamationmark.triangle.fill"
        case .delay:    return "exclamationmark.triangle.fill"
        case .shortage: return "shippingbox"
        case .question: return "questionmark.circle.fill"
        }
    }
}

struct Issue: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String = ""
    var kind: IssueKind = .defect
    var priority: Priority = .medium
    var roomId: UUID?
    var resolved: Bool = false
    var createdAt: Date = Date()
}

// MARK: - Documents & permits

struct PermitDoc: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var category: String = "Permit"   // Permit / Warranty / Contract / Invoice
    var expiry: Date?
    var notes: String = ""

    var isExpiringSoon: Bool {
        guard let expiry = expiry else { return false }
        return expiry.timeIntervalSinceNow < 60 * 60 * 24 * 30 && expiry.timeIntervalSinceNow > 0
    }
    var isExpired: Bool {
        guard let expiry = expiry else { return false }
        return expiry.timeIntervalSinceNow < 0
    }
}

// MARK: - Milestone / timeline

struct Milestone: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var date: Date
    var stageId: UUID?
    var done: Bool = false
}

// MARK: - Quality check

struct QualityCriterion: Identifiable, Codable, Equatable {
    var id = UUID()
    var label: String
    var passed: Bool = false
    var hasEvidence: Bool = false
    var comment: String = ""
}

// MARK: - Punch list

struct PunchItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var roomId: UUID?
    var closed: Bool = false
}

// MARK: - Estimate

struct EstimateLine: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var category: String = "Labor"   // Labor / Material
    var quantity: Double = 1
    var unitCost: Double = 0
    var lineTotal: Double { quantity * unitCost }
}

// MARK: - Budget limit

struct BudgetLimit: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var roomId: UUID?
    var limit: Double
    var spent: Double = 0
}

// MARK: - Tools

enum ToolStatus: String, CaseIterable, Identifiable, Codable {
    case available, needed, missing
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .available: return BLColor.success
        case .needed:    return BLColor.safety
        case .missing:   return BLColor.danger
        }
    }
}

struct Tool: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var status: ToolStatus = .available
    var isRental: Bool = false
    var notes: String = ""
}

// MARK: - Supplier quote

struct Quote: Identifiable, Codable, Equatable {
    var id = UUID()
    var supplier: String
    var item: String = ""
    var price: Double = 0
    var leadDays: Int = 0
    var delivery: String = "Pickup"
    var notes: String = ""
    var chosen: Bool = false
}

// MARK: - Safety

struct SafetyItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var label: String
    var checked: Bool = false
    var hazardFlagged: Bool = false
}

// MARK: - Photo note

struct PhotoNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var imageFileName: String       // stored in Documents dir
    var caption: String = ""
    var markerX: Double = 0.5       // normalized 0...1
    var markerY: Double = 0.5
    var problem: String = ""
    var roomId: UUID?
    var createdAt: Date = Date()
}
