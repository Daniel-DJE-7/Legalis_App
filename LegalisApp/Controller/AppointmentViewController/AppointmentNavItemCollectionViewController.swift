
//
//  AppointmentNavItemCollectionViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 24/6/26.
//

import UIKit

private enum SectionAppointment: Int, CaseIterable {

    case calendar
    case appointments
}

@MainActor
class AppointmentNavItemCollectionViewController: CoreCollectionViewController {

    weak var coordinator: AppointmentClientCoordinator?

    // MARK: - PROPIEDADES

    private var appointments: [AppointmentResponseModel] = []

    private var filteredAppointments: [AppointmentResponseModel] = []

    private var displayedMonth = Date()

    private var selectedDate: DateComponents?

    private var dayStates: [String: CalendarDayState] = [:]

    private var appointmentsTask: Task<Void, Never>?

    private var isLoadingAppointments = false

    private var loadingError: String?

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

      let monthComparison = calendar.compare(
          displayedMonth,
          to: Date(),
          toGranularity: .month
      )

      if monthComparison == .orderedAscending {
          return "Este mes ya terminó, no tienes citas"
      }

      if filteredAppointments.isEmpty {

          return selectedDate != nil
              ? "NO TIENES CITAS PARA ESTE DÍA"
              : "NO TIENES CITAS PRÓXIMAS ESTE MES"
      }

      if selectedDate != nil {
          return "CITAS DEL DÍA"
      }

