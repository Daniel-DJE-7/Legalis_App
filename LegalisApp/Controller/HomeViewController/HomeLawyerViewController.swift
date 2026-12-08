//
//  HomeLawyerViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 1/6/26.
//

import UIKit

private enum SectionLawyerAppointment: Int, CaseIterable {

    case greetings

    case calendar

    case appointments
}

@MainActor
class HomeLawyerViewController: CoreCollectionViewController {

    weak var coordinator: HomeLawyerCoordinator?

    var userID: Int?

    private var currentUserName = "Usuario"

    // MARK: - PROPIEDADES

    private var appointments: [AppointmentResponseModel] = []

    private var filteredAppointments: [AppointmentResponseModel] = []

    private var displayedMonth = Date()

    private var selectedDate: DateComponents?

    private var dayStates: [String: CalendarDayState] = [:]
    private var holidaysByMonth: [String: Set<String>] = [:]

    private var holidaysTask: Task<Void, Never>?

    private var requestedHolidayMonth: String?

    private var appointmentsTask: Task<Void, Never>?

    private var isLoadingAppointments = false

    private var loadingError: String?

    private var conferenceTimer: Timer?

    private let calendar: Calendar = {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "America/Bogota"
        )!

        calendar.firstWeekday = 2

        return calendar
    }()

    // MARK: - TÍTULO DINÁMICO

    private var headerTitle: String {

        if isLoadingAppointments {

            return "CARGANDO CITAS..."
        }

        if loadingError != nil {

            return "ERROR AL CONSULTAR CITAS"
        }

        let comparison = calendar.compare(
            displayedMonth,
            to: Date(),
            toGranularity: .month
        )

        if comparison == .orderedAscending {

            return "ESTE MES YA TERMINÓ"
        }

        if filteredAppointments.isEmpty {

            return selectedDate != nil

                ? "NO TIENES CITAS PARA ESTE DÍA"

                : "NO TIENES CITAS PRÓXIMAS ESTE MES"
        }

        return selectedDate != nil

            ? "CITAS DEL DÍA"

            : "PRÓXIMAS CITAS"
    }

    // MARK: - VIEW DID LOAD

    override func viewDidLoad() {

        super.viewDidLoad()

        collectionView.backgroundColor = .systemGray6

        collectionView.alwaysBounceVertical = true

        configureNavBar()

        registerCells()

        configureLayout()

        configureRefreshControl()
    }

    // MARK: - VIEW WILL APPEAR

  override func viewWillAppear(_ animated: Bool) {

      super.viewWillAppear(animated)

      configureUserInformation()

      loadAppointments()

      loadColombianHolidays()

      startConferenceTimer()
  }

    // MARK: - VIEW DID DISAPPEAR

  override func viewDidDisappear(_ animated: Bool) {

      super.viewDidDisappear(animated)

      appointmentsTask?.cancel()

      appointmentsTask = nil

      holidaysTask?.cancel()

      holidaysTask = nil

      requestedHolidayMonth = nil

      isLoadingAppointments = false

      collectionView.refreshControl?.endRefreshing()

      conferenceTimer?.invalidate()

      conferenceTimer = nil
  }

    // MARK: - VIEW DID LAYOUT SUBVIEWS

    override func viewDidLayoutSubviews() {

        super.viewDidLayoutSubviews()

        collectionView.frame = view.bounds
    }

    // MARK: - INFORMACIÓN DEL ABOGADO

    private func configureUserInformation() {

        guard let lawyerId = SessionManager.shared.lawyerId,

              lawyerId == userID,

              let user = SessionManager.shared.currentUser,

              user.id == lawyerId else {

            currentUserName = "Usuario"

            return
        }

        currentUserName = user.name
    }

    // MARK: - NAVIGATION BAR

    private func configureNavBar() {

        navigationItem.title = "Citas"

        let logoImageNav = UIImageView(
            image: UIImage(named: "logoHorizontal")
        )

        logoImageNav.contentMode = .scaleAspectFit

        logoImageNav.translatesAutoresizingMaskIntoConstraints = false

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            customView: logoImageNav
        )

        let rightBellBtn = UIButton(type: .system)

        rightBellBtn.setImage(
            UIImage(named: "bellBlue"),
            for: .normal
        )

        rightBellBtn.imageView?.contentMode = .scaleAspectFit

        rightBellBtn.addTarget(
            self,
            action: #selector(onBellButtonTapped),
            for: .touchUpInside
        )

        rightBellBtn.translatesAutoresizingMaskIntoConstraints = false

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            customView: rightBellBtn
        )

        NSLayoutConstraint.activate([

            logoImageNav.widthAnchor.constraint(
                equalToConstant: 120
            ),

            logoImageNav.heightAnchor.constraint(
                equalToConstant: 40
            ),

            rightBellBtn.widthAnchor.constraint(
                equalToConstant: 32
            ),

            rightBellBtn.heightAnchor.constraint(
                equalToConstant: 32
            )
        ])
    }

    @objc private func onBellButtonTapped() {

        print("Notificaciones")
    }

    // MARK: - REGISTER CELLS

    private func registerCells() {

        collectionView.register(

            GreetingsHeaderCollectionViewCell.self,

            forCellWithReuseIdentifier:
                GreetingsHeaderCollectionViewCell.identifier
        )

        collectionView.register(

            CalendarCollectionViewCell.self,

            forCellWithReuseIdentifier:
                CalendarCollectionViewCell.identifier
        )

        collectionView.register(

            ListLawyersAppointmentsCollectionViewCell.self,

            forCellWithReuseIdentifier:
                ListLawyersAppointmentsCollectionViewCell.identifier
        )

        collectionView.register(

            HeaderCollectionViewCell.self,

            forSupplementaryViewOfKind:
                UICollectionView.elementKindSectionHeader,

            withReuseIdentifier:
                HeaderCollectionViewCell.identifier
        )
    }

    // MARK: - REFRESH CONTROL

    private func configureRefreshControl() {

        let refreshControl = UIRefreshControl()

        refreshControl.addTarget(

            self,

            action: #selector(refreshAppointments),

            for: .valueChanged
        )

        collectionView.refreshControl = refreshControl
    }

    @objc private func refreshAppointments() {

      loadAppointments()
      loadColombianHolidays()
    }

    // MARK: - CONSULTAR CITAS DEL ABOGADO

    private func loadAppointments() {

        guard !isLoadingAppointments else {

            return
        }

        guard let lawyerId = SessionManager.shared.lawyerId,

              lawyerId == userID else {

            appointments = []

            filteredAppointments = []

            dayStates = [:]

            collectionView.refreshControl?.endRefreshing()

            collectionView.reloadData()

            return
        }

        let sessionIdentifier =
            SessionManager.shared.sessionIdentifier

        isLoadingAppointments = true

        loadingError = nil

        collectionView.reloadData()

        appointmentsTask = Task { @MainActor [weak self] in

            do {

                let response = try await APICaller.shared
                    .getAppointments()

                try Task.checkCancellation()

                guard let self = self else {

                    return
                }

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,

                      SessionManager.shared.lawyerId == lawyerId else {

                    self.clearAppointments()

                    self.finishLoading()

                    self.collectionView.reloadData()

                    return
                }

                // Consultar exclusivamente las citas
                // profesionales del abogado autenticado.

                self.appointments = response.filter {

                    $0.idLawyer == lawyerId
                }

                self.finishLoading()

                self.updateCalendarAndAppointments()

            } catch {

                guard !Task.isCancelled,

                      let self = self else {

                    return
                }

                self.finishLoading()

                guard SessionManager.shared.sessionIdentifier ==
                        sessionIdentifier,

                      SessionManager.shared.lawyerId == lawyerId else {

                    self.clearAppointments()

                    self.collectionView.reloadData()

                    return
                }

                if let apiError = error as? APIError {

                    switch apiError {

                    case .sessionExpired, .sessionChanged:

                        self.clearAppointments()

                        self.collectionView.reloadData()

                        return

                    default:

                        break
                    }
                }

                self.loadingError = error.localizedDescription

                self.collectionView.reloadData()

                self.showAppointmentsError(
                    error.localizedDescription
                )
            }
        }
    }

    private func clearAppointments() {

        appointments = []

        filteredAppointments = []

        dayStates = [:]

        selectedDate = nil
    }

    private func finishLoading() {

        isLoadingAppointments = false

        appointmentsTask = nil

        collectionView.refreshControl?.endRefreshing()
    }

    // MARK: - CITAS PRÓXIMAS

    private var upcomingAppointments: [AppointmentResponseModel] {

        let now = Date()

        return appointments.filter {

            let isActive =
                $0.appointmentStatus == "PENDING" ||
                $0.appointmentStatus == "CONFIRMED"

            return isActive && $0.finalHour > now
        }
    }
  
  // MARK: - IDENTIFICADOR DEL MES

  private func monthKey(_ date: Date) -> String {

      let components = calendar.dateComponents(
          [.year, .month],
          from: date
      )

      return String(
          format: "%04d-%02d",
          components.year ?? 0,
          components.month ?? 0
      )
  }

  // MARK: - CONSULTAR FESTIVOS COLOMBIANOS

  private func loadColombianHolidays() {

      guard let lawyerId = SessionManager.shared.lawyerId,
            lawyerId == userID else {
          return
      }

      let components = calendar.dateComponents(
          [.year, .month],
          from: displayedMonth
      )

      guard let year = components.year,
            let month = components.month else {
          return
      }

      let key = monthKey(displayedMonth)

      let sessionIdentifier =
          SessionManager.shared.sessionIdentifier

      holidaysTask?.cancel()

      requestedHolidayMonth = key

      if holidaysByMonth[key] != nil {

          updateCalendarAndAppointments()

          return
      }

      holidaysTask = Task { @MainActor [weak self] in

          do {

              let holidays = try await APICaller.shared
                  .getColombianHolidays(
                      year: year,
                      month: month
                  )

              try Task.checkCancellation()

              guard let self = self,

                    self.requestedHolidayMonth == key,

                    self.monthKey(self.displayedMonth) == key,

                    SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,

                    SessionManager.shared.lawyerId == lawyerId else {

                  return
              }

              self.holidaysByMonth[key] = Set(
                  holidays.map { $0.date }
              )

              self.holidaysTask = nil

              self.updateCalendarAndAppointments()

          } catch {

              guard !Task.isCancelled,

                    let self = self,

                    self.requestedHolidayMonth == key,

                    SessionManager.shared.sessionIdentifier ==
                      sessionIdentifier,

                    SessionManager.shared.lawyerId == lawyerId else {

                  return
              }

              self.holidaysTask = nil

              print(
                  "Error al consultar festivos: \(error.localizedDescription)"
              )
          }
      }
  }

  // MARK: - ACTUALIZAR CALENDARIO
  private func updateCalendarAndAppointments() {

      let upcoming = upcomingAppointments

      dayStates = [:]

      // MARK: - FESTIVOS COLOMBIANOS

      let key = monthKey(displayedMonth)

      if let holidays = holidaysByMonth[key] {

          for holiday in holidays {

              dayStates[holiday] = .holiday
          }
      }

      // MARK: - DÍAS CON CITAS

      for appointment in upcoming {

          let components = calendar.dateComponents(

              [.year, .month, .day],

              from: appointment.startTime
          )

          dayStates[dateKey(components)] = .available
      }

      // MARK: - MESES ANTERIORES

      let comparison = calendar.compare(

          displayedMonth,

          to: Date(),

          toGranularity: .month
      )

      if comparison == .orderedAscending {

          selectedDate = nil

          filteredAppointments = []

          collectionView.reloadData()

          return
      }

      // MARK: - CITAS DEL MES

      let monthlyAppointments = upcoming.filter {

          calendar.isDate(

              $0.startTime,

              equalTo: displayedMonth,

              toGranularity: .month
          )
      }

      // MARK: - VALIDAR FECHA SELECCIONADA

      if let selected = selectedDate {

          if case .available? = dayStates[dateKey(selected)] {

              // La fecha continúa teniendo citas.

          } else {

              selectedDate = nil
          }
      }

      // MARK: - FILTRAR CITAS

      if let selectedDate = selectedDate,

         let date = calendar.date(from: selectedDate) {

          filteredAppointments = monthlyAppointments.filter {

              calendar.isDate(

                  $0.startTime,

                  inSameDayAs: date
              )
          }

      } else {

          filteredAppointments = monthlyAppointments
      }

      filteredAppointments.sort {

          $0.startTime < $1.startTime
      }

      collectionView.reloadData()
  }

    private func dateKey(
        _ components: DateComponents
    ) -> String {

        String(

            format: "%04d-%02d-%02d",

            components.year ?? 0,

            components.month ?? 0,

            components.day ?? 0
        )
    }

    // MARK: - MOSTRAR ERROR

    private func showAppointmentsError(_ message: String) {

        guard viewIfLoaded?.window != nil,

              presentedViewController == nil else {

            return
        }

        let alert = UIAlertController(

            title: "No se pudieron consultar las citas",

            message: message,

            preferredStyle: .alert
        )

        alert.addAction(

            UIAlertAction(
                title: "Cancelar",
                style: .cancel
            )
        )

        alert.addAction(

            UIAlertAction(
                title: "Reintentar",
                style: .default
            ) { [weak self] _ in

                self?.loadAppointments()
            }
        )

        present(alert, animated: true)
    }

    // MARK: - CONFIGURAR LAYOUT

    private func configureLayout() {

        let layout = UICollectionViewCompositionalLayout {

            [weak self] sectionIndex, _ in

            self?.createSection(section: sectionIndex)
        }

        collectionView.setCollectionViewLayout(

            layout,

            animated: false
        )
    }

    private func createSection(
        section: Int
    ) -> NSCollectionLayoutSection {

        switch SectionLawyerAppointment(rawValue: section) {

        // MARK: - SALUDO

        case .greetings:

            let item = NSCollectionLayoutItem(

                layoutSize: NSCollectionLayoutSize(

                    widthDimension: .fractionalWidth(1),

                    heightDimension: .estimated(90)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(

                layoutSize: item.layoutSize,

                subitems: [item]
            )

            let section = NSCollectionLayoutSection(
                group: group
            )

            return section

        // MARK: - CALENDARIO

        case .calendar:

            let item = NSCollectionLayoutItem(

                layoutSize: NSCollectionLayoutSize(

                    widthDimension: .fractionalWidth(1),

                    heightDimension: .estimated(350)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(

                layoutSize: item.layoutSize,

                subitems: [item]
            )

            let section = NSCollectionLayoutSection(
                group: group
            )

            section.contentInsets = NSDirectionalEdgeInsets(

                top: 15,

                leading: 16,

                bottom: 15,

                trailing: 16
            )

            return section

        // MARK: - CITAS

        case .appointments, .none:

            let item = NSCollectionLayoutItem(

                layoutSize: NSCollectionLayoutSize(

                    widthDimension: .fractionalWidth(1),

                    heightDimension: .estimated(200)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(

                layoutSize: item.layoutSize,

                subitems: [item]
            )

            let header = NSCollectionLayoutBoundarySupplementaryItem(

                layoutSize: NSCollectionLayoutSize(

                    widthDimension: .fractionalWidth(1),

                    heightDimension: .estimated(40)
                ),

                elementKind:
                    UICollectionView.elementKindSectionHeader,

                alignment: .top
            )

            let section = NSCollectionLayoutSection(
                group: group
            )

            section.interGroupSpacing = 10

            section.contentInsets = NSDirectionalEdgeInsets(

                top: 8,

                leading: 16,

                bottom: 24,

                trailing: 16
            )

            section.boundarySupplementaryItems = [header]

            return section
        }
    }

    // MARK: - TIMER VIDEOCONFERENCIA

    private func startConferenceTimer() {

        conferenceTimer?.invalidate()

        conferenceTimer = Timer.scheduledTimer(

            timeInterval: 1,

            target: self,

            selector: #selector(refreshConferenceButtons),

            userInfo: nil,

            repeats: true
        )
    }

    @objc private func refreshConferenceButtons() {

        for cell in collectionView.visibleCells {

            guard let appointmentCell =
                cell as? ListLawyersAppointmentsCollectionViewCell else {

                continue
            }

            let wasHidden = appointmentCell.loginMeetBtn.isHidden

            appointmentCell.updateConferenceButton()

            if wasHidden != appointmentCell.loginMeetBtn.isHidden {

                collectionView.collectionViewLayout.invalidateLayout()
            }
        }
    }
}

// MARK: - COLLECTION VIEW DATA SOURCE

extension HomeLawyerViewController: UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        return SectionLawyerAppointment.allCases.count
    }

    override func collectionView(

        _ collectionView: UICollectionView,

        numberOfItemsInSection section: Int

    ) -> Int {

        switch SectionLawyerAppointment(rawValue: section) {

        case .greetings, .calendar:

            return 1

        case .appointments:

            return filteredAppointments.count

        case .none:

            return 0
        }
    }

    override func collectionView(

        _ collectionView: UICollectionView,

        cellForItemAt indexPath: IndexPath

    ) -> UICollectionViewCell {

        switch SectionLawyerAppointment(rawValue: indexPath.section) {

        // MARK: - SALUDO

        case .greetings:

            guard let cell = collectionView.dequeueReusableCell(

                withReuseIdentifier:
                    GreetingsHeaderCollectionViewCell.identifier,

                for: indexPath

            ) as? GreetingsHeaderCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.configure(name: currentUserName)

            return cell

        // MARK: - CALENDARIO

        case .calendar:

            guard let cell = collectionView.dequeueReusableCell(

                withReuseIdentifier:
                    CalendarCollectionViewCell.identifier,

                for: indexPath

            ) as? CalendarCollectionViewCell else {

                return UICollectionViewCell()
            }

            cell.delegate = self

            cell.configure(

                month: displayedMonth,

                selectedDate: selectedDate,

                dayStates: dayStates,

                displayMode: .clientAppointments
            )

            return cell

        // MARK: - CITAS

        case .appointments:

            guard let cell = collectionView.dequeueReusableCell(

                withReuseIdentifier:
                    ListLawyersAppointmentsCollectionViewCell.identifier,

                for: indexPath

            ) as? ListLawyersAppointmentsCollectionViewCell else {

                return UICollectionViewCell()
            }

            let appointment = filteredAppointments[indexPath.item]

            cell.layer.cornerRadius = 12

            cell.layer.borderColor = UIColor.systemGray4.cgColor

            cell.layer.borderWidth = 1

            cell.backgroundColor = .white

            cell.configure(with: appointment)

            return cell

        case .none:

            return UICollectionViewCell()
        }
    }

    // MARK: - HEADER

    override func collectionView(

        _ collectionView: UICollectionView,

        viewForSupplementaryElementOfKind kind: String,

        at indexPath: IndexPath

    ) -> UICollectionReusableView {

        guard kind == UICollectionView.elementKindSectionHeader,

              let header = collectionView.dequeueReusableSupplementaryView(

                  ofKind: kind,

                  withReuseIdentifier:
                      HeaderCollectionViewCell.identifier,

                  for: indexPath

              ) as? HeaderCollectionViewCell else {

            return UICollectionReusableView()
        }

        header.configure(

            with: headerTitle,

            showsHistory: true
        )

        header.onHistoryTapped = { [weak self] in

            guard let self = self,

                  let lawyerId = SessionManager.shared.lawyerId,

                  lawyerId == self.userID else {

                return
            }

            self.coordinator?.goToAppointmentHistory()
        }

        return header
    }
}

// MARK: - CALENDAR DELEGATE

extension HomeLawyerViewController: CalendarCollectionViewCellDelegate {

    func calendar(
        cell: CalendarCollectionViewCell,
        didSelect date: DateComponents?
    ) {

        selectedDate = date

        updateCalendarAndAppointments()
    }

    func calendar(

        cell: CalendarCollectionViewCell,

        didChangeMonth date: Date

    ) {

        displayedMonth = date

        selectedDate = nil

        updateCalendarAndAppointments()

        loadColombianHolidays()
    }
}
