//
//  PaymentButtonsCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 2/7/26.
//

import UIKit

@MainActor
protocol PaymentButtonsCollectionViewCellDelegate: AnyObject {
    func onVirtualPaymentPressed()
    func onPhysicalPaymentPressed()
}

class PaymentButtonsCollectionViewCell:
    UICollectionViewCell {

    static let identifier =
        "PaymentButtonsCollectionViewCell"

    weak var delegate:
        PaymentButtonsCollectionViewCellDelegate?

    let virtualPayBtn = UIButton()

    let physicalPayBtn = UIButton()

    private var allowsCashPayment = false

    private var showsCardPayment = false

    private let primaryColor = UIColor(
        red: 0,
        green: 0.1063,
        blue: 0.2393,
        alpha: 1
    )

    private let poweredLabel: UILabel = {

        let label = UILabel()

        label.text = "Powered by"

        label.font = UIFont(
            name: "Inter-Regular",
            size: 11
        ) ?? .systemFont(ofSize: 11)

        label.textColor = .secondaryLabel

        return label
    }()

    private let nuveiLogo: UIImageView = {

        let image = UIImageView()

        image.image = UIImage(
            named: "nuveiLogo"
        )

        image.contentMode = .scaleAspectFit

        image.translatesAutoresizingMaskIntoConstraints =
            false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(
                equalToConstant: 39
            ),

            image.heightAnchor.constraint(
                equalToConstant: 13
            )
        ])

        return image
    }()

    private lazy var footerStack: UIStackView = {

        let nuveiStack = UIStackView(
            arrangedSubviews: [
                poweredLabel,
                nuveiLogo
            ]
        )

        nuveiStack.axis = .horizontal

        nuveiStack.spacing = 5

        nuveiStack.alignment = .center

        let stack = UIStackView(
            arrangedSubviews: [
                nuveiStack
            ]
        )

        stack.axis = .vertical

        stack.alignment = .center

        return stack
    }()

    override init(frame: CGRect) {

        super.init(frame: frame)

        setUpButtons()

        setUpUI()

        configure(
            allowsCashPayment: false,
            showsCardPayment: true,
            hasSelectedCard: false
        )
    }

    required init?(coder: NSCoder) {

        fatalError(
            "init(coder:) has not been implemented"
        )
    }

    // MARK: - CONFIGURAR BOTONES

    private func setUpButtons() {

        var cardConfiguration =
            UIButton.Configuration.filled()

        cardConfiguration.title =
            "Pagar con tarjeta"

        cardConfiguration.image =
            UIImage(systemName: "creditcard")

        cardConfiguration.imagePlacement =
            .trailing

        cardConfiguration.imagePadding = 12

        cardConfiguration.cornerStyle = .medium

        cardConfiguration.baseBackgroundColor =
            primaryColor

        cardConfiguration.baseForegroundColor =
            .white

        virtualPayBtn.configuration =
            cardConfiguration

        virtualPayBtn.addTarget(
            self,
            action: #selector(
                dipTapVirtualPaymentBtn
            ),
            for: .touchUpInside
        )

        var cashConfiguration =
            UIButton.Configuration.filled()

        cashConfiguration.title =
            "Pagar en efectivo"

        cashConfiguration.image =
            UIImage(named: "cash") ??
            UIImage(systemName: "banknote")

        cashConfiguration.imagePlacement =
            .trailing

        cashConfiguration.imagePadding = 12

        cashConfiguration.cornerStyle = .medium

        cashConfiguration.baseBackgroundColor =
            primaryColor

        cashConfiguration.baseForegroundColor =
            .white

        physicalPayBtn.configuration =
            cashConfiguration

        physicalPayBtn.addTarget(
            self,
            action: #selector(
                dipTapPhysicalPaymentBtn
            ),
            for: .touchUpInside
        )

        virtualPayBtn.translatesAutoresizingMaskIntoConstraints =
            false

        physicalPayBtn.translatesAutoresizingMaskIntoConstraints =
            false

        let cardHeight =
            virtualPayBtn.heightAnchor.constraint(
                equalToConstant: 52
            )

        let cashHeight =
            physicalPayBtn.heightAnchor.constraint(
                equalToConstant: 52
            )

        // Evitar conflictos al ocultar botones
        // dentro del UIStackView.

        cardHeight.priority =
            UILayoutPriority(999)

        cashHeight.priority =
            UILayoutPriority(999)

        NSLayoutConstraint.activate([

            cardHeight,

            cashHeight
        ])
    }

    // MARK: - CONFIGURAR INTERFAZ

    private func setUpUI() {

        let globalStack = UIStackView(
            arrangedSubviews: [

                virtualPayBtn,

                physicalPayBtn,

                footerStack
            ]
        )

        globalStack.axis = .vertical

        globalStack.spacing = 12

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
                equalTo: contentView.bottomAnchor,
                constant: -16
            )
        ])
    }

    // MARK: - CONFIGURAR ACCIONES DISPONIBLES

    func configure(
        allowsCashPayment: Bool,
        showsCardPayment: Bool,
        hasSelectedCard: Bool,
        isProcessingPayment: Bool = false
    ) {

        self.allowsCashPayment =
            allowsCashPayment

        self.showsCardPayment =
            showsCardPayment

        // Mostrar exclusivamente el botón
        // correspondiente al método seleccionado.

        virtualPayBtn.isHidden =
            !showsCardPayment

        physicalPayBtn.isHidden =
            !allowsCashPayment

        // Nuvei solamente corresponde
        // a los pagos electrónicos.

        footerStack.isHidden =
            !showsCardPayment

        // Habilitar o deshabilitar acciones.

        virtualPayBtn.isEnabled =
            showsCardPayment &&
            hasSelectedCard &&
            !isProcessingPayment

        physicalPayBtn.isEnabled =
            allowsCashPayment &&
            !isProcessingPayment

        // Indicador de procesamiento.

        if var configuration =
            physicalPayBtn.configuration {

            configuration.showsActivityIndicator =
                isProcessingPayment &&
                allowsCashPayment

            configuration.title =
                isProcessingPayment &&
                allowsCashPayment

                ? "Registrando pago..."

                : "Pagar en efectivo"

            physicalPayBtn.configuration =
                configuration
        }
    }

    // MARK: - PAGO CON TARJETA

    @objc private func dipTapVirtualPaymentBtn() {

        guard showsCardPayment,

              !virtualPayBtn.isHidden,

              virtualPayBtn.isEnabled else {

            return
        }

        delegate?.onVirtualPaymentPressed()
    }

    // MARK: - PAGO EN EFECTIVO

    @objc private func dipTapPhysicalPaymentBtn() {

        guard allowsCashPayment,

              !physicalPayBtn.isHidden,

              physicalPayBtn.isEnabled else {

            return
        }

        delegate?.onPhysicalPaymentPressed()
    }

    // MARK: - REUTILIZACIÓN

    override func prepareForReuse() {

        super.prepareForReuse()

        delegate = nil

        configure(
            allowsCashPayment: false,
            showsCardPayment: true,
            hasSelectedCard: false,
            isProcessingPayment: false
        )
    }
}
