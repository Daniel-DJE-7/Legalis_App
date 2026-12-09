//
//  ListeLawyersAppointmentsCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 16/7/26.
//

import UIKit


enum LawyerAppointmentAction: Equatable {

    case confirm
    case confirmCash(paymentId: Int)
    case cancel
    case conclude
}

@MainActor
protocol LawyerAppointmentCellDelegate: AnyObject {

    func lawyerAppointmentCell(
        _ cell: ListLawyersAppointmentsCollectionViewCell,
        didSelect action: LawyerAppointmentAction,
        appointmentId: Int
    )
}

// MARK: - REGLAS DE LAS ACCIONES

enum LawyerAppointmentActions {

    static func available(
        for appointment: AppointmentResponseModel,
        now: Date = Date()
    ) -> [LawyerAppointmentAction] {

        let status = appointment.appointmentStatus

        guard status == "PENDING" ||
              status == "CONFIRMED" else {
            return []
        }

        let approvedPayments = appointment.payments.filter {
            $0.paymentStatus == PaymentStatus.approved.rawValue
        }

        let approvedAmount = approvedPayments.reduce(0.0) {
            $0 + $1.amount
        }

        let price = Double(appointment.price)

        let isFullyPaid = price > 0 &&
            approvedAmount >= price

        let hasElectronicPaymentInProgress =
            appointment.payments.contains {
                $0.paymentStatus == PaymentStatus.pending.rawValue ||
                $0.paymentStatus == PaymentStatus.processing.rawValue
            }

        let hasPendingPayment = hasElectronicPaymentInProgress ||
            appointment.payments.contains {
                $0.paymentStatus == PaymentStatus.pendingInPerson.rawValue
            }

        let hasInvalidCashPayment = appointment.payments.contains {
            $0.paymentStatus == PaymentStatus.pendingInPerson.rawValue &&
            $0.paymentMethod != PaymentMethod.cash.rawValue
        }

        let pendingCashPayment = appointment.payments.first {
            $0.paymentMethod == PaymentMethod.cash.rawValue &&
            $0.paymentStatus == PaymentStatus.pendingInPerson.rawValue
        }

        let validCashPayment =
            appointment.modality == "IN_PERSON" &&
            price > 0 &&
            pendingCashPayment != nil &&
            (pendingCashPayment?.amount ?? 0) > 0 &&
            approvedAmount + (pendingCashPayment?.amount ?? 0) == price

        var actions: [LawyerAppointmentAction] = []

        // Confirmar una cita pendiente que todavía no comienza.

        if status == "PENDING",
           appointment.startTime > now,
           isFullyPaid || validCashPayment {

            actions.append(.confirm)
        }

        // Confirmar recepción del efectivo.

        if status == "CONFIRMED",
           !isFullyPaid,
           validCashPayment,
           let payment = pendingCashPayment {

            actions.append(
                .confirmCash(paymentId: payment.idPayment)
            )
        }

        // Cancelar únicamente cuando no existen pagos
        // aprobados, pendientes electrónicos o en proceso.

        if approvedPayments.isEmpty,
           !hasElectronicPaymentInProgress,
           !hasInvalidCashPayment {

            actions.append(.cancel)
        }

        // Finalizar únicamente después de terminar el horario
        // y cuando no existen saldos o pagos pendientes.

        if status == "CONFIRMED",
           appointment.finalHour <= now,
           isFullyPaid,
           !hasPendingPayment {

            actions.append(.conclude)
        }

        return actions
    }
}


class ListLawyersAppointmentsCollectionViewCell: UICollectionViewCell {

    static let identifier = "ListeLawyersAppointmentsCollectionViewCell"

    private var currentAppointment: AppointmentResponseModel?

    weak var delegate: LawyerAppointmentCellDelegate?

    private var isReadOnly = true

    private var actionsEnabled = true

    private var currentActions: [LawyerAppointmentAction] = []

