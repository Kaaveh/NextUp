import AppKit
import NextUpCore

/// NextUp's own Notion-style panel, its only meeting alert: the title, the status, `Join Google Meet` and a close button
/// on hover (meeting-alerts R31–R34).
/// `MeetingAlerts` opens, stacks and closes it; normal mode only (R35).
final class MeetingPanel: NSPanel {
    let alert: Alert
    /// Called once when the panel closes, so the ones below move up (R32).
    private let onClose: (MeetingPanel) -> Void
    private let status = NSTextField(labelWithString: "")
    /// The close button, always shown (R31, R34).
    private let closeButton = CloseButton()
    /// The card's size, and the transparent margin above and left of it that holds the close button (R31).
    static let card = NSSize(width: 460, height: 72)
    static let margin: CGFloat = 16

    init(_ alert: Alert, now: Date, onClose: @escaping (MeetingPanel) -> Void) {
        self.alert = alert
        self.onClose = onClose
        super.init(contentRect: NSRect(x: 0, y: 0, width: Self.card.width + Self.margin, height: Self.card.height + Self.margin),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // R32: above other windows, on every Space and over full-screen apps, never taking focus.
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        // R31: dark in light and dark mode, the shape drawn by the content view's layer.
        appearance = NSAppearance(named: .darkAqua)
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        contentView = layout()
        update(now: now)
    }

    /// The status from `panelStatus`; `nil` closes the panel (R27, R33).
    func update(now: Date) {
        guard let text = AlertPlan.panelStatus(for: alert, now: now) else { return dismiss() }
        let line = NSMutableAttributedString(string: text, attributes: [.foregroundColor: NSColor.systemRed])
        line.append(NSAttributedString(string: " · " + alert.timeRange, attributes: [.foregroundColor: NSColor.secondaryLabelColor]))
        line.addAttribute(.font, value: NSFont.systemFont(ofSize: 12), range: NSRange(location: 0, length: line.length))
        status.attributedStringValue = line
    }

    @objc func dismiss() {
        guard isVisible else { return }
        orderOut(nil)
        onClose(self)
    }

    // MARK: Layout (R31)

    private func layout() -> NSView {
        let container = NSView()
        let view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = Self.rgb(0x2C).cgColor
        view.layer?.cornerRadius = 12
        view.layer?.borderWidth = 1
        view.layer?.borderColor = Self.rgb(0x3B).cgColor

        let title = NSTextField(labelWithString: alert.title)
        title.font = .systemFont(ofSize: 13, weight: .medium)
        title.textColor = .labelColor
        title.lineBreakMode = .byTruncatingTail
        title.maximumNumberOfLines = 1
        status.lineBreakMode = .byTruncatingTail
        for label in [title, status] { label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) }
        let text = NSStackView(views: [title, status])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2

        let join = NSButton(title: "Join Google Meet", target: self, action: #selector(joinMeeting))
        join.image = AppDelegate.meetLogo
        join.imagePosition = .imageLeading
        join.font = .systemFont(ofSize: 13)
        let chevron = NSButton(image: NSImage(systemSymbolName: "chevron.down", accessibilityDescription: "More")!,
                               target: self, action: #selector(showMore(_:)))
        let divider = NSView()
        divider.wantsLayer = true
        divider.layer?.backgroundColor = Self.rgb(0x2C).cgColor
        for button in [join, chevron] {
            button.isBordered = false
            button.contentTintColor = .labelColor
        }
        let group = NSStackView(views: [join, divider, chevron])
        group.spacing = 0
        group.setCustomSpacing(10, after: join)
        group.edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 0)
        group.wantsLayer = true
        group.layer?.backgroundColor = Self.rgb(0x37).cgColor
        group.layer?.cornerRadius = 6
        join.setContentHuggingPriority(.required, for: .horizontal)
        group.setContentCompressionResistancePriority(.required, for: .horizontal)

        closeButton.target = self
        closeButton.action = #selector(dismiss)

        for subview in [text, group] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        for subview in [view, closeButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            view.widthAnchor.constraint(equalToConstant: Self.card.width),
            view.heightAnchor.constraint(equalToConstant: Self.card.height),
            text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            text.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            text.trailingAnchor.constraint(lessThanOrEqualTo: group.leadingAnchor, constant: -12),
            group.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            group.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            group.heightAnchor.constraint(equalToConstant: 28),
            divider.widthAnchor.constraint(equalToConstant: 1),
            divider.heightAnchor.constraint(equalTo: group.heightAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 28),
            chevron.heightAnchor.constraint(equalToConstant: 28),
            closeButton.centerXAnchor.constraint(equalTo: view.leadingAnchor),
            closeButton.centerYAnchor.constraint(equalTo: view.topAnchor),
            closeButton.size,
            closeButton.heightAnchor.constraint(equalTo: closeButton.widthAnchor),
        ])
        return container
    }

