//
//  MethodCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 1/7/26.
//

import UIKit

class MethodCollectionViewCell: UICollectionViewCell {

    static let identifier = "MethodCollectionViewCell"

    private let checkboxImage: UIImageView = {

        let image = UIImageView()

        image.tintColor = UIColor(
            red: 0,
            green: 0.1258,
            blue: 0.267,
            alpha: 1
        )

        image.contentMode = .scaleAspectFit
        image.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(equalToConstant: 24),
            image.heightAnchor.constraint(equalToConstant: 24)
        ])

        return image

    }()

    private let cardIcon: UIImageView = {

        let image = UIImageView()

        image.image = UIImage(
            systemName: "creditcard.fill"
        )?.withConfiguration(
            UIImage.SymbolConfiguration(
                pointSize: 24,
                weight: .medium
            )
        )

        image.tintColor = UIColor(
            red: 0,
            green: 0.133,
            blue: 0.287,
            alpha: 1
        )

        image.contentMode = .scaleAspectFit
        image.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(equalToConstant: 24),
            image.heightAnchor.constraint(equalToConstant: 24)
        ])

        return image

    }()

    private let cardTypeLabel: UILabel = {

        let label = UILabel()

        label.numberOfLines = 0
        label.textAlignment = .left

        label.font = UIFont(
            name: "Inter-Regular",
            size: 17
        ) ?? .systemFont(ofSize: 17)

        label.textColor = .secondaryLabel

        return label

    }()

    override init(frame: CGRect) {

        super.init(frame: frame)

        setUpUI()
    }

    required init?(coder: NSCoder) {

        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - CONFIGURAR INTERFAZ

    private func setUpUI() {

        let cardTypeStack = UIStackView(
            arrangedSubviews: [
                checkboxImage,
                cardIcon,
                cardTypeLabel
            ]
        )

        cardTypeStack.axis = .horizontal
        cardTypeStack.spacing = 8
        cardTypeStack.alignment = .center
        cardTypeStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(cardTypeStack)

        NSLayoutConstraint.activate([

            cardTypeStack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 25
            ),

            cardTypeStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -16
            ),

            cardTypeStack.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 5
            ),

            cardTypeStack.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -5
            )
        ])

        isAccessibilityElement = true
    }

    // MARK: - CONFIGURAR MÉTODO DE PAGO

    func configure(
        with method: PaymentMethod,
        isSelected: Bool
    ) {

        switch method {

        case .creditCard:
            cardTypeLabel.text = "Crédito"

        case .debitCard:
            cardTypeLabel.text = "Débito"

        case .cash:
            cardTypeLabel.text = "Efectivo"
        }

        checkboxImage.image = UIImage(
            systemName: isSelected
                ? "record.circle"
                : "circle"
        )

        accessibilityLabel = cardTypeLabel.text

        accessibilityTraits = isSelected
            ? [.button, .selected]
            : [.button]
    }

    // MARK: - REUTILIZACIÓN

    override func prepareForReuse() {

        super.prepareForReuse()

        cardTypeLabel.text = nil

        checkboxImage.image = UIImage(
            systemName: "circle"
        )

        accessibilityLabel = nil
        accessibilityTraits = .button
    }
}

// MARK: - SELECTOR PRINCIPAL DE PAGO

@MainActor
final class PaymentOptionCollectionViewCell:
    UICollectionViewCell {

    static let identifier =
        "PaymentOptionCollectionViewCell"

    var onOptionSelected: ((Bool) -> Void)?

    private let primaryColor = UIColor(
        red: 0,
        green: 0.1063,
        blue: 0.2393,
        alpha: 1
    )

    private let titleLabel: UILabel = {

        let label = UILabel()

        label.text = "MÉTODO DE PAGO"

        label.font = UIFont(
            name: "Inter-Regular",
            size: 13
        ) ?? .systemFont(ofSize: 13)

        label.textColor = .secondaryLabel

        return label
    }()

    private let cardButton = UIButton()

    private let cashButton = UIButton()

    override init(frame: CGRect) {

        super.init(frame: frame)

        setUpButtons()

        setUpUI()

        configure(isCashSelected: false)
    }

    required init?(coder: NSCoder) {

        fatalError(
            "init(coder:) has not been implemented"
        )
    }

    // MARK: - CONFIGURAR BOTONES

    private func setUpButtons() {

        cardButton.addTarget(
            self,
            action: #selector(cardButtonTapped),
            for: .touchUpInside
        )

        cashButton.addTarget(
            self,
            action: #selector(cashButtonTapped),
            for: .touchUpInside
        )
    }

    // MARK: - CONFIGURAR INTERFAZ

    private func setUpUI() {

        let buttonsStack = UIStackView(
            arrangedSubviews: [
                cardButton,
                cashButton
            ]
        )

        buttonsStack.axis = .horizontal

        buttonsStack.spacing = 12

        buttonsStack.distribution = .fillEqually

        let globalStack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                buttonsStack
            ]
        )

        globalStack.axis = .vertical

        globalStack.spacing = 8

        globalStack.translatesAutoresizingMaskIntoConstraints =
            false

        contentView.addSubview(globalStack)

        NSLayoutConstraint.activate([

            globalStack.topAnchor.constraint(
                equalTo: contentView.topAnchor
            ),

            globalStack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor
            ),

            globalStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor
            ),

            globalStack.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor
            ),

            buttonsStack.heightAnchor.constraint(
                equalToConstant: 52
            )
        ])
    }

    // MARK: - APARIENCIA DE LOS BOTONES

    private func makeConfiguration(
        title: String,
        image: String,
        isSelected: Bool
    ) -> UIButton.Configuration {

        var configuration =
            UIButton.Configuration.plain()

        configuration.title = title

        configuration.image = UIImage(
            systemName: image
        )

        configuration.imagePlacement = .leading

        configuration.imagePadding = 8

        configuration.baseForegroundColor =
            isSelected ? .white : primaryColor

        configuration.background.backgroundColor =
            isSelected
                ? primaryColor
                : .systemBackground

        configuration.background.cornerRadius = 8

        configuration.background.strokeColor =
            primaryColor

        configuration.background.strokeWidth = 1

        return configuration
    }

    // MARK: - CONFIGURAR SELECCIÓN

    func configure(isCashSelected: Bool) {

        cardButton.configuration =
            makeConfiguration(
                title: "Tarjeta",
                image: "creditcard",
                isSelected: !isCashSelected
            )

        cashButton.configuration =
            makeConfiguration(
                title: "Efectivo",
                image: "banknote",
                isSelected: isCashSelected
            )

        cardButton.accessibilityTraits =
            isCashSelected
                ? [.button]
                : [.button, .selected]

        cashButton.accessibilityTraits =
            isCashSelected
                ? [.button, .selected]
                : [.button]
    }

    // MARK: - ACCIONES

    @objc private func cardButtonTapped() {

        onOptionSelected?(false)
    }

    @objc private func cashButtonTapped() {

        onOptionSelected?(true)
    }

    // MARK: - REUTILIZACIÓN

    override func prepareForReuse() {

        super.prepareForReuse()

        onOptionSelected = nil

        configure(isCashSelected: false)
    }
}
