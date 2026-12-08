//
//  ListOfAppointmentsCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 15/7/26.
//

import UIKit

enum AppointmentCellDisplayMode {
    case upcoming
    case history
}

protocol ListClientsAppointmentsCollectionViewCellDelegate: AnyObject {
    func didTapOnCancelAppointmentBtn(appointmentId: Int)
    func didTapOnRescheduleAppointmentBtn(appointmentId: Int)
    func didTapOnScheduleANewAppointmentBtn(appointmentId: Int)
}

class ListClientsAppointmentsCollectionViewCell: UICollectionViewCell {
    
  static let identifier = "ListOfAppointmentsCollectionViewCell"
  weak var delegate: ListClientsAppointmentsCollectionViewCellDelegate?
  
  private(set) var appointmentId: Int?
  
  private var currentAppointment: AppointmentResponseModel?
  private var displayMode: AppointmentCellDisplayMode = .upcoming

  private let priceLabel: UILabel = {
      let label = UILabel()
      label.font = UIFont(
          name: "Inter-Regular_SemiBold",
          size: 14
      ) ?? .systemFont(ofSize: 14, weight: .semibold)
      
    label.textColor = .label
      label.numberOfLines = 0

      return label
  }()

  private let statusLabel: UILabel = {

      let label = UILabel()

      label.font = .systemFont(
          ofSize: 13,
          weight: .medium
      )

      label.numberOfLines = 0

      return label
  }()

  private let paymentStatusLabel: UILabel = {

      let label = UILabel()

      label.font = .systemFont(
          ofSize: 13,
          weight: .medium
      )

      label.numberOfLines = 0

      return label
  }()
  
  private let userImage: UIImageView = {
    let img = UIImageView()
    img.image = UIImage(named: "f")
    img.contentMode = .scaleAspectFill
    img.clipsToBounds = true
    img.tintColor = #colorLiteral(red: 0.3645370603, green: 0.3682664633, blue: 0.3890590072, alpha: 1)
    img.widthAnchor.constraint(equalToConstant: 60).isActive = true
    img.heightAnchor.constraint(equalToConstant: 60).isActive = true
    img.layer.cornerRadius = 30
    img.translatesAutoresizingMaskIntoConstraints = false
    return img
  }()
  
  private let userNameLabel: UILabel = {
    let label = UILabel()
    label.text = "María Sanchez"
    label.numberOfLines = 0
    label.textColor = #colorLiteral(red: 0.1017038003, green: 0.1096047685, blue: 0.1221101061, alpha: 1)
    label.font = UIFont(name: "Inter-Regular_SemiBold", size: 17)
    label.translatesAutoresizingMaskIntoConstraints = false
    return label
  }()
  
  private let specialityLabel: UILabel = {
    let label = UILabel()
    label.text = "Especialista en"
    label.numberOfLines = 1
    label.font = UIFont(name: "Inter-Regular", size: 12)
    label.textColor = #colorLiteral(red: 0.5370872021, green: 0.5408190489, blue: 0.5616160631, alpha: 1)
    label.translatesAutoresizingMaskIntoConstraints = false
    return label
  }()
  
  private let lawCategoryLabel: UILabel = {
    let label = UILabel()
    label.text = "Derecho civil"
    label.numberOfLines = 1
    label.font = UIFont(name: "Inter-Regular", size: 12)
    label.textColor = #colorLiteral(red: 0.5370872021, green: 0.5408190489, blue: 0.5616160631, alpha: 1)
    label.translatesAutoresizingMaskIntoConstraints = false
    return label
  }()
  
  private let iconCalendar: UIImageView = {
    let img = UIImageView()
    img.image = UIImage(named: "calendarGray")
    img.contentMode = .scaleAspectFit
    img.tintColor = #colorLiteral(red: 0.9372549057, green: 0.3490196168, blue: 0.1921568662, alpha: 1)
    img.widthAnchor.constraint(equalToConstant: 13.5).isActive = true
    img.heightAnchor.constraint(equalToConstant: 15).isActive = true
    img.translatesAutoresizingMaskIntoConstraints = false
    return img
  }()
  
