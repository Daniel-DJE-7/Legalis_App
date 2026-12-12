
//
//  AppointmentScheduleCollectionViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 24/6/26.
//

import UIKit

enum SectionTypeAppointment: Int, CaseIterable {
    case calendar = 0
    case hours = 1
    case modality = 2
    case continueBtn = 3
}

class AppointmentScheduleCollectionViewController: CoreCollectionViewController {

    weak var coordinator: BookingCoordinator?

    var selectedDate: DateComponents?
    var lawyerId: Int = 0
  
    var appointmentToReschedule: AppointmentResponseModel?

    var onRescheduleSuccess: (() -> Void)?

    private var isRescheduling: Bool {
        appointmentToReschedule != nil
    }

    private var isCreatingAppointment = false
  
    private var selectedSlots: [LawyerAvailableSlotModel] = []
    private var selectedModality: AppointmentModality?

    private var displayedMonth = Date()

    private var dayStates: [String: CalendarDayState] = [:]

    private var availableSlots: [LawyerAvailableSlotModel] = []

    private var isLoadingAvailability = false
    private var isLoadingSchedules = false
    private var isLoadingHolidays = false

    private var lawyerSchedules: [LawyerScheduleModel] = []

    private var requestedAvailabilityDate: String?

    // MARK: - Festivos colombianos

    private var holidaysByMonth: [String: Set<String>] = [:]

    private var requestedHolidayMonth: String?

    private var holidaysTask: Task<Void, Never>?

    private let colombiaTimeZone = TimeZone(
        identifier: "America/Bogota"
    )!

    private var bookingCalendar: Calendar {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = colombiaTimeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4

        return calendar
    }

    // MARK: - Ciclo de vida

    override func viewDidLoad() {

        super.viewDidLoad()

        collectionView.backgroundColor = .systemGray6

      navigationItem.title = isRescheduling ? "Reagendar cita" : "Citas"
        navigationController?.navigationBar.prefersLargeTitles = true

        navigationItem.largeTitleDisplayMode = .always

        navigationController?.navigationBar.topItem?.backButtonTitle = "Volver"

        registerCells()
        configureLayout()
        loadLawyerSchedules()
    }

    override func viewDidLayoutSubviews() {

        super.viewDidLayoutSubviews()

        collectionView.frame = view.bounds
    }

    // MARK: - Registrar celdas

    private func registerCells() {

        collectionView.register(
            CalendarCollectionViewCell.self,
            forCellWithReuseIdentifier: CalendarCollectionViewCell.identifier
        )

        collectionView.register(
            HoursCollectionViewCell.self,
            forCellWithReuseIdentifier: HoursCollectionViewCell.identifier
        )

        collectionView.register(
            ModalityCollectionViewCell.self,
            forCellWithReuseIdentifier: ModalityCollectionViewCell.identifier
        )

        collectionView.register(
            ContinueButtonCollectionViewCell.self,
            forCellWithReuseIdentifier: ContinueButtonCollectionViewCell.identifier
        )
    }

    // MARK: - Compositional Layout

    private func configureLayout() {

        let layout = UICollectionViewCompositionalLayout {
            [weak self] sectionIndex, _ in

            return self?.createSection(section: sectionIndex)
        }

        collectionView.setCollectionViewLayout(
            layout,
            animated: false
        )
    }

