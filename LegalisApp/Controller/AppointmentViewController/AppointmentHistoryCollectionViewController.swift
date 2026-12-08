//
//  AppointmentHistoryCollectionViewController.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 8/12/26.
//

import UIKit

// MARK: - FILTROS DEL HISTORIAL

private enum AppointmentHistoryFilter: Int {
    case all = 0
    case concluded = 1
    case cancelled = 2
}

// MARK: - HISTORIAL DE CITAS

@MainActor
final class AppointmentHistoryCollectionViewController:
    CoreCollectionViewController {

    weak var coordinator: AppointmentClientCoordinator?

    // MARK: - PROPIEDADES

    private var appointments: [AppointmentResponseModel] = []

    private var filteredAppointments: [AppointmentResponseModel] = []

    private var appointmentsTask: Task<Void, Never>?

    private var isLoadingAppointments = false

    private var loadingError: String?

    private var selectedFilter: AppointmentHistoryFilter = .all

    // MARK: - FILTROS

    private let filterControl: UISegmentedControl = {

        let control = UISegmentedControl(
            items: [
                "Todas",
                "Finalizadas",
                "Canceladas"
            ]
        )

        control.selectedSegmentIndex = 0

        control.selectedSegmentTintColor = UIColor(
            red: 0,
            green: 0.137,
            blue: 0.295,
            alpha: 1
        )

        control.setTitleTextAttributes(
            [
                .foregroundColor: UIColor.white
            ],
            for: .selected
        )

        control.translatesAutoresizingMaskIntoConstraints = false

        return control
    }()

    // MARK: - ESTADO VACÍO

    private let emptyStateLabel: UILabel = {

        let label = UILabel()

        label.font = UIFont(
            name: "Inter-Regular",
            size: 15
        ) ?? .systemFont(ofSize: 15)

        label.textColor = .secondaryLabel

        label.textAlignment = .center

        label.numberOfLines = 0

        label.translatesAutoresizingMaskIntoConstraints = false

        label.isHidden = true

        return label
    }()

    private let loadingIndicator = UIActivityIndicatorView(
        style: .medium
    )

    // MARK: - VIEW DID LOAD

    override func viewDidLoad() {

        super.viewDidLoad()

        view.backgroundColor = .systemGray6

        collectionView.backgroundColor = .systemGray6

        collectionView.alwaysBounceVertical = true

        configureNavigationBar()

        registerCells()

        configureLayout()

        configureFilters()

        configureEmptyState()

        configureRefreshControl()
    }

    // MARK: - VIEW WILL APPEAR

    override func viewWillAppear(_ animated: Bool) {

        super.viewWillAppear(animated)

        loadAppointments()
    }

    // MARK: - VIEW DID DISAPPEAR

    override func viewDidDisappear(_ animated: Bool) {

        super.viewDidDisappear(animated)

        appointmentsTask?.cancel()

        appointmentsTask = nil

        isLoadingAppointments = false

        loadingIndicator.stopAnimating()

        collectionView.refreshControl?.endRefreshing()
    }

    // MARK: - VIEW DID LAYOUT SUBVIEWS

    override func viewDidLayoutSubviews() {

        super.viewDidLayoutSubviews()

        let collectionTop = filterControl.frame.maxY + 12

        collectionView.frame = CGRect(
            x: 0,
            y: collectionTop,
            width: view.bounds.width,
            height: max(
                0,
                view.bounds.height - collectionTop
            )
        )
    }

    // MARK: - NAVIGATION BAR

    private func configureNavigationBar() {

        navigationItem.title = "Historial de citas"

        navigationItem.largeTitleDisplayMode = .never

        navigationItem.backButtonTitle = "Volver"
    }

    // MARK: - REGISTER CELLS

    private func registerCells() {

        collectionView.register(
            ListClientsAppointmentsCollectionViewCell.self,
            forCellWithReuseIdentifier:
                ListClientsAppointmentsCollectionViewCell.identifier
        )
    }

    // MARK: - CONFIGURAR FILTROS

    private func configureFilters() {

        filterControl.addTarget(
            self,
            action: #selector(filterDidChange),
            for: .valueChanged
        )

        view.addSubview(filterControl)

        NSLayoutConstraint.activate([

            filterControl.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 12
            ),

            filterControl.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            filterControl.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            ),

            filterControl.heightAnchor.constraint(
                equalToConstant: 36
            )
        ])
    }

    // MARK: - CONFIGURAR ESTADO VACÍO

    private func configureEmptyState() {

        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false

        loadingIndicator.hidesWhenStopped = true

        view.addSubview(emptyStateLabel)

        view.addSubview(loadingIndicator)

        NSLayoutConstraint.activate([

            emptyStateLabel.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),

            emptyStateLabel.centerYAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.centerYAnchor
            ),

            emptyStateLabel.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 32
            ),

            emptyStateLabel.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -32
            ),

            loadingIndicator.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),

            loadingIndicator.centerYAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.centerYAnchor
            )
        ])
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

    // MARK: - CONSULTAR HISTORIAL

    private func loadAppointments() {

        guard !isLoadingAppointments else {

            return
        }

        guard let clientId = SessionManager.shared.clientId else {

            appointments = []

            filteredAppointments = []

            loadingError = "No hay una sesión de cliente activa."

            collectionView.refreshControl?.endRefreshing()

            collectionView.reloadData()

            updateEmptyState()

            return
        }

        let sessionIdentifier =
            SessionManager.shared.sessionIdentifier

        isLoadingAppointments = true

        loadingError = nil

        emptyStateLabel.isHidden = true

        if appointments.isEmpty {

            loadingIndicator.startAnimating()
        }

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
                      SessionManager.shared.clientId == clientId else {

                    self.appointments = []

                    self.filteredAppointments = []

                    self.finishLoading()

                    self.applyFilter()

                    return
                }

                // Conservar exclusivamente las citas
                // finalizadas y canceladas del cliente.

                self.appointments = response.filter {

                    $0.idClient == clientId &&

                    (
                        $0.appointmentStatus == "CONCLUDED" ||

                        $0.appointmentStatus == "CANCELLED"
                    )
                }

                self.appointments.sort {

                    $0.startTime > $1.startTime
                }

                self.finishLoading()

                self.applyFilter()

            } catch is CancellationError {

                guard !Task.isCancelled else {

                    return
                }

                self?.finishLoading()

                self?.updateEmptyState()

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

                        self.collectionView.reloadData()

                        self.updateEmptyState()

                        return

                    default:

                        break
                    }
                }

                self.loadingError = error.localizedDescription

                self.updateEmptyState()

                self.showHistoryError(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - FINALIZAR CARGA

    private func finishLoading() {

        isLoadingAppointments = false

        appointmentsTask = nil

        loadingIndicator.stopAnimating()

        collectionView.refreshControl?.endRefreshing()
    }

    // MARK: - CAMBIAR FILTRO

    @objc private func filterDidChange() {

        selectedFilter = AppointmentHistoryFilter(
            rawValue: filterControl.selectedSegmentIndex
        ) ?? .all

        applyFilter()
    }

    // MARK: - FILTRAR CITAS

    private func applyFilter() {

        switch selectedFilter {

        case .all:

            filteredAppointments = appointments

        case .concluded:

            filteredAppointments = appointments.filter {

                $0.appointmentStatus == "CONCLUDED"
            }

        case .cancelled:

            filteredAppointments = appointments.filter {

                $0.appointmentStatus == "CANCELLED"
            }
        }

        collectionView.reloadData()

        updateEmptyState()
    }

    // MARK: - ACTUALIZAR ESTADO VACÍO

    private func updateEmptyState() {

        if isLoadingAppointments {

            emptyStateLabel.isHidden = true

            return
        }

        guard filteredAppointments.isEmpty else {

            emptyStateLabel.isHidden = true

            return
        }

        if loadingError != nil {

            emptyStateLabel.text =
                "No se pudo consultar el historial de citas."

            emptyStateLabel.isHidden = false

            return
        }

        switch selectedFilter {

        case .all:

            emptyStateLabel.text =
                "Todavía no tienes citas en tu historial."

        case .concluded:

            emptyStateLabel.text =
                "Todavía no tienes citas finalizadas."

        case .cancelled:

            emptyStateLabel.text =
                "No tienes citas canceladas."
        }

        emptyStateLabel.isHidden = false
    }

    // MARK: - MOSTRAR ERROR

    private func showHistoryError(_ message: String) {

        guard viewIfLoaded?.window != nil,

              presentedViewController == nil else {

            return
        }

        let alert = UIAlertController(
            title: "No se pudo consultar el historial",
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

        let layout = UICollectionViewCompositionalLayout(
            section: section
        )

        collectionView.setCollectionViewLayout(
            layout,
            animated: false
        )
    }
}

// MARK: - COLLECTION VIEW DATA SOURCE

extension AppointmentHistoryCollectionViewController:
    UICollectionViewDelegateFlowLayout {

    override func numberOfSections(
        in collectionView: UICollectionView
    ) -> Int {

        return 1
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        numberOfItemsInSection section: Int
    ) -> Int {

        return filteredAppointments.count
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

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

        cell.configure(
            with: appointment,
            displayMode: .history
        )

        return cell
    }
}

// MARK: - APPOINTMENT CELL DELEGATE

extension AppointmentHistoryCollectionViewController:
    ListClientsAppointmentsCollectionViewCellDelegate {

    func didTapOnCancelAppointmentBtn(
        appointmentId: Int
    ) {

        // Las citas del historial no se pueden cancelar.
    }

    func didTapOnRescheduleAppointmentBtn(
        appointmentId: Int
    ) {

        // Las citas del historial no se pueden reagendar.
    }

    func didTapOnScheduleANewAppointmentBtn(
        appointmentId: Int
    ) {

        guard !isLoadingAppointments,

              let clientId = SessionManager.shared.clientId,

              let appointment = appointments.first(where: {

                  $0.idAppointment == appointmentId &&

                  $0.idClient == clientId

              }) else {

            return
        }

        coordinator?.goToSelectDate(
            lawyerId: appointment.idLawyer
        )
    }
}