  private let iconClock: UIImageView = {
    let img = UIImageView()
    img.image = UIImage(systemName: "clock")
    img.contentMode = .scaleAspectFit
    img.tintColor = #colorLiteral(red: 0.3645370603, green: 0.3682664633, blue: 0.3890590072, alpha: 1)
    img.widthAnchor.constraint(equalToConstant: 15).isActive = true
    img.heightAnchor.constraint(equalToConstant: 15).isActive = true
    img.translatesAutoresizingMaskIntoConstraints = false
    return img
  }()
  
  lazy var menuBtn = UIButton(type: .system)
  
  lazy var loginMeetBtn = UIButton()
  
  private let dateLabel: UILabel = {
    let label = UILabel()
    label.text = "14/11/26"
    label.numberOfLines = 0
    label.textColor = #colorLiteral(red: 0.1017038003, green: 0.1096047685, blue: 0.1221101061, alpha: 1)
    label.font = UIFont(name: "Inter-Regular", size: 17)
    label.translatesAutoresizingMaskIntoConstraints = false
    return label
  }()
  
  private let timeLabel: UILabel = {
    let label = UILabel()
    label.text = "14:30 PM"
    label.numberOfLines = 0
    label.textColor = #colorLiteral(red: 0.1017038003, green: 0.1096047685, blue: 0.1221101061, alpha: 1)
    label.font = UIFont(name: "Inter-Regular", size: 17)
    label.translatesAutoresizingMaskIntoConstraints = false
    return label
  }()
  