    private func createSection(
        section: Int
    ) -> NSCollectionLayoutSection {

        switch section {

        // MARK: - Calendario

        case 0:

            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .estimated(350)
                )
            )

            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: item.layoutSize,
                subitems: [item]
            )

            let section = NSCollectionLayoutSection(
                group: group
            )

            section.contentInsets = NSDirectionalEdgeInsets(
                top: 15,
                leading: 17,
                bottom: 15,
                trailing: 16
            )

            return section

        // MARK: - Horas

        case 1:

            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .absolute(45)
                )
            )

            item.contentInsets = NSDirectionalEdgeInsets(
                top: 2,
                leading: 3,
                bottom: 2,
                trailing: 3
            )

            let verticalGroup = NSCollectionLayoutGroup.vertical(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .absolute(45)
                ),
                subitem: item,
                count: 1
            )

            let horizontalGroup = NSCollectionLayoutGroup.horizontal(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .absolute(45)
                ),
                subitem: verticalGroup,
                count: 3
            )

            horizontalGroup.contentInsets = .init(
                top: 0,
                leading: 17,
                bottom: 0,
                trailing: 16
            )

            let section = NSCollectionLayoutSection(
                group: horizontalGroup
            )

            section.interGroupSpacing = 5

            return section

        // MARK: - Modalidad

        case 2:

            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .estimated(105)
                )
            )

            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: item.layoutSize,
                subitem: item,
                count: 1
            )

            group.interItemSpacing = .fixed(5)

            let section = NSCollectionLayoutSection(
                group: group
            )

            section.contentInsets = .init(
                top: 16,
                leading: 17,
                bottom: 16,
                trailing: 16
            )

            return section

        // MARK: - Botón continuar

        case 3:

            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .absolute(54)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(
                layoutSize: item.layoutSize,
                subitems: [item]
            )

            group.contentInsets = NSDirectionalEdgeInsets(
                top: 0,
                leading: 16,
                bottom: 0,
                trailing: 16
            )

            return NSCollectionLayoutSection(group: group)

        default:

            let item = NSCollectionLayoutItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .estimated(140),
                    heightDimension: .absolute(200)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(
                layoutSize: item.layoutSize,
                subitems: [item]
            )

            return NSCollectionLayoutSection(group: group)
        }
    }

    // MARK: - Consultar horarios semanales

    private func loadLawyerSchedules() {

        guard lawyerId > 0 else {

            showScheduleError("No se encontró el abogado.")

            return
        }

        isLoadingSchedules = true

        dayStates = [:]

        Task { @MainActor [weak self] in

            guard let self = self else { return }

            do {

                let schedules = try await APICaller.shared
                    .getLawyerSchedules(
                        lawyerId: self.lawyerId
                    )

                self.lawyerSchedules = schedules

                self.isLoadingSchedules = false

                self.loadColombianHolidays(
                    for: self.displayedMonth
                )

            } catch {

                self.isLoadingSchedules = false

                self.showScheduleError(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Identificador del mes

    private func monthKey(_ date: Date) -> String {

        let components = bookingCalendar.dateComponents(
            [.year, .month],
            from: date
        )

        return String(
            format: "%04d-%02d",
            components.year ?? 0,
            components.month ?? 0
        )
    }

    // MARK: - Identificador de la fecha

    private func dateKey(
        _ components: DateComponents
    ) -> String {

        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }

    // MARK: - Consultar festivos colombianos

    private func loadColombianHolidays(for month: Date) {

        let components = bookingCalendar.dateComponents(
            [.year, .month],
            from: month
        )

        guard let year = components.year,
              let monthNumber = components.month else {

            return
        }

        let key = monthKey(month)

        // Cancelar consultas de meses anteriores

        holidaysTask?.cancel()

        requestedHolidayMonth = key

        // Reutilizar festivos previamente consultados

        if holidaysByMonth[key] != nil {

            isLoadingHolidays = false

            updateCalendarDays()

            return
        }

        isLoadingHolidays = true

        dayStates = [:]

        collectionView.reloadSections(
            IndexSet(
                integer: SectionTypeAppointment.calendar.rawValue
            )
        )

        holidaysTask = Task { @MainActor [weak self] in

            guard let self = self else { return }

            do {

                let holidays = try await APICaller.shared
                    .getColombianHolidays(
                        year: year,
                        month: monthNumber
                    )

                guard !Task.isCancelled,
                      self.requestedHolidayMonth == key,
                      self.monthKey(self.displayedMonth) == key else {

                    return
                }

                // Guardar fechas festivas del mes

                self.holidaysByMonth[key] = Set(
                    holidays.map { $0.date }
                )

                self.isLoadingHolidays = false

                self.updateCalendarDays()

            } catch {

                guard !Task.isCancelled,
                      self.requestedHolidayMonth == key else {

                    return
                }

                self.isLoadingHolidays = false

                self.dayStates = [:]

                self.collectionView.reloadSections(
                    IndexSet(
                        integer: SectionTypeAppointment.calendar.rawValue
                    )
                )

                self.showScheduleError(
                    "No fue posible consultar los festivos: \(error.localizedDescription)"
                )
            }
        }
    }

    // MARK: - Actualizar días del calendario

    private func updateCalendarDays() {

        let calendar = bookingCalendar

        let today = calendar.startOfDay(for: Date())

        guard let currentWeek = calendar.dateInterval(
            of: .weekOfYear,
            for: today
        ),

        let bookingEnd = calendar.date(
            byAdding: .day,
            value: 14,
            to: currentWeek.start
        ),

        let monthInterval = calendar.dateInterval(
            of: .month,
            for: displayedMonth
        ) else {

            return
        }

        // Obtener festivos del mes mostrado

        guard let holidayDates = holidaysByMonth[
            monthKey(displayedMonth)
        ] else {

            return
        }

        // Obtener días laborales del abogado

        let workingDays = Set(
            lawyerSchedules
                .filter { !$0.hours.isEmpty }
                .map { $0.weekday }
        )

        var states: [String: CalendarDayState] = [:]

        // Recorrer todo el mes, no solamente las dos semanas

        var date = monthInterval.start

        while date < monthInterval.end {

            let components = calendar.dateComponents(
                [.year, .month, .day],
                from: date
            )

            let key = dateKey(components)

            let calendarWeekday = calendar.component(
                .weekday,
                from: date
            )

            let backendWeekday = (calendarWeekday + 5) % 7

            // PRIORIDAD 1: Festivos colombianos

            if holidayDates.contains(key) {

                states[key] = .holiday

            // PRIORIDAD 2: Fechas pasadas o fuera del plazo

            } else if date < today || date >= bookingEnd {

                states[key] = .unavailable

            // PRIORIDAD 3: Horario semanal del abogado

            } else if workingDays.contains(backendWeekday) {

                states[key] = .available

            } else {

                states[key] = .unavailable
            }

            guard let nextDate = calendar.date(
                byAdding: .day,
                value: 1,
                to: date
            ) else {

                break
            }

            date = nextDate
        }

        dayStates = states

        collectionView.reloadSections(
            IndexSet(
                integer: SectionTypeAppointment.calendar.rawValue
            )
        )
    }

    // MARK: - Consultar disponibilidad real

    private func loadAvailability(for date: String) {

        guard case .available? = dayStates[date] else {

            return
        }

        guard lawyerId > 0 else {

            showScheduleError("No se encontró el abogado.")

            return
        }

        requestedAvailabilityDate = date

        isLoadingAvailability = true

        Task { @MainActor [weak self] in

            guard let self = self else { return }

            do {

              let response = try await APICaller.shared.getLawyerAvailability(
                  lawyerId: self.lawyerId,
                  date: date,
                  excludeAppointmentId: self.appointmentToReschedule?.idAppointment
              )

                guard self.requestedAvailabilityDate == date else {

                    return
                }

                self.isLoadingAvailability = false

                // Comprobación adicional de festivos

                if response.isHoliday {

                    self.dayStates[date] = .holiday

                    let key = String(date.prefix(7))

                    self.holidaysByMonth[key, default: []]
                        .insert(date)

                    self.selectedDate = nil

                    self.selectedSlots.removeAll()

                    self.availableSlots.removeAll()

                    self.collectionView.reloadSections(
                        IndexSet([
                            SectionTypeAppointment.calendar.rawValue,
                            SectionTypeAppointment.hours.rawValue
                        ])
                    )

                    self.showScheduleError(
                        "No se pueden reservar citas en días festivos."
                    )

                    return
                }

                let now = Date()

                self.availableSlots = response.availableSlots
                    .filter { $0.startTime > now }
                    .sorted { $0.startTime < $1.startTime }

                if self.availableSlots.isEmpty {

                    self.dayStates[date] = .unavailable

                    self.selectedDate = nil

                    self.selectedSlots.removeAll()

                    self.showScheduleError(
                        "No hay horarios disponibles para esta fecha."
                    )

                } else {

                    self.dayStates[date] = .available
                }

                self.collectionView.reloadSections(
                    IndexSet([
                        SectionTypeAppointment.calendar.rawValue,
                        SectionTypeAppointment.hours.rawValue
                    ])
                )

            } catch {

                guard self.requestedAvailabilityDate == date else {

                    return
                }

                self.isLoadingAvailability = false

                self.showScheduleError(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Validar horas consecutivas

    private func areConsecutiveSlots(
        _ slots: [LawyerAvailableSlotModel]
    ) -> Bool {

        guard slots.count > 1 else {

            return true
        }

        let sortedSlots = slots.sorted {
            $0.startTime < $1.startTime
        }

        for index in 1..<sortedSlots.count {

            let previousSlot = sortedSlots[index - 1]

            let currentSlot = sortedSlots[index]

            guard previousSlot.endTime == currentSlot.startTime else {

                return false
            }
        }

        return true
    }

    // MARK: - Formatear horas

    private func formatHour(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.locale = Locale(identifier: "es_CO")

        formatter.timeZone = colombiaTimeZone

        formatter.dateFormat = "h:mm a"

        return formatter.string(from: date)
    }

    // MARK: - Mostrar errores

    private func showScheduleError(_ message: String) {

        let alert = UIAlertController(
            title: "Disponibilidad",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Aceptar",
                style: .default
            )
        )

        present(alert, animated: true)
    }

    // MARK: - Restablecer interfaz

    @MainActor
    private func finishCreatingAppointment() {

        isCreatingAppointment = false

        navigationItem.hidesBackButton = false

        navigationController?
            .interactivePopGestureRecognizer?
            .isEnabled = true
    }
  
  // MARK: - RESTABLECER CONTRATACIÓN ABANDONADA
  private func resetBookingSelection() {

      guard !isRescheduling else {
          return
      }

      selectedDate = nil

      selectedSlots.removeAll()

      selectedModality = nil

      availableSlots.removeAll()

      dayStates.removeAll()

      requestedAvailabilityDate = nil

      isLoadingAvailability = false

      finishCreatingAppointment()

      collectionView.reloadData()

      // Consultar nuevamente los horarios del abogado.
      loadLawyerSchedules()
  }
  
  // MARK: - REAGENDAR CITA

  private func rescheduleExistingAppointment() {

      guard !isCreatingAppointment else {
          return
      }

      guard let appointment = appointmentToReschedule,
            let clientId = SessionManager.shared.clientId,
            appointment.idClient == clientId else {

          showScheduleError("No tienes acceso a esta cita.")

          return
      }

      guard !isLoadingSchedules,
            !isLoadingAvailability else {

          showScheduleError(
              "Espera a que termine la consulta de disponibilidad."
          )

          return
      }

      guard selectedDate != nil else {

          showScheduleError("Selecciona una fecha.")

          return
      }

      guard selectedSlots.count == appointment.durationHours,
            let firstSlot = selectedSlots.first else {

          showScheduleError(
              "Debes seleccionar exactamente \(appointment.durationHours) hora(s)."
          )

          return
      }

      guard areConsecutiveSlots(selectedSlots) else {

          showScheduleError(
              "Las horas seleccionadas deben ser consecutivas."
          )

          return
      }

      guard firstSlot.startTime > Date() else {

          showScheduleError(
              "El horario seleccionado ya no está disponible."
          )

          return
      }

      guard firstSlot.startTime != appointment.startTime else {

          showScheduleError(
              "Selecciona un horario diferente al de la cita original."
          )

          return
      }

      let sessionIdentifier =
          SessionManager.shared.sessionIdentifier

      isCreatingAppointment = true

      navigationItem.hidesBackButton = true

      navigationController?
          .interactivePopGestureRecognizer?.isEnabled = false

      Task { @MainActor [weak self] in

          guard let self = self else {
              return
          }

          do {

              let response = try await APICaller.shared
                  .rescheduleAppointment(
                      appointmentId: appointment.idAppointment,
                      startTime: firstSlot.startTime
                  )

              self.finishCreatingAppointment()

              guard SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,
                    SessionManager.shared.clientId == clientId else {

                  return
              }

              guard response.idAppointment == appointment.idAppointment,
                    response.idClient == clientId,
                    response.idLawyer == appointment.idLawyer else {

                  throw APIError.invalidResponse
              }

              let alert = UIAlertController(
                  title: "Cita reagendada",
                  message: "Tu cita fue reagendada correctamente.",
                  preferredStyle: .alert
              )

              alert.addAction(
                  UIAlertAction(
                      title: "Aceptar",
                      style: .default
                  ) { [weak self] _ in

                      self?.onRescheduleSuccess?()
                  }
              )

              self.present(alert, animated: true)

          } catch {

              self.finishCreatingAppointment()

              guard SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,
                    SessionManager.shared.clientId == clientId,
                    self.viewIfLoaded?.window != nil else {

                  return
              }

              self.showScheduleError(
                  error.localizedDescription
              )
          }
      }
  }
}

// MARK: - UICollectionView

extension AppointmentScheduleCollectionViewController:
    UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        return SectionTypeAppointment.allCases.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {

        guard let section = SectionTypeAppointment(
            rawValue: section
        ) else {

            return 0
        }

        switch section {

        case .calendar:
            return 1

        case .hours:
            return availableSlots.count

        case .modality:
          return isRescheduling ? 0 : 1

        case .continueBtn:
            return 1
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

        guard let section = SectionTypeAppointment(
            rawValue: indexPath.section
        ) else {

            return UICollectionViewCell()
        }

        switch section {

        case .calendar:

            guard let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: CalendarCollectionViewCell.identifier,
                for: indexPath
            ) as? CalendarCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.delegate = self

            cell.configure(
                month: displayedMonth,
                selectedDate: selectedDate,
                dayStates: dayStates,
                displayMode: .lawyerAvailability
            )

            return cell

        case .hours:

            guard let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: HoursCollectionViewCell.identifier,
                for: indexPath
            ) as? HoursCollectionViewCell else {

                return UICollectionViewCell()
            }

            let slot = availableSlots[indexPath.item]

            cell.configure(
                hour: formatHour(slot.startTime),
                isAvailable: true,
                isSelected: selectedSlots.contains {
                    $0.startTime == slot.startTime
                }
            )

            return cell

        case .modality:

            guard let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: ModalityCollectionViewCell.identifier,
                for: indexPath
            ) as? ModalityCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.delegate = self

            cell.configure(
                selected: selectedModality
            )

            return cell

        case .continueBtn:

            guard let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: ContinueButtonCollectionViewCell.identifier,
                for: indexPath
            ) as? ContinueButtonCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.configure(
                with: Utilities().titleBtn
            )

            cell.delegate = self

            return cell
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {

        collectionView.deselectItem(
            at: indexPath,
            animated: false
        )

        guard !isLoadingAvailability,
              !isLoadingHolidays,
              !isCreatingAppointment else {

            return
        }

        guard indexPath.section == SectionTypeAppointment.hours.rawValue,
              availableSlots.indices.contains(indexPath.item) else {

            return
        }

        let slot = availableSlots[indexPath.item]

        guard slot.startTime > Date() else {

            showScheduleError(
                "Esta hora ya no está disponible."
            )

            return
        }

        var proposedSlots = selectedSlots

        if let index = proposedSlots.firstIndex(where: {
            $0.startTime == slot.startTime
        }) {

            proposedSlots.remove(at: index)

        } else {

            proposedSlots.append(slot)
        }

        proposedSlots.sort {
            $0.startTime < $1.startTime
        }
      
      if let appointment = appointmentToReschedule,
         proposedSlots.count > appointment.durationHours {

          showScheduleError(
              "Debes seleccionar exactamente \(appointment.durationHours) hora(s) para reagendar esta cita."
          )

          return
      }
      
        guard areConsecutiveSlots(proposedSlots) else {

            showScheduleError(
                "Las horas seleccionadas deben ser consecutivas."
            )

            return
        }

        selectedSlots = proposedSlots

        collectionView.reloadSections(
            IndexSet(
                integer: SectionTypeAppointment.hours.rawValue
            )
        )
    }
}

// MARK: - CalendarCollectionViewCellDelegate

extension AppointmentScheduleCollectionViewController:
    CalendarCollectionViewCellDelegate {

    func calendar(
        cell: CalendarCollectionViewCell,
        didSelect date: DateComponents?
    ) {

        guard !isLoadingSchedules,
              !isLoadingHolidays,
              !isCreatingAppointment else {

            return
        }

        guard let date = date else {

            return
        }

        let dateString = dateKey(date)

        guard case .available? = dayStates[dateString] else {

            return
        }

        selectedDate = date

        selectedSlots.removeAll()

        availableSlots.removeAll()

        collectionView.reloadSections(
            IndexSet(
                integer: SectionTypeAppointment.hours.rawValue
            )
        )

        loadAvailability(for: dateString)
    }

    func calendar(
        cell: CalendarCollectionViewCell,
        didChangeMonth date: Date
    ) {

        guard !isCreatingAppointment else {

            collectionView.reloadSections(
                IndexSet(
                    integer: SectionTypeAppointment.calendar.rawValue
                )
            )

            return
        }

        displayedMonth = date

        // Limpiar selección del mes anterior

        selectedDate = nil

        selectedSlots.removeAll()

        availableSlots.removeAll()

        dayStates.removeAll()

        // Invalidar consultas de disponibilidad anteriores

        requestedAvailabilityDate = nil

        isLoadingAvailability = false

        collectionView.reloadSections(
            IndexSet([
                SectionTypeAppointment.calendar.rawValue,
                SectionTypeAppointment.hours.rawValue
            ])
        )

        // Consultar festivos del nuevo mes

        guard !isLoadingSchedules else {

            return
        }

        loadColombianHolidays(for: date)
    }
}

// MARK: - ModalityCollectionViewCellDelegate

extension AppointmentScheduleCollectionViewController:
    ModalityCollectionViewCellDelegate {

    func modalityCell(
        _ cell: ModalityCollectionViewCell,
        didSelect modality: AppointmentModality
    ) {

        guard !isCreatingAppointment else {
            return
        }

        selectedModality = modality

        collectionView.reloadSections(
            IndexSet(
                integer: SectionTypeAppointment.modality.rawValue
            )
        )
    }
}

// MARK: - PREPARAR CONTRATACIÓN Y CONTINUAR AL PAGO

extension AppointmentScheduleCollectionViewController: ContinueButtonCollectionViewCellDelegate {

    func onContinueBtnTapped() {

        // MARK: - REAGENDAR CITA EXISTENTE

        if isRescheduling {

            rescheduleExistingAppointment()

            return
        }

        // MARK: - NUEVA CONTRATACIÓN

        guard !isCreatingAppointment else {
            return
        }

        guard let clientId = SessionManager.shared.clientId else {

            showScheduleError(
                "Debes iniciar sesión con un perfil cliente."
            )

            return
        }

        guard let coordinator = coordinator else {

            showScheduleError(
                "No se encontró el coordinador."
            )

            return
        }

        // Comprobar consultas pendientes.

        guard !isLoadingSchedules,
              !isLoadingAvailability,
              !isLoadingHolidays else {

            showScheduleError(
                "Espera a que termine la consulta de disponibilidad."
            )

            return
        }

        // Validar abogado.

        guard lawyerId > 0 else {

            showScheduleError(
                "No se encontró el abogado."
            )

            return
        }

        // Validar fecha seleccionada.

        guard let selectedDate = selectedDate else {

            showScheduleError(
                "Selecciona una fecha."
            )

            return
        }

        guard case .available? = dayStates[
            dateKey(selectedDate)
        ] else {

            showScheduleError(
                "La fecha seleccionada no está disponible."
            )

            return
        }

        // Ordenar y validar las horas seleccionadas.

        let slots = selectedSlots.sorted {

            $0.startTime < $1.startTime
        }

        guard let firstSlot = slots.first,

              let lastSlot = slots.last else {

            showScheduleError(
                "Selecciona una o varias horas disponibles."
            )

            return
        }

        guard areConsecutiveSlots(slots) else {

            showScheduleError(
                "Las horas seleccionadas deben ser consecutivas."
            )

            return
        }

        guard firstSlot.startTime > Date() else {

            selectedSlots.removeAll()

            availableSlots.removeAll()

            collectionView.reloadData()

            loadAvailability(
                for: dateKey(selectedDate)
            )

            return
        }

        // Comprobar que las horas siguen perteneciendo
        // a la disponibilidad consultada.

        guard slots.allSatisfy({ selectedSlot in

            availableSlots.contains { availableSlot in

                availableSlot.startTime ==
                    selectedSlot.startTime &&

                availableSlot.endTime ==
                    selectedSlot.endTime
            }

        }) else {

            showScheduleError(
                "Una o varias horas seleccionadas ya no están disponibles."
            )

            return
        }

        // Validar modalidad.

        guard let modality = selectedModality else {

            showScheduleError(
                "Selecciona una modalidad."
            )

            return
        }

        // Conservar los datos de la selección en memoria.

        let requestedLawyerId = lawyerId

        let requestedStartTime = firstSlot.startTime

        let requestedFinalHour = lastSlot.endTime

        let requestedDuration = slots.count

        let requestedModality = modality.rawValue

        let sessionIdentifier =
            SessionManager.shared.sessionIdentifier

        // Bloquear temporalmente la navegación mientras
        // se consulta la información del abogado.

        isCreatingAppointment = true

        navigationItem.hidesBackButton = true

        navigationController?
            .interactivePopGestureRecognizer?
            .isEnabled = false

        // Consultar información actualizada del abogado.
        // Esta operación es GET, no registra ninguna cita.

        Task { @MainActor [weak self] in

            guard let self = self else {
                return
            }

            do {

                let lawyers = try await APICaller.shared
                    .getLawyers()

                self.finishCreatingAppointment()

                // Comprobar que la sesión sigue vigente.

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,

                      SessionManager.shared.clientId ==
                        clientId,

                      self.lawyerId == requestedLawyerId,

                      self.viewIfLoaded?.window != nil,

                      self.navigationController?
                        .topViewController === self else {

                    return
                }

                // Obtener el abogado seleccionado.

                guard let lawyer = lawyers.first(where: {

                    $0.idLawyer == requestedLawyerId

                }) else {

                    self.showScheduleError(
                        "No se encontró el abogado seleccionado."
                    )

                    return
                }

                // Obtener la tarifa actual del abogado.

                guard let hourlyRate = lawyer.hourlyRate,

                      hourlyRate > 0 else {

                    self.showScheduleError(
                        "El abogado todavía no tiene una tarifa válida."
                    )

                    return
                }

                // Evitar desbordamientos al calcular el precio.

                let (_, overflow) =
                    hourlyRate.multipliedReportingOverflow(
                        by: requestedDuration
                    )

                guard !overflow else {

                    self.showScheduleError(
                        "No fue posible calcular el precio de la cita."
                    )

                    return
                }

                // Crear únicamente una contratación temporal.
                // No existe todavía un ID de cita.

                let draft = AppointmentDraftModel(

                    idClient: clientId,

                    idLawyer: requestedLawyerId,

                    lawyerName: lawyer.user.name,

                    startTime: requestedStartTime,

                    finalHour: requestedFinalHour,

                    durationHours: requestedDuration,

                    modality: requestedModality,

                    hourlyRate: hourlyRate,

                    sessionIdentifier: sessionIdentifier
                )

                guard draft.isValid else {

                    self.showScheduleError(
                        "Los datos de la contratación ya no son válidos."
                    )

                    return
                }

                // Restablecer el calendario si el cliente
                // abandona el proceso de contratación.

                coordinator.onPaymentSheetClosed = {
                    [weak self] in

                    self?.resetBookingSelection()
                }

                // Mostrar el resumen sin registrar una cita.

                coordinator.prepareAppointment(draft)

            } catch {

                self.finishCreatingAppointment()

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,

                      SessionManager.shared.clientId ==
                        clientId,

                      self.viewIfLoaded?.window != nil else {

                    return
                }

                self.showScheduleError(
                    error.localizedDescription
                )
            }
        }
    }
}
