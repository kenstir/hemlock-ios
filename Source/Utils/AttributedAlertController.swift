import UIKit

final class AlertAction {
    enum Style {
        case `default`
        case cancel
        case destructive
    }

    let title: String
    let style: Style
    let handler: (() -> Void)?

    init(title: String, style: Style = .default, handler: (() -> Void)? = nil) {
        self.title = title
        self.style = style
        self.handler = handler
    }
}

final class AttributedAlertController: UIViewController, UITextViewDelegate {

    private let titleText: String?
    private let attributedMessage: NSAttributedString
    private var actions: [AlertAction] = []

    // MARK: Init

    init(title: String?, message: NSAttributedString) {
        self.titleText = title
        self.attributedMessage = message
        super.init(nibName: nil, bundle: nil)

        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: Public API

    func addAction(_ action: AlertAction) {
        actions.append(action)
    }

    /// Converts an HTML fragment to an attributed string with dynamic type and dark mode support,
    /// or returns nil if the conversion fails.
    static func attributedString(fromHTML html: String) -> NSAttributedString? {
        guard let data = html.data(using: .utf8),
              let mutable = try? NSMutableAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.html], documentAttributes: nil) else { return nil }

        let fullRange = NSRange(location: 0, length: mutable.length)

        // The basic HTML parsing gives us a fixed-size black font, so we need to fix it.
        // Enumerate existing attributes and replace fonts with scaled, preferred fonts
        // preserving symbolic traits (bold/italic) where possible.
//        mutable.enumerateAttributes(in: fullRange, options: []) { attrs, range, _ in
//            // Determine traits from any existing font
//            var traits = UIFontDescriptor.SymbolicTraits()
//            if let f = attrs[.font] as? UIFont {
//                traits = f.fontDescriptor.symbolicTraits
//            }
//
//            // Create a footnote-sized font
//            var desc = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .footnote)
//            if let descWithTraits = desc.withSymbolicTraits(traits) {
//                desc = descWithTraits
//            }
//            let resolvedFont = UIFont(descriptor: desc, size: 0)
//            let scaled = UIFontMetrics(forTextStyle: .body).scaledFont(for: resolvedFont)
//
//            // Replace font and foregroundColor in this range
//            mutable.addAttribute(.font, value: scaled, range: range)
//            mutable.addAttribute(.foregroundColor, value: UIColor.label, range: range)
//        }

        // On further examination, it seems all we really have to do is fix the foreground color here
        // because later we set the textView.font to a dynamic type *after* setting the attributedText
        mutable.enumerateAttributes(in: fullRange, options: []) { attrs, range, _ in
            mutable.addAttribute(.foregroundColor, value: UIColor.label, range: range)
        }

        return mutable
    }

    // MARK: UI

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)

        // Large continuous corners like the iOS 26+ alert
        let cornerRadius: CGFloat = 34

        let container = UIView()
        container.layer.cornerRadius = cornerRadius
        container.layer.cornerCurve = .continuous
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.2
        container.layer.shadowRadius = 24
        container.layer.shadowOffset = CGSize(width: 0, height: 8)
        container.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(container)

        let blurView = UIVisualEffectView(effect: Self.makeBackgroundEffect())
        blurView.layer.cornerRadius = cornerRadius
        blurView.layer.cornerCurve = .continuous
        blurView.layer.masksToBounds = true
        blurView.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(blurView)

        NSLayoutConstraint.activate([
            blurView.topAnchor.constraint(equalTo: container.topAnchor),
            blurView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            blurView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)

        // Title
        if let titleText {
            let titleLabel = UILabel()
            titleLabel.text = titleText
            titleLabel.font = .preferredFont(forTextStyle: .headline)
            titleLabel.textAlignment = .center
            titleLabel.numberOfLines = 0
            stack.addArrangedSubview(titleLabel)
        }

        // Message (UITextView for links)
        let textView = UITextView()
        textView.attributedText = attributedMessage
        textView.font = .preferredFont(forTextStyle: .footnote)
        textView.textAlignment = .center
        textView.isEditable = false
        textView.isScrollEnabled = false
        textView.backgroundColor = .clear
        textView.delegate = self
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0

        // Ensure link color matches label color
        textView.linkTextAttributes = [
            .foregroundColor: UIColor.label
        ]

        stack.addArrangedSubview(textView)

        // Buttons
        let buttonStack = makeButtonStack()
        stack.addArrangedSubview(buttonStack)

        // Layout
        NSLayoutConstraint.activate([
            container.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            container.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            container.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            container.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -32),
            container.widthAnchor.constraint(lessThanOrEqualToConstant: 340),

            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 28),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -20),
        ])

        // Prefer the full width when there is room
        let preferredWidth = container.widthAnchor.constraint(equalToConstant: 340)
        preferredWidth.priority = .defaultHigh
        preferredWidth.isActive = true
    }

    /// Liquid Glass on iOS 26+, system blur on earlier releases.
    private static func makeBackgroundEffect() -> UIVisualEffect {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            return UIGlassEffect()
        }
        #endif
        return UIBlurEffect(style: .systemThickMaterial)
    }

    private func makeButtonStack() -> UIView {
        // Like the system alert: up to two buttons side by side, otherwise stacked
        let isVertical = actions.count > 2

        let stack = UIStackView()
        stack.axis = isVertical ? .vertical : .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        // Show the cancel button first when side by side, like the system alert
        let ordered = isVertical ? actions : actions.sorted { $0.style == .cancel && $1.style != .cancel }
        for action in ordered {
            stack.addArrangedSubview(makeButton(for: action))
        }

        return container
    }

    /// Capsule-shaped buttons: a tinted pill for the default action, a gray pill for cancel.
    private func makeButton(for action: AlertAction) -> UIButton {
        var config: UIButton.Configuration
        switch action.style {
        case .default:
            config = .filled()
            config.baseBackgroundColor = App.theme.accentColor
            config.baseForegroundColor = .white
        case .cancel:
            config = .gray()
            config.baseForegroundColor = .label
        case .destructive:
            config = .tinted()
            config.baseBackgroundColor = .systemRed
            config.baseForegroundColor = .systemRed
        }
        config.cornerStyle = .capsule
        config.title = action.title
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attrs in
            var attrs = attrs
            attrs.font = UIFont.preferredFont(forTextStyle: .headline)
            return attrs
        }

        let button = UIButton(configuration: config)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true

        button.addAction(UIAction { [weak self] _ in
            self?.dismiss(animated: true) {
                action.handler?()
            }
        }, for: .touchUpInside)

        return button
    }
}