      return "PRÓXIMAS CITAS"
  }

  private var conferenceTimer: Timer?
  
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

        loadAppointments()
        startConferenceTimer()
    }

    // MARK: - VIEW DID DISAPPEAR

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        appointmentsTask?.cancel()

        appointmentsTask = nil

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

    // MARK: - NAVIGATION BAR

    func configureNavBar() {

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
            CalendarCollectionViewCell.self,
            forCellWithReuseIdentifier:
                CalendarCollectionViewCell.identifier
        )

        collectionView.register(
            ListClientsAppointmentsCollectionViewCell.self,
            forCellWithReuseIdentifier:
                ListClientsAppointmentsCollectionViewCell.identifier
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
    }

    // MARK: - CONSULTAR CITAS DEL CLIENTE

    private func loadAppointments() {

        guard let clientId = SessionManager.shared.clientId else {

            appointments = []

            filteredAppointments = []

            dayStates = [:]

            isLoadingAppointments = false

            collectionView.reloadData()

            collectionView.refreshControl?.endRefreshing()

            return
        }

        guard !isLoadingAppointments else {

            return
        }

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

                // Comprobación adicional del perfil activo.

                guard SessionManager.shared.clientId == clientId else {

                    self.finishLoading()

                    return
                }

                // El backend ya filtra las citas mediante el JWT.

                self.appointments = response.filter {

                    $0.idClient == clientId
                }

                self.finishLoading()

                self.updateCalendarAndAppointments()

            } catch is CancellationError {

                return

            } catch {

                guard !Task.isCancelled,
                      let self = self else {

                    return
                }

                self.finishLoading()

                if let apiError = error as? APIError {

                    switch apiError {

                    case .sessionExpired, .sessionChanged:

                        self.appointments = []

                        self.filteredAppointments = []

                        self.dayStates = [:]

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

    // MARK: - FINALIZAR CARGA

    private func finishLoading() {

        isLoadingAppointments = false

        appointmentsTask = nil

        collectionView.refreshControl?.endRefreshing()
    }

    // MARK: - CITAS PRÓXIMAS

    private var upcomingAppointments: [AppointmentResponseModel] {

        let now = Date()

        return appointments.filter { appointment in

            let isActive =
                appointment.appointmentStatus == "PENDING"
                || appointment.appointmentStatus == "CONFIRMED"

            return isActive && appointment.finalHour > now
        }
    }

    // MARK: - ACTUALIZAR CALENDARIO Y LISTADO
  private func updateCalendarAndAppointments() {

      let upcoming = upcomingAppointments

      dayStates = [:]

      for appointment in upcoming {

          let components = calendar.dateComponents(
              [.year, .month, .day],
              from: appointment.startTime
          )

          dayStates[dateKey(components)] = .available
      }

      let monthComparison = calendar.compare(
          displayedMonth,
          to: Date(),
          toGranularity: .month
      )

      if monthComparison == .orderedAscending {

          selectedDate = nil
          filteredAppointments = []

          collectionView.reloadData()

          return
      }

      let monthlyAppointments = upcoming.filter {

          calendar.isDate(
              $0.startTime,
              equalTo: displayedMonth,
              toGranularity: .month
          )
      }

      if let selected = selectedDate {

          if case .available? = dayStates[dateKey(selected)] {

              // La fecha continúa teniendo citas.

          } else {

              selectedDate = nil
          }
      }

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

    // MARK: - IDENTIFICADOR DE FECHA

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

    private func showAppointmentsError(
        _ message: String
    ) {

        guard view.window != nil,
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

    // MARK: - CONFIGURE LAYOUT

    private func configureLayout() {

        let layout = UICollectionViewCompositionalLayout {

            [weak self] sectionIndex, _ in

            self?.createSection(
                section: sectionIndex
            )
        }

        collectionView.setCollectionViewLayout(
            layout,
            animated: false
        )
    }

    private func createSection(
        section: Int
    ) -> NSCollectionLayoutSection {

        switch SectionAppointment(rawValue: section) {

        // MARK: - CALENDAR SECTION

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

            let layoutSection = NSCollectionLayoutSection(
                group: group
            )

            layoutSection.contentInsets = NSDirectionalEdgeInsets(
                top: 15,
                leading: 16,
                bottom: 15,
                trailing: 16
            )

            return layoutSection

        // MARK: - APPOINTMENTS SECTION

        case .appointments, .none:

            let item = NSCollectionLayoutItem(

                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .estimated(200)
                )
            )

            let group = NSCollectionLayoutGroup.vertical(

                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .estimated(200)
                ),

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

            let layoutSection = NSCollectionLayoutSection(
                group: group
            )

            layoutSection.interGroupSpacing = 10

            layoutSection.contentInsets = NSDirectionalEdgeInsets(
                top: 8,
                leading: 16,
                bottom: 24,
                trailing: 16
            )

            layoutSection.boundarySupplementaryItems = [
                header
            ]

            return layoutSection
        }
    }
  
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
              cell as? ListClientsAppointmentsCollectionViewCell else {

              continue
          }

          let wasHidden = appointmentCell.loginMeetBtn.isHidden

          appointmentCell.updateConferenceButton()

          if wasHidden != appointmentCell.loginMeetBtn.isHidden {

              collectionView.collectionViewLayout
                  .invalidateLayout()
          }
      }
  }
}

// MARK: - COLLECTION VIEW DATA SOURCE

extension AppointmentNavItemCollectionViewController: UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        SectionAppointment.allCases.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {

        switch SectionAppointment(rawValue: section) {

        case .calendar:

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

        switch SectionAppointment(rawValue: indexPath.section) {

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

        // MARK: - LISTA DE CITAS

        case .appointments:

            guard let cell = collectionView.dequeueReusableCell(

                withReuseIdentifier:
                    ListClientsAppointmentsCollectionViewCell.identifier,

                for: indexPath

            ) as? ListClientsAppointmentsCollectionViewCell else {

                return UICollectionViewCell()
            }

            let appointment = filteredAppointments[indexPath.item]

            cell.layer.cornerRadius = 12

            cell.layer.borderColor = UIColor.systemGray4.cgColor

            cell.layer.borderWidth = 1

            cell.backgroundColor = .white

            cell.delegate = self

            cell.configure(with: appointment)

            return cell

        case .none:

            return UICollectionViewCell()
        }
    }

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
            showsHistory: false
        )

        return header
    }
}

// MARK: - CALENDAR DELEGATE

extension AppointmentNavItemCollectionViewController: CalendarCollectionViewCellDelegate {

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
    }
}

// MARK: - APPOINTMENT CELL DELEGATE

extension AppointmentNavItemCollectionViewController: ListClientsAppointmentsCollectionViewCellDelegate {
  func didTapOnCancelAppointmentBtn(ppointmentId: Int) {
    // Pendiente de implementar.
  }
  
  func didTapOnRescheduleAppointmentBtn(appointmentId: Int) {
    // Pendiente de implementar.
  }
  
  func didTapOnScheduleANewAppointmentBtn(appointmentId: Int) {
    // Pendiente de implementar.
  }

}
