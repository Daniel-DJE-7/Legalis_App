//
//  CalendarCollectionViewCell.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 24/6/26.
//

import UIKit

protocol CalendarCollectionViewCellDelegate: AnyObject {

    func calendar(
        cell: CalendarCollectionViewCell,
        didSelect date: DateComponents?
    )

    func calendar(
        cell: CalendarCollectionViewCell,
        didChangeMonth date: Date
    )
}

enum CalendarDayState {
    case available
    case unavailable
    case holiday
}

enum CalendarDisplayMode {
    case lawyerAvailability
    case clientAppointments
}

final class CalendarCollectionViewCell: UICollectionViewCell {

    static let identifier = "CalendarCollectionViewCell"

    weak var delegate: CalendarCollectionViewCellDelegate?

    // MARK: - PROPIEDADES

    private let calendar: Calendar = {

        var calendar = Calendar(identifier: .gregorian)

        calendar.timeZone = TimeZone(
            identifier: "America/Bogota"
        )!

        calendar.firstWeekday = 2

        return calendar
    }()

    private let navyBlue = UIColor(
        red: 0,
        green: 0.14,
        blue: 0.29,
        alpha: 1
    )

    private var displayedMonth = Date()

    private var selectedDate: DateComponents?

    private var dayStates: [String: CalendarDayState] = [:]

    private var displayMode: CalendarDisplayMode = .lawyerAvailability

    private let containerView = UIView()

    private let monthLabel = UILabel()

    private let previousButton = UIButton(type: .system)

    private let nextButton = UIButton(type: .system)

    private let daysStack = UIStackView()

    private let datesGrid = UIStackView()

    // MARK: - INITIALIZERS

    override init(frame: CGRect) {

        super.init(frame: frame)

        setupUI()

        renderCalendar()
    }