  override init(frame: CGRect) {
    super.init(frame: frame)
    setUpBtn()
    configureActionOfMenuBtnOptions()
    setUpUI()
  }
  
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }
  
  private func setUpBtn() {
    Utilities.customButtonStyle(loginMeetBtn,
                                appearance: .plain(),
                                title: "Unirse a Sesión",
                                image: nil,
                                imagePlacement: nil,
                                imagePadding: nil,
                                cornerRadius: 8,
                                cornerStyle: nil,
                                backgroundColor: #colorLiteral(red: 0, green: 0.1370561421, blue: 0.2949633002, alpha: 1),
                                baseForeground: .white,
                                width: nil,
                                height: nil,
                                target: self,
                                action: #selector(dipTapLoginVideoConference))
    loginMeetBtn.isHidden = true
    loginMeetBtn.translatesAutoresizingMaskIntoConstraints = false
    
    Utilities.customButtonStyle(menuBtn,
                                appearance: .plain(),
                                title: nil,
                                image: UIImage(named: "menuPointIcon"),
                                imagePlacement: nil,
                                imagePadding: nil,
                                cornerRadius: 8,
                                cornerStyle: .capsule,
                                backgroundColor: nil,
                                baseForeground: nil,
                                width: 42,
                                height: 16,
                                target: self,
                                action: #selector(dipTapMenuTapped))
    menuBtn.layer.borderWidth = 1
    menuBtn.layer.borderColor = #colorLiteral(red: 0.7682896852, green: 0.7757481933, blue: 0.817332685, alpha: 1)
    menuBtn.translatesAutoresizingMaskIntoConstraints = false
    
  }
  
  func configureActionOfMenuBtnOptions() {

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

      let newAppointment = UIAction(
          title: "Agendar nueva cita",
          image: UIImage(
              systemName: "calendar.badge.plus"
          )
      ) { [weak self] _ in

          self?.dipTapScheduleAppointment()
      }

      switch displayMode {

      case .upcoming:

          let cancelAppointment = UIAction(
              title: "Cancelar cita",
              image: UIImage(systemName: "xmark"),
              attributes: .destructive
          ) { [weak self] _ in

              self?.didpTapAppoinmentCancelled()
          }

          let reschedule = UIAction(
              title: "Reagendar cita",
              image: UIImage(systemName: "calendar")
          ) { [weak self] _ in

              self?.dipTapRescheduleAppointment()
          }

          menuBtn.menu = UIMenu(
              children: [
                  reschedule,
                  newAppointment,
                  cancelAppointment
              ]
          )

      case .history:

          menuBtn.menu = UIMenu(
              children: [
                  newAppointment
              ]
          )
      }

      menuBtn.showsMenuAsPrimaryAction = true
  }
  
  private func setUpUI() {

      let specialityStack = UIStackView(
          arrangedSubviews: [
              specialityLabel,
              lawCategoryLabel
          ]
      )

      specialityStack.axis = .horizontal
      specialityStack.spacing = 4
      specialityStack.alignment = .center

      let nameSpecialityStack = UIStackView(
          arrangedSubviews: [
              userNameLabel,
              specialityStack
          ]
      )

      nameSpecialityStack.axis = .vertical
      nameSpecialityStack.alignment = .leading
      nameSpecialityStack.spacing = 4

      let profileStack = UIStackView(
          arrangedSubviews: [
              userImage,
              nameSpecialityStack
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
      informationStack.alignment = .fill

      let spacer = UIView()

      let buttonsStack = UIStackView(
          arrangedSubviews: [
              loginMeetBtn,
              spacer,
              menuBtn
          ]
      )

      buttonsStack.axis = .horizontal
      buttonsStack.spacing = 8
      buttonsStack.alignment = .center

      menuBtn.isHidden = false
      buttonsStack.isHidden = false

      // Se habilitarán cuando implementemos las acciones.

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

  func configure(with appointment: AppointmentResponseModel, displayMode: AppointmentCellDisplayMode = .upcoming) {

      self.displayMode = displayMode

      currentAppointment = appointment

      appointmentId = appointment.idAppointment

      configureActionOfMenuBtnOptions()

      // MARK: - INFORMACIÓN DEL ABOGADO

      userNameLabel.text = appointment.lawyer?.user.name ?? "Abogado"

      userImage.image = UIImage(named: "abog")

      // MARK: - MODALIDAD

      specialityLabel.text = "Modalidad:"

      switch appointment.modality {

      case "VIRTUAL":

          lawCategoryLabel.text = "Virtual"

      case "IN_PERSON":

          lawCategoryLabel.text = "Presencial"

      default:

          lawCategoryLabel.text = "No especificada"
      }

      // MARK: - FECHA

      let dateFormatter = DateFormatter()

      dateFormatter.locale = Locale(identifier: "es_CO")

      dateFormatter.timeZone = TimeZone(
          identifier: "America/Bogota"
      )

      dateFormatter.dateFormat = "dd/MM/yy"

      dateLabel.text = dateFormatter.string(
          from: appointment.startTime
      )

      // MARK: - HORARIO

      let timeFormatter = DateFormatter()

      timeFormatter.locale = Locale(identifier: "es_CO")

      timeFormatter.timeZone = TimeZone(
          identifier: "America/Bogota"
      )

      timeFormatter.dateFormat = "HH:mm"

      let startTime = timeFormatter.string(
          from: appointment.startTime
      )

      let finalTime = timeFormatter.string(
          from: appointment.finalHour
      )

      timeLabel.text = "\(startTime) - \(finalTime)"

      // MARK: - PRECIO

      let formatter = NumberFormatter()

      formatter.numberStyle = .decimal

      formatter.locale = Locale(identifier: "es_CO")

      formatter.maximumFractionDigits = 0

      let formattedPrice = formatter.string(
          from: NSNumber(value: appointment.price)
      ) ?? "\(appointment.price)"

      let duration = appointment.durationHours == 1
          ? "1 hora"
          : "\(appointment.durationHours) horas"

      priceLabel.text = "$\(formattedPrice) COP · \(duration)"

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
    
      updateConferenceButton()
  }
  
  // MARK: - ESTADO DEL PAGO
  private func configurePaymentStatus(with appointment: AppointmentResponseModel) {

      let approvedAmount = appointment.payments
          .filter {
              $0.paymentStatus == "pago aprobado"
          }
          .reduce(0.0) {
              $0 + Double($1.amount)
          }

      let paymentStatuses = appointment.payments.map {
          $0.paymentStatus
      }

      if appointment.appointmentStatus == "CANCELLED",
         approvedAmount == 0,
         paymentStatuses.contains("pago cancelado") {

          paymentStatusLabel.text = "Pago cancelado"

          paymentStatusLabel.textColor = .secondaryLabel

          return
      }
    
      if approvedAmount >= Double(appointment.price),
         appointment.price > 0 {

          paymentStatusLabel.text = "Pago aprobado"

          paymentStatusLabel.textColor = .systemGreen

      } else if paymentStatuses.contains(
          "pendiente de pago presencial"
      ) {

          paymentStatusLabel.text = "Pendiente de pago presencial"

          paymentStatusLabel.textColor = .systemOrange

      } else if paymentStatuses.contains(
          "procesando pago"
      ) {

          paymentStatusLabel.text = "Procesando pago"

          paymentStatusLabel.textColor = .systemOrange

      } else if paymentStatuses.contains(
          "pago pendiente"
      ) {

          paymentStatusLabel.text = "Pago pendiente"

          paymentStatusLabel.textColor = .systemOrange

      } else if approvedAmount > 0 {

          paymentStatusLabel.text = "Pago parcial"

          paymentStatusLabel.textColor = .systemOrange

      } else if paymentStatuses.contains(
          "pago rechazado"
      ) {

          paymentStatusLabel.text = "Pago rechazado"

          paymentStatusLabel.textColor = .systemRed

      } else if paymentStatuses.contains(
          "pago reembolsado"
      ) {

          paymentStatusLabel.text = "Pago reembolsado"

          paymentStatusLabel.textColor = .secondaryLabel

      } else {

          paymentStatusLabel.text = "Pendiente de pago"

          paymentStatusLabel.textColor = .systemOrange
      }
  }
  
  override func prepareForReuse() {
      super.prepareForReuse()

      appointmentId = nil

      delegate = nil

      currentAppointment = nil

      displayMode = .upcoming

      userNameLabel.text = nil

      lawCategoryLabel.text = nil

      dateLabel.text = nil

      timeLabel.text = nil

      priceLabel.text = nil

      statusLabel.text = nil

      paymentStatusLabel.text = nil

      loginMeetBtn.isHidden = true

      loginMeetBtn.isEnabled = false

      menuBtn.menu = nil
  }
  
  @objc func dipTapLoginVideoConference() {

      updateConferenceButton()

      guard !loginMeetBtn.isHidden,
            let appointment = currentAppointment,
            let url = conferenceURL(for: appointment) else {
          return
      }

      UIApplication.shared.open(url)
  }
  
  @objc func didpTapAppoinmentCancelled() {

      guard let appointmentId = appointmentId else {
          return
      }

      delegate?.didTapOnCancelAppointmentBtn(
        appointmentId: appointmentId
      )
  }

  @objc func dipTapRescheduleAppointment() {

      guard let appointmentId = appointmentId else {
          return
      }

      delegate?.didTapOnRescheduleAppointmentBtn(
          appointmentId: appointmentId
      )
  }

  @objc func dipTapScheduleAppointment() {

      guard let appointmentId = appointmentId else {
          return
      }

      delegate?.didTapOnScheduleANewAppointmentBtn(
          appointmentId: appointmentId
      )
  }
 
  
  @objc func dipTapMenuTapped() {
    
  }
  
  func updateConferenceButton() {

      guard displayMode == .upcoming,
            let appointment = currentAppointment else {

          loginMeetBtn.isHidden = true

          loginMeetBtn.isEnabled = false

          return
      }

      let now = Date()

      let availableFrom = appointment.startTime
          .addingTimeInterval(-3600)

      let isVirtual = appointment.modality == "VIRTUAL"

      let isConfirmed =
          appointment.appointmentStatus == "CONFIRMED"

      let isWithinTime =
          now >= availableFrom &&
          now < appointment.finalHour

      loginMeetBtn.isHidden = !(
          isVirtual &&
          isConfirmed &&
          isWithinTime
      )

      loginMeetBtn.isEnabled =
          !loginMeetBtn.isHidden &&
          conferenceURL(for: appointment) != nil
  }

  private func conferenceURL(
      for appointment: AppointmentResponseModel
  ) -> URL? {

      guard let value = appointment.urlConference,
            let url = URL(string: value),
            url.scheme?.lowercased() == "https",
            url.host != nil else {

          return nil
      }

      return url
  }
  
}
