//
//  HeaderCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 16/7/26.
//

import UIKit

class HeaderCollectionViewCell: UICollectionViewCell {

    static let identifier = "HeaderCollectionReusableView"

    var onHistoryTapped: (() -> Void)?

    private let headerLabel: UILabel = {

        let label = UILabel()

        label.numberOfLines = 0

        label.font = UIFont(
            name: "Inter-Regular",
            size: 13
        ) ?? .systemFont(ofSize: 13)

        label.textColor = UIColor(
            red: 0.3645,
            green: 0.3682,
            blue: 0.3890,
            alpha: 1
        )

        label.translatesAutoresizingMaskIntoConstraints = false

        return label
    }()

    private let historyBtn = UIButton(type: .system)

    override init(frame: CGRect) {

        super.init(frame: frame)

        setUpBtn()

        setUpUI()
    }

    required init?(coder: NSCoder) {

        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - CONFIGURAR BOTÓN

    private func setUpBtn() {

        historyBtn.setTitle(
            "Ver historial",
            for: .normal
        )

        historyBtn.setTitleColor(
            UIColor(
                red: 0,
                green: 0.137,
                blue: 0.295,
                alpha: 1
            ),
            for: .normal
        )

        historyBtn.titleLabel?.font = UIFont(
            name: "Inter-Regular",
            size: 12
        ) ?? .systemFont(ofSize: 12)

        historyBtn.translatesAutoresizingMaskIntoConstraints = false

        historyBtn.setContentHuggingPriority(
            .required,
            for: .horizontal
        )

        historyBtn.setContentCompressionResistancePriority(
            .required,
            for: .horizontal
        )

        historyBtn.addTarget(
            self,
            action: #selector(dipTapSeeHistoryTapped),
            for: .touchUpInside
        )
    }

    // MARK: - CONFIGURAR INTERFAZ

    private func setUpUI() {

        let headerStack = UIStackView(
            arrangedSubviews: [
                headerLabel,
                historyBtn
            ]
        )

        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.distribution = .fill
        headerStack.spacing = 8

        headerStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(headerStack)

        NSLayoutConstraint.activate([

            headerStack.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 8
            ),

            headerStack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 2
            ),

            headerStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -2
            ),

            headerStack.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -8
            )
        ])
    }

    // MARK: - CONFIGURAR ENCABEZADO

    func configure(
        with title: String,
        showsHistory: Bool = true
    ) {

        headerLabel.text = title

        historyBtn.isHidden = !showsHistory
    }

    // MARK: - VER HISTORIAL

    @objc private func dipTapSeeHistoryTapped() {

        onHistoryTapped?()
    }

    // MARK: - REUTILIZACIÓN

    override func prepareForReuse() {

        super.prepareForReuse()

        headerLabel.text = nil

        historyBtn.isHidden = true

        onHistoryTapped = nil
    }
}