    required init?(coder: NSCoder) {

        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - SETUP UI

    private func setupUI() {

        containerView.backgroundColor = .white

        containerView.layer.cornerRadius = 12

        containerView.layer.borderWidth = 1

        containerView.layer.borderColor = UIColor.systemGray4.cgColor

        containerView.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(containerView)

        // MARK: - MONTH LABEL

        monthLabel.font = .systemFont(
            ofSize: 18,
            weight: .semibold
        )

        monthLabel.textAlignment = .center

        // MARK: - NAVIGATION BUTTONS

        previousButton.setImage(
            UIImage(systemName: "chevron.left"),
            for: .normal
        )

        nextButton.setImage(
            UIImage(systemName: "chevron.right"),
            for: .normal
        )

        previousButton.tintColor = navyBlue

        nextButton.tintColor = navyBlue

        previousButton.addTarget(
            self,
            action: #selector(previousMonth),
            for: .touchUpInside
        )

        nextButton.addTarget(
            self,
            action: #selector(nextMonth),
            for: .touchUpInside
        )

        // MARK: - HEADER STACK

        let headerStack = UIStackView(
            arrangedSubviews: [
                previousButton,
                monthLabel,
                nextButton
            ]
        )

        headerStack.axis = .horizontal

        headerStack.alignment = .center

        headerStack.distribution = .fill

        previousButton.widthAnchor.constraint(
            equalToConstant: 36
        ).isActive = true

        nextButton.widthAnchor.constraint(
            equalToConstant: 36
        ).isActive = true

        // MARK: - WEEKDAYS STACK

        daysStack.axis = .horizontal

        daysStack.distribution = .fillEqually

        for title in ["L", "M", "M", "J", "V", "S", "D"] {

            let label = UILabel()

            label.text = title

            label.font = .systemFont(
                ofSize: 13,
                weight: .medium
            )

            label.textColor = .secondaryLabel

            label.textAlignment = .center

            daysStack.addArrangedSubview(label)
        }

        // MARK: - DATES GRID

        datesGrid.axis = .vertical

        datesGrid.spacing = 4

        datesGrid.distribution = .fillEqually

        // MARK: - MAIN STACK

        let mainStack = UIStackView(
            arrangedSubviews: [
                headerStack,
                daysStack,
                datesGrid
            ]
        )

        mainStack.axis = .vertical

        mainStack.spacing = 14

        mainStack.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(mainStack)

        // MARK: - CONSTRAINTS

        NSLayoutConstraint.activate([

            containerView.topAnchor.constraint(
                equalTo: contentView.topAnchor
            ),

            containerView.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor
            ),

            containerView.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor
            ),

            containerView.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor
            ),

            mainStack.topAnchor.constraint(
                equalTo: containerView.topAnchor,
                constant: 16
            ),

            mainStack.leadingAnchor.constraint(
                equalTo: containerView.leadingAnchor,
                constant: 12
            ),

            mainStack.trailingAnchor.constraint(
                equalTo: containerView.trailingAnchor,
                constant: -12
            ),

            mainStack.bottomAnchor.constraint(
                equalTo: containerView.bottomAnchor,
                constant: -16
            ),

            daysStack.heightAnchor.constraint(
                equalToConstant: 24
            )
        ])
    }

    // MARK: - CONFIGURE

    func configure(
        month: Date,
        selectedDate: DateComponents?,
        dayStates: [String: CalendarDayState],
        displayMode: CalendarDisplayMode = .lawyerAvailability
    ) {

        displayedMonth = month

        self.selectedDate = selectedDate

        self.dayStates = dayStates

        self.displayMode = displayMode

        renderCalendar()
    }

    // MARK: - RENDER CALENDAR

    private func renderCalendar() {

        let formatter = DateFormatter()

        formatter.timeZone = calendar.timeZone

        formatter.locale = Locale(identifier: "es_CO")

        formatter.dateFormat = "LLLL yyyy"

        monthLabel.text = formatter
            .string(from: displayedMonth)
            .capitalized

        // Eliminar las filas del calendario anterior.

        datesGrid.arrangedSubviews.forEach {

            datesGrid.removeArrangedSubview($0)

            $0.removeFromSuperview()
        }

        // Obtener los días del mes visible.

        guard let monthInterval = calendar.dateInterval(
            of: .month,
            for: displayedMonth
        ),

        let dayRange = calendar.range(
            of: .day,
            in: .month,
            for: displayedMonth
        ) else {

            return
        }

        let firstWeekday = calendar.component(
            .weekday,
            from: monthInterval.start
        )

        let leadingEmptyDays = (firstWeekday + 5) % 7

        let totalCells = leadingEmptyDays + dayRange.count

        let rowCount = (totalCells + 6) / 7

        // Construir las filas del calendario.

        for rowIndex in 0..<rowCount {

            let row = UIStackView()

            row.axis = .horizontal

            row.distribution = .fillEqually

            row.spacing = 2

            for column in 0..<7 {

                let index = rowIndex * 7 + column

                let day = index - leadingEmptyDays + 1

                // Espacios vacíos antes y después del mes.

                if day < 1 || day > dayRange.count {

                    row.addArrangedSubview(UIView())

                    continue
                }

                let button = makeDayButton(day: day)

                row.addArrangedSubview(button)
            }

            datesGrid.addArrangedSubview(row)

            row.heightAnchor.constraint(
                equalToConstant: 38
            ).isActive = true
        }
    }

    // MARK: - CREATE DAY BUTTON

    private func makeDayButton(day: Int) -> UIButton {

        let button = UIButton(type: .system)

        button.tag = day

        button.layer.cornerRadius = 8

        button.clipsToBounds = true

        var dateComponents = calendar.dateComponents(
            [.year, .month],
            from: displayedMonth
        )

        dateComponents.day = day

        let key = dateKey(dateComponents)

        let state = dayStates[key] ?? .unavailable

        let isSelected =
            selectedDate?.year == dateComponents.year &&
            selectedDate?.month == dateComponents.month &&
            selectedDate?.day == day

        var textColor: UIColor = .label

        var backgroundColor: UIColor = .clear

        var fontWeight: UIFont.Weight = .regular

        var isEnabled = true

        var strikethrough = 0

        var underline = 0

        switch displayMode {

        // MARK: - CALENDARIO PARA RESERVAR CITAS

        case .lawyerAvailability:

            switch state {

            case .available:

                textColor = .label

                isEnabled = true

                // Resaltar únicamente fechas disponibles.

                if isSelected {

                    textColor = .systemBlue

                    backgroundColor = UIColor.systemBlue
                        .withAlphaComponent(0.12)

                    fontWeight = .semibold

                    underline = NSUnderlineStyle.single.rawValue
                }

            case .unavailable:

                textColor = .systemGray3

                isEnabled = false

                strikethrough = NSUnderlineStyle.single.rawValue

            case .holiday:

                textColor = .systemRed

                isEnabled = false
            }

        // MARK: - CALENDARIO DE MIS CITAS

        case .clientAppointments:

            switch state {

            case .available:

                // Día con una o varias citas.

                isEnabled = true

                backgroundColor = navyBlue
                    .withAlphaComponent(0.15)

                textColor = navyBlue

                fontWeight = .semibold

                // Día seleccionado por el cliente.

                if isSelected {

                    backgroundColor = navyBlue

                    textColor = .white
                }

            case .unavailable:

                // Día sin citas.

                isEnabled = false

                backgroundColor = .clear

                textColor = .systemGray3

                fontWeight = .regular
              
            case .holiday:
              // festivos

              isEnabled = false

              backgroundColor = .clear

              textColor = .systemRed

              fontWeight = .regular
            }
        }

        // MARK: - DAY BUTTON ATTRIBUTES

        let attributes: [NSAttributedString.Key: Any] = [

            .foregroundColor: textColor,

            .font: UIFont.systemFont(
                ofSize: 15,
                weight: fontWeight
            ),

            .underlineStyle: underline,

            .strikethroughStyle: strikethrough
        ]

        let attributedTitle = NSAttributedString(
            string: "\(day)",
            attributes: attributes
        )

        button.setAttributedTitle(
            attributedTitle,
            for: .normal
        )

        // Conservar los colores de las fechas deshabilitadas.

        button.setAttributedTitle(
            attributedTitle,
            for: .disabled
        )

        button.backgroundColor = backgroundColor

        button.isEnabled = isEnabled

        button.addTarget(
            self,
            action: #selector(dayTapped(_:)),
            for: .touchUpInside
        )

        return button
    }

    // MARK: - DATE KEY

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

    // MARK: - SELECT DAY

    @objc private func dayTapped(_ sender: UIButton) {

        guard sender.isEnabled else {
            return
        }

        var components = calendar.dateComponents(
            [.year, .month],
            from: displayedMonth
        )

        components.day = sender.tag

        // Verificar que el día continúa habilitado.

        guard case .available? = dayStates[dateKey(components)] else {
            return
        }

        // En Mis citas se puede deseleccionar el día
        // pulsándolo nuevamente.

        if displayMode == .clientAppointments,

           let currentDate = selectedDate,

           dateKey(currentDate) == dateKey(components) {

            selectedDate = nil

        } else {

            selectedDate = components
        }

        renderCalendar()

        delegate?.calendar(
            cell: self,
            didSelect: selectedDate
        )
    }

    // MARK: - PREVIOUS MONTH

    @objc private func previousMonth() {

        changeMonth(by: -1)
    }

    // MARK: - NEXT MONTH

    @objc private func nextMonth() {

        changeMonth(by: 1)
    }

    // MARK: - CHANGE MONTH

    private func changeMonth(by value: Int) {

        guard let newMonth = calendar.date(
            byAdding: .month,
            value: value,
            to: displayedMonth
        ) else {

            return
        }

        displayedMonth = newMonth

        // Limpiar el filtro al cambiar de mes en Mis citas.

        if displayMode == .clientAppointments {

            selectedDate = nil
        }

        renderCalendar()

        delegate?.calendar(
            cell: self,
            didChangeMonth: newMonth
        )
    }
}
