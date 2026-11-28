import Foundation
import Testing
@testable import MochiLink

/// The phone's own messages on their way to the Mac (report points 37, 38, 40, 60, 61) and late frames (42).
@Suite struct OutboxTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func line(_ minutesAgo: Double, kind: ChatLine.Kind = .user) -> ChatLine {
        ChatLine(kind: kind, from: "", text: "x", time: now.addingTimeInterval(-minutesAgo * 60))
    }

    @Test func aLateReceiptOverrulesAnEarlierFailure() {
        var box = Outbox()
        let message = line(1)
        box.pending.insert(message.id)
        box.sent(message.id, ok: false)
        #expect(box.state(of: message, now: now) == .failed)
        #expect(box.toResend([message], now: now, inbox: false) == [message])
        // The receipt of the first try comes late: delivered, no longer failed, nothing to send again.
        box.receipt(message.id, read: true, at: now)
        #expect(box.state(of: message, now: now) == .read(now))
        #expect(box.toResend([message], now: now, inbox: true).isEmpty)
        // A later failed attempt does not take the receipt back.
        box.sent(message.id, ok: false)
        #expect(box.state(of: message, now: now) == .read(now) && !box.unsent.contains(message.id))
    }

    @Test func everyUnconfirmedMessageFollowsTheSameAgeRule() {
        var box = Outbox()
        let young = line(5), old = line(31), oldFailed = line(31)
        box.pending = [young.id, old.id, oldFailed.id]
        box.sent(oldFailed.id, ok: false)
        // Older than the window: shown as failed (with "try again" and "discard"), never sent again by itself.
        #expect(box.state(of: young, now: now) == .sending)
        #expect(box.state(of: old, now: now) == .failed)
        #expect(box.state(of: oldFailed, now: now) == .failed)
        #expect(box.toResend([young, old, oldFailed], now: now, inbox: true) == [young])
        box.discard(old.id)
        #expect(!box.pending.contains(old.id))
    }

    @Test func aMessageThatWentOutIsSentAgainOnlyToAMacWithAnInbox() {
        var box = Outbox()
        let message = line(2)
        box.pending.insert(message.id)
        box.sent(message.id, ok: true)
        // An older Mac would start a routine keyword twice: only what never went out is sent again there.
        #expect(box.toResend([message], now: now, inbox: false).isEmpty)
        #expect(box.toResend([message], now: now, inbox: true) == [message])
    }

    @Test func refusedMessagesAreNotSentAgain() {
        var box = Outbox()
        let message = line(1)
        box.pending.insert(message.id)
        box.receipt(message.id, read: false, refused: true, at: now)
        #expect(box.state(of: message, now: now) == .refused)
        #expect(box.toResend([message], now: now, inbox: true).isEmpty)
    }

    @Test func confirmedMessagesDoNotStayOnThePhoneForEver() {
        var box = Outbox()
        var lines = [line(400)]
        let confirmed = lines[0], open = line(399)
        lines.append(open)
        box.pending = [confirmed.id, open.id]
        box.receipt(confirmed.id, read: true, at: now)
        lines += (0..<Outbox.keptLines).map { _ in line(1, kind: .coordinator) }
        let kept = box.kept(lines, now: now)
        // A confirmed routine keyword that never shows up in the Mac's history leaves with the window; an open one stays.
        #expect(!kept.contains(confirmed) && kept.contains(open) && kept.count == Outbox.keptLines + 1)
        box.prune(to: kept)
        #expect(box.readAt[confirmed.id] == nil && box.pending == [open.id])
        // Not for ever either.
        let ancient = line(Outbox.keep / 60 + 1)
        box.pending.insert(ancient.id)
        #expect(box.kept([ancient] + (0..<Outbox.keptLines).map { _ in line(1, kind: .coordinator) }, now: now).contains(ancient) == false)
    }

    @Test func thinkingNeedsAConfirmedMessageOrAFreshReport() {
        var box = Outbox()
        let message = line(1)
        box.pending.insert(message.id)
        // The last report said "working", but this message never reached the Mac: no "thinking".
        #expect(!box.thinking(lines: [message], questionsWait: false, coordinatorWorking: true, heard: now, now: now))
        box.receipt(message.id, read: false, at: now)
        #expect(box.thinking(lines: [message], questionsWait: false, coordinatorWorking: false, heard: now, now: now))
        // General work of the coordinator counts only while the report is fresh.
        let answer = line(0, kind: .coordinator)
        #expect(box.thinking(lines: [message, answer], questionsWait: false, coordinatorWorking: true, heard: now.addingTimeInterval(-60), now: now))
        #expect(!box.thinking(lines: [message, answer], questionsWait: false, coordinatorWorking: true, heard: now.addingTimeInterval(-3600), now: now))
        #expect(!box.thinking(lines: [message, answer], questionsWait: false, coordinatorWorking: true, heard: nil, now: now))
    }

    @Test func aLateFrameDoesNotTurnTheStateBack() {
        var order = Freshness()
        let first = order.accept("approvals", sent: now)
        let late = order.accept("approvals", sent: now.addingTimeInterval(-5))
        let otherKind = order.accept("snapshot", sent: now.addingTimeInterval(-5))
        let newer = order.accept("approvals", sent: now.addingTimeInterval(1))
        #expect(first && !late && otherKind && newer)
        // The contact time is the frame's, never in the future and never going back.
        #expect(Freshness.heard(nil, frame: now.addingTimeInterval(-3600), now: now) == now.addingTimeInterval(-3600))
        #expect(Freshness.heard(now, frame: now.addingTimeInterval(-3600), now: now) == now)
        #expect(Freshness.heard(nil, frame: now.addingTimeInterval(600), now: now) == now)
    }

    @Test func theLiveActivityFollowsTheRealContact() {
        let pushed = now.addingTimeInterval(-11 * 60)
        // Unchanged content is still renewed after a while, so its stale date moves on with the contact.
        #expect(LiveTiming.push(changed: false, pushed: pushed, now: now))
        #expect(!LiveTiming.push(changed: false, pushed: now.addingTimeInterval(-60), now: now))
        #expect(LiveTiming.staleDate(heard: now.addingTimeInterval(-600), now: now) == now.addingTimeInterval(20 * 60))
        // Yesterday's state starts no new activity.
        #expect(!LiveTiming.mayStart(heard: now.addingTimeInterval(-86_400), now: now))
        #expect(!LiveTiming.mayStart(heard: nil, now: now))
        #expect(LiveTiming.mayStart(heard: now.addingTimeInterval(-60), now: now))
    }
}