    private var buttonsStack: UIStackView?

  
    private let userImage: UIImageView = {

        let image = UIImageView()

        image.image = UIImage(systemName: "person.crop.circle.fill")

        image.tintColor = .systemGray3

        image.contentMode = .scaleAspectFill

        image.clipsToBounds = true

        image.layer.cornerRadius = 30

        image.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(equalToConstant: 60),

            image.heightAnchor.constraint(equalToConstant: 60)
        ])

        return image
    }()

    private let userNameLabel = UILabel()

    private let modalityLabel = UILabel()

    private let dateLabel = UILabel()

    private let timeLabel = UILabel()

    private let priceLabel = UILabel()

    private let statusLabel = UILabel()

    private let paymentStatusLabel = UILabel()

    private let iconCalendar: UIImageView = {

        let image = UIImageView(
            image: UIImage(named: "calendarGray")
        )

        image.contentMode = .scaleAspectFit

        image.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(equalToConstant: 14),

            image.heightAnchor.constraint(equalToConstant: 15)
        ])

        return image
    }()

    private let iconClock: UIImageView = {

        let image = UIImageView(
            image: UIImage(systemName: "clock")
        )

        image.tintColor = .secondaryLabel

        image.contentMode = .scaleAspectFit

        image.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            image.widthAnchor.constraint(equalToConstant: 15),

            image.heightAnchor.constraint(equalToConstant: 15)
        ])

        return image
    }()

    lazy var menuBtn = UIButton(type: .system)

    lazy var loginMeetBtn = UIButton(type: .system)

    override init(frame: CGRect) {

        super.init(frame: frame)

        configureLabels()

        configureButtons()

        setUpUI()
    }

    required init?(coder: NSCoder) {

        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - CONFIGURAR LABELS

    private func configureLabels() {

        userNameLabel.font = UIFont(
            name: "Inter-Regular_SemiBold",
            size: 17
        ) ?? .systemFont(ofSize: 17, weight: .semibold)

        userNameLabel.textColor = .label

        modalityLabel.font = UIFont(
            name: "Inter-Regular",
            size: 12
        ) ?? .systemFont(ofSize: 12)

        modalityLabel.textColor = .secondaryLabel

        dateLabel.font = UIFont(
            name: "Inter-Regular",
            size: 17
        ) ?? .systemFont(ofSize: 17)

        timeLabel.font = dateLabel.font

        priceLabel.font = UIFont(
            name: "Inter-Regular_SemiBold",
            size: 14
        ) ?? .systemFont(ofSize: 14, weight: .semibold)

        statusLabel.font = .systemFont(
            ofSize: 13,
            weight: .medium
        )

        paymentStatusLabel.font = statusLabel.font

        [
            userNameLabel,
            modalityLabel,
            dateLabel,
            timeLabel,
            priceLabel,
            statusLabel,
            paymentStatusLabel

        ].forEach {

            $0.numberOfLines = 0
        }
    }

    // MARK: - CONFIGURAR BOTONES

    private func configureButtons() {

        loginMeetBtn.setTitle(
            "Unirse a Sesión",
            for: .normal
        )

        loginMeetBtn.backgroundColor = UIColor(
            red: 0,
            green: 0.137,
            blue: 0.295,
            alpha: 1
        )

        loginMeetBtn.setTitleColor(
            .white,
            for: .normal
        )

        loginMeetBtn.layer.cornerRadius = 8

        loginMeetBtn.isHidden = true

        loginMeetBtn.addTarget(
            self,
            action: #selector(dipTapLoginVideoConference),
            for: .touchUpInside
        )

        menuBtn.setImage(
            UIImage(systemName: "ellipsis"),
            for: .normal
        )

        menuBtn.tintColor = UIColor(
            red: 0,
            green: 0.14,
            blue: 0.29,
            alpha: 1
        )

        menuBtn.layer.cornerRadius = 8

        menuBtn.layer.borderWidth = 1

        menuBtn.layer.borderColor =
            UIColor.systemGray4.cgColor

        menuBtn.translatesAutoresizingMaskIntoConstraints = false


        let menuWidth = menuBtn.widthAnchor.constraint(
            equalToConstant: 42
        )

        menuWidth.priority = .defaultHigh
        menuWidth.isActive = true

        menuBtn.heightAnchor.constraint(
            equalToConstant: 32
        ).isActive = true

        menuBtn.accessibilityLabel = "Acciones de la cita"

        menuBtn.showsMenuAsPrimaryAction = true

        menuBtn.isHidden = true
        menuBtn.isEnabled = false

    }

    // MARK: - CONFIGURAR INTERFAZ

    private func setUpUI() {

        let nameStack = UIStackView(
            arrangedSubviews: [
                userNameLabel,
                modalityLabel
            ]
        )

        nameStack.axis = .vertical

        nameStack.spacing = 4

        nameStack.alignment = .leading

        let profileStack = UIStackView(
            arrangedSubviews: [
                userImage,
                nameStack
            ]
        )

        profileStack.axis = .horizontal

        profileStack.alignment = .center

        profileStack.spacing = 16

        let dateStack = UIStackView(
            arrangedSubviews: [
                iconCalendar,
                dateLabel
            ]
        )

        dateStack.axis = .horizontal

        dateStack.spacing = 6

        dateStack.alignment = .center

        let timeStack = UIStackView(
            arrangedSubviews: [
                iconClock,
                timeLabel
            ]
        )

        timeStack.axis = .horizontal

        timeStack.spacing = 6

        timeStack.alignment = .center

        let dateTimeStack = UIStackView(
            arrangedSubviews: [
                dateStack,
                timeStack
            ]
        )

        dateTimeStack.axis = .horizontal

        dateTimeStack.spacing = 12

        dateTimeStack.alignment = .center

        let informationStack = UIStackView(
            arrangedSubviews: [
                priceLabel,
                statusLabel,
                paymentStatusLabel
            ]
        )

        informationStack.axis = .vertical

        informationStack.spacing = 6

        let buttonsStack = UIStackView(
            arrangedSubviews: [
                loginMeetBtn,
                UIView(),
                menuBtn
            ]
        )

        buttonsStack.axis = .horizontal

        buttonsStack.spacing = 8

        buttonsStack.alignment = .center
        self.buttonsStack = buttonsStack

        let globalStack = UIStackView(
            arrangedSubviews: [
                profileStack,
                dateTimeStack,
                informationStack,
                buttonsStack
            ]
        )

        globalStack.axis = .vertical

        globalStack.alignment = .fill

        globalStack.spacing = 12

        globalStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(globalStack)

        NSLayoutConstraint.activate([

            globalStack.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 16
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
                constant: -16
            )
        ])
    }

    // MARK: - CONFIGURAR CITA


  func configure(
      with appointment: AppointmentResponseModel,
      isReadOnly: Bool = true,
      actionsEnabled: Bool = true
  ) {

      currentAppointment = appointment
      self.isReadOnly = isReadOnly
      self.actionsEnabled = actionsEnabled

      currentActions = []
      menuBtn.menu = nil


        // Mostrar al CLIENTE, no al abogado.

        userNameLabel.text =
            appointment.client?.user.name ?? "Cliente"

        switch appointment.modality {

        case "VIRTUAL":

            modalityLabel.text = "Modalidad: Virtual"

        case "IN_PERSON":

            modalityLabel.text = "Modalidad: Presencial"

        default:

            modalityLabel.text = "Modalidad no especificada"
        }

        // MARK: - FECHA Y HORARIO

        let formatter = DateFormatter()

        formatter.locale = Locale(identifier: "es_CO")

        formatter.timeZone = TimeZone(
            identifier: "America/Bogota"
        )

        formatter.dateFormat = "dd/MM/yy"

        dateLabel.text = formatter.string(
            from: appointment.startTime
        )

        formatter.dateFormat = "HH:mm"

        let start = formatter.string(
            from: appointment.startTime
        )

        let end = formatter.string(
            from: appointment.finalHour
        )

        timeLabel.text = "\(start) - \(end)"

        // MARK: - PRECIO

        let priceFormatter = NumberFormatter()

        priceFormatter.numberStyle = .decimal

        priceFormatter.locale = Locale(identifier: "es_CO")

        priceFormatter.maximumFractionDigits = 0

        let price = priceFormatter.string(
            from: NSNumber(value: appointment.price)
        ) ?? "\(appointment.price)"

        let duration = appointment.durationHours == 1
            ? "1 hora"
            : "\(appointment.durationHours) horas"

        priceLabel.text = "$\(price) COP · \(duration)"

        // MARK: - ESTADO DE LA CITA

        switch appointment.appointmentStatus {

        case "PENDING":

            statusLabel.text = "Cita pendiente"

            statusLabel.textColor = .systemOrange

        case "CONFIRMED":

            statusLabel.text = "Cita confirmada"

            statusLabel.textColor = .systemGreen

        case "CONCLUDED":

            statusLabel.text = "Cita finalizada"

            statusLabel.textColor = .secondaryLabel

        case "CANCELLED":

            statusLabel.text = "Cita cancelada"

            statusLabel.textColor = .systemRed

        default:

            statusLabel.text = "Estado no disponible"

            statusLabel.textColor = .secondaryLabel
        }

      configurePaymentStatus(with: appointment)
      refreshAppointmentActions()
      updateConferenceButton()
    }

    // MARK: - ESTADO DEL PAGO

    private func configurePaymentStatus(
        with appointment: AppointmentResponseModel
    ) {

        let approvedAmount = appointment.payments
            .filter {

                $0.paymentStatus == "pago aprobado"
            }
            .reduce(0.0) {

                $0 + Double($1.amount)
            }

        let statuses = appointment.payments.map {

            $0.paymentStatus
        }

        if appointment.appointmentStatus == "CANCELLED",
           approvedAmount == 0,
           statuses.contains("pago cancelado") {

            paymentStatusLabel.text = "Pago cancelado"

            paymentStatusLabel.textColor = .secondaryLabel

        } else if approvedAmount >= Double(appointment.price),
                  appointment.price > 0 {

            paymentStatusLabel.text = "Pago aprobado"

            paymentStatusLabel.textColor = .systemGreen

        } else if statuses.contains("pendiente de pago presencial") {

            paymentStatusLabel.text = "Pendiente de pago presencial"

            paymentStatusLabel.textColor = .systemOrange

        } else if statuses.contains("procesando pago") {

            paymentStatusLabel.text = "Procesando pago"

            paymentStatusLabel.textColor = .systemOrange

        } else if statuses.contains("pago pendiente") {

            paymentStatusLabel.text = "Pago pendiente"

            paymentStatusLabel.textColor = .systemOrange

        } else if approvedAmount > 0 {

            paymentStatusLabel.text = "Pago parcial"

            paymentStatusLabel.textColor = .systemOrange

        } else if statuses.contains("pago rechazado") {

            paymentStatusLabel.text = "Pago rechazado"

            paymentStatusLabel.textColor = .systemRed

        } else if statuses.contains("pago reembolsado") {

            paymentStatusLabel.text = "Pago reembolsado"

            paymentStatusLabel.textColor = .secondaryLabel

        } else {

            paymentStatusLabel.text = "Pendiente de pago"

            paymentStatusLabel.textColor = .systemOrange
        }
    }
  
  
  // MARK: - ACCIONES DEL ABOGADO

  func refreshAppointmentActions() {

      guard !isReadOnly,
            let appointment = currentAppointment else {

          currentActions = []
          menuBtn.menu = nil
          menuBtn.isHidden = true
          menuBtn.isEnabled = false

          updateButtonsVisibility()
          return
      }

      let actions = LawyerAppointmentActions.available(
          for: appointment
      )

      if actions != currentActions ||
          (menuBtn.menu == nil && !actions.isEmpty) {

          currentActions = actions

          let menuActions = actions.map {
              makeMenuAction(
                  $0,
                  appointmentId: appointment.idAppointment
              )
          }

          menuBtn.menu = menuActions.isEmpty
              ? nil
              : UIMenu(
                  title: "Acciones de la cita",
                  children: menuActions
              )
      }

      menuBtn.isHidden = actions.isEmpty

      menuBtn.isEnabled =
          actionsEnabled && !actions.isEmpty

      updateButtonsVisibility()
  }

  private func makeMenuAction(
      _ action: LawyerAppointmentAction,
      appointmentId: Int
  ) -> UIAction {

      let title: String
      let imageName: String
      let attributes: UIMenuElement.Attributes

      switch action {

      case .confirm:

          title = "Confirmar cita"
          imageName = "checkmark.circle"
          attributes = []

      case .confirmCash:

          title = "Confirmar recepción de efectivo"
          imageName = "banknote"
          attributes = []

      case .cancel:

          title = "Cancelar cita"
          imageName = "xmark.circle"
          attributes = .destructive

      case .conclude:

          title = "Finalizar cita"
          imageName = "checkmark.seal"
          attributes = []
      }

      return UIAction(
          title: title,
          image: UIImage(systemName: imageName),
          attributes: attributes
      ) { [weak self] _ in

          guard let self = self,
                !self.isReadOnly,
                self.actionsEnabled,
                let appointment = self.currentAppointment,
                appointment.idAppointment == appointmentId,
                LawyerAppointmentActions.available(
                  for: appointment
                ).contains(action) else {

              return
          }

          self.delegate?.lawyerAppointmentCell(
              self,
              didSelect: action,
              appointmentId: appointmentId
          )
      }
  }

  private func updateButtonsVisibility() {

      buttonsStack?.isHidden =
          loginMeetBtn.isHidden &&
          menuBtn.isHidden
  }


    // MARK: - VIDEOCONFERENCIA

  func updateConferenceButton() {

      guard !isReadOnly,
            let appointment = currentAppointment else {

          loginMeetBtn.isHidden = true
          loginMeetBtn.isEnabled = false

          updateButtonsVisibility()
          return
      }

      let now = Date()

      let availableFrom = appointment.startTime
          .addingTimeInterval(-3600)

      let canJoin =
          appointment.modality == "VIRTUAL" &&
          appointment.appointmentStatus == "CONFIRMED" &&
          now >= availableFrom &&
          now < appointment.finalHour

      loginMeetBtn.isHidden = !canJoin

      loginMeetBtn.isEnabled =
          actionsEnabled &&
          canJoin &&
          conferenceURL() != nil

      updateButtonsVisibility()
  }


    private func conferenceURL() -> URL? {

        guard let value = currentAppointment?.urlConference,

              let url = URL(string: value),

              url.scheme?.lowercased() == "https",

              url.host != nil else {

            return nil
        }

        return url
    }

    @objc private func dipTapLoginVideoConference() {

        updateConferenceButton()

        guard !loginMeetBtn.isHidden,

              loginMeetBtn.isEnabled,

              let url = conferenceURL() else {

            return
        }

        UIApplication.shared.open(url)
    }

    // MARK: - REUTILIZACIÓN

  override func prepareForReuse() {

      super.prepareForReuse()

      currentAppointment = nil
      delegate = nil

      isReadOnly = true
      actionsEnabled = true
      currentActions = []

      userNameLabel.text = nil
      modalityLabel.text = nil
      dateLabel.text = nil
      timeLabel.text = nil
      priceLabel.text = nil
      statusLabel.text = nil
      paymentStatusLabel.text = nil

      loginMeetBtn.isHidden = true
      loginMeetBtn.isEnabled = false

      menuBtn.menu = nil
      menuBtn.isHidden = true
      menuBtn.isEnabled = false

      updateButtonsVisibility()
  }

}