    private static func rgb(_ gray: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(gray) / 255, green: CGFloat(gray) / 255, blue: CGFloat(gray) / 255, alpha: 1)
    }

    // MARK: Actions (R34)

    @objc private func joinMeeting() {
        MeetingAlerts.open(alert.url)
        dismiss()
    }

    @objc private func showMore(_ sender: NSButton) {
        let menu = NSMenu()
        menu.addItem(withTitle: "Dismiss", action: #selector(dismiss), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Copy link", action: #selector(copyLink), keyEquivalent: "").target = self
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.isFlipped ? sender.bounds.maxY + 4 : -4), in: sender)
    }

    @objc private func copyLink() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(alert.url.absoluteString, forType: .string)
    }
}


/// The round close button of R31: an 18 pt circle that grows to 24 pt about its centre while the pointer is over it.
/// Drawn by hand, so it stays a circle at every size; the frame is 6 pt larger than the circle, room for its shadow.
private final class CloseButton: NSButton {
    static let rest: CGFloat = 18
    static let grown: CGFloat = 24
    static let shadowRoom: CGFloat = 6
    lazy var size = widthAnchor.constraint(equalToConstant: Self.rest + Self.shadowRoom)
    private static let xmark = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Dismiss")?
        .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 12, weight: .bold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [gray(0x2C)])))

    init() {
        super.init(frame: .zero)
        title = ""
        isBordered = false
        setAccessibilityLabel("Dismiss")
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func draw(_ dirtyRect: NSRect) {
        let circle = NSBezierPath(ovalIn: bounds.insetBy(dx: Self.shadowRoom / 2 + 0.5, dy: Self.shadowRoom / 2 + 0.5))
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.4)
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.set()
        Self.gray(0xC8).setFill()
        circle.fill()
        NSGraphicsContext.restoreGraphicsState()
        Self.gray(0x3B).setStroke()
        circle.lineWidth = 1
        circle.stroke()
        // The ✕ scales with the circle: 40% of its diameter.
        if let xmark = Self.xmark {
            let side = (bounds.width - Self.shadowRoom) * 0.4
            let s = xmark.size, scale = side / max(s.width, s.height)
            let w = s.width * scale, h = s.height * scale
            xmark.draw(in: NSRect(x: bounds.midX - w / 2, y: bounds.midY - h / 2, width: w, height: h))
        }
    }

    override func layout() {
        super.layout()
        needsDisplay = true
        window?.invalidateShadow()
    }

    override func mouseEntered(with event: NSEvent) { setGrown(true) }
    override func mouseExited(with event: NSEvent) { setGrown(false) }

    private func setGrown(_ grown: Bool) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            context.allowsImplicitAnimation = true
            size.animator().constant = (grown ? Self.grown : Self.rest) + Self.shadowRoom
            superview?.layoutSubtreeIfNeeded()
        }
    }

    private static func gray(_ value: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(value) / 255, green: CGFloat(value) / 255, blue: CGFloat(value) / 255, alpha: 1)
    }
}
