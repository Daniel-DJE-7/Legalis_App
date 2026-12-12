//
//  PaymentHeaderMethodCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 1/7/26.
//

import UIKit

class PaymentHeaderMethodCollectionViewCell: UICollectionViewCell {

    static let identifier = "PaymentMethodCollectionViewCell"

    private let appointmentLabel: UILabel = {

        let label = UILabel()

        label.text = "Cita"
        label.textAlignment = .center
        label.font = UIFont(
            name: "Inter-Regular_Bold",
            size: 34
        ) ?? .systemFont(ofSize: 34, weight: .bold)

        label.textColor = UIColor(
            red: 0,
            green: 0.0526,
            blue: 0.1398,
            alpha: 1
        )

        return label

    }()

    private let codeLabel: UILabel = {

        let label = UILabel()

        label.numberOfLines = 0
        label.textAlignment = .center

        label.font = UIFont(
            name: "Inter-Regular",
            size: 17
        ) ?? .systemFont(ofSize: 17)

        label.textColor = .secondaryLabel

        return label

    }()

    private let totalPriceLabel: UILabel = {

        let label = UILabel()

        label.text = "Precio Total"
        label.numberOfLines = 0
        label.textAlignment = .center

        label.font = UIFont(
            name: "Inter-Regular_SemiBold",
            size: 24
        ) ?? .systemFont(ofSize: 24, weight: .semibold)

        label.textColor = UIColor(
            red: 0,
            green: 0.0526,
            blue: 0.1398,
            alpha: 1
        )

        return label

    }()

    private let priceLabel: UILabel = {

        let label = UILabel()

        label.numberOfLines = 0
        label.textAlignment = .center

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

        let headerStack = UIStackView(
            arrangedSubviews: [
                appointmentLabel,
                codeLabel
            ]
        )

        headerStack.axis = .vertical
        headerStack.spacing = 5

        let priceStack = UIStackView(
            arrangedSubviews: [
                totalPriceLabel,
                priceLabel
            ]
        )

        priceStack.axis = .vertical
        priceStack.spacing = 5

        let globalStack = UIStackView(
            arrangedSubviews: [
                headerStack,
                priceStack
            ]
        )

        globalStack.axis = .vertical
        globalStack.spacing = 16
        globalStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(globalStack)

        NSLayoutConstraint.activate([

            globalStack.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 20
            ),

            globalStack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 16
            ),

            globalStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -16
            ),

            globalStack.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -20
            )
        ])
    }

  // MARK: - CONFIGURAR CONTRATACIÓN TEMPORAL

  func configure(with appointment: AppointmentDraftModel) {

      let modality: String

      switch appointment.modality {

      case "VIRTUAL":

          modality = "Virtual"

      case "IN_PERSON":

          modality = "Presencial"

      default:

          modality = "No especificada"
      }

      codeLabel.text = modality

      let formatter = NumberFormatter()

      formatter.numberStyle = .decimal

      formatter.locale = Locale(identifier: "es_CO")

      formatter.maximumFractionDigits = 0

      let price = formatter.string(
          from: NSNumber(value: appointment.price)
      ) ?? "\(appointment.price)"

      priceLabel.text = "$\(price) COP"
  }

    // MARK: - REUTILIZACIÓN

    override func prepareForReuse() {

        super.prepareForReuse()

        codeLabel.text = nil
        priceLabel.text = nil
    }
}
