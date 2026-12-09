//
//  APICaller.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 9/11/26.
//

import Foundation

// MARK: - ERRORES DE LA API

enum APIError: LocalizedError {

    case invalidURL
    case invalidResponse
    case serverError(Int)
    case decodingError
    case networkError
    case encodingError
    case sessionExpired
    case sessionChanged
    case unauthorizedRole

    var errorDescription: String? {

        switch self {

        case .invalidURL:
            return "La dirección de la API no es válida."

        case .invalidResponse:
            return "La respuesta del servidor no es válida."

        case .serverError(let code):
            return "Error del servidor. Código: \(code)"

        case .decodingError:
            return "No se pudieron interpretar los datos recibidos."

        case .networkError:
            return "No fue posible conectar con el servidor."

        case .encodingError:
            return "No fue posible preparar los datos de la solicitud."

        case .sessionExpired:
            return "Tu sesión ha expirado. Debes iniciar sesión nuevamente."

        case .sessionChanged:
            return "El perfil o la sesión activa ha cambiado."

        case .unauthorizedRole:
            return "El perfil activo no tiene permiso para realizar esta operación."
        }
    }
}

// MARK: - NOTIFICACIONES DE AUTENTICACIÓN

extension Notification.Name {

    static let legalisSessionExpired = Notification.Name(
        "legalisSessionExpired"
    )
}

// MARK: - APICALLER

@MainActor
final class APICaller {

    static let shared = APICaller()

    private init() {}

    // MARK: - MÉTODOS HTTP

    private enum HTTPMethod: String {

        case get = "GET"
        case post = "POST"
        case patch = "PATCH"
        case put = "PUT"
        case delete = "DELETE"
    }

    // MARK: - CODIFICADOR JSON

    private func makeEncoder() -> JSONEncoder {

        let encoder = JSONEncoder()

        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601

        return encoder
    }

    // MARK: - DECODIFICADOR JSON

    private func makeDecoder() -> JSONDecoder {

        let decoder = JSONDecoder()

        decoder.keyDecodingStrategy = .convertFromSnakeCase

        decoder.dateDecodingStrategy = .custom { decoder in

            let container = try decoder.singleValueContainer()

            let value = try container.decode(String.self)

            let formatter = ISO8601DateFormatter()

            formatter.formatOptions = [
                .withInternetDateTime,
                .withFractionalSeconds
            ]

            if let date = formatter.date(from: value) {
                return date
            }

            formatter.formatOptions = [
                .withInternetDateTime
            ]

            if let date = formatter.date(from: value) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Fecha inválida: \(value)"
            )
        }

        return decoder
    }

    // MARK: - CODIFICAR CUERPO DE LA SOLICITUD

    private func encodeBody<T: Encodable>(
        _ body: T
    ) throws -> Data {

        do {

            return try makeEncoder().encode(body)

        } catch {

            throw APIError.encodingError
        }
    }

    // MARK: - PETICIÓN HTTP CENTRALIZADA

    private func performRequest<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        body: Data? = nil,
        requiresAuthentication: Bool = true,
        requiredRole: String? = nil,
        expectedStatusCode: Int? = nil,
        errorDomain: String = "LegalisApp.API",
        responseType: T.Type
    ) async throws -> T {

        guard let url = URL(string: endpoint) else {

            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)

        request.httpMethod = method.rawValue

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        if let body = body {

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            request.httpBody = body
        }

        let session = SessionManager.shared

        var requestSessionIdentifier: UUID?

        var requestUserId: Int?

        // Agregar JWT únicamente a las peticiones protegidas

        if requiresAuthentication {

            guard session.isAuthenticated,
                  let accessToken = session.accessToken,
                  !accessToken.isEmpty,
                  let currentUser = session.currentUser else {

                throw APIError.sessionExpired
            }

            if let requiredRole = requiredRole,
               currentUser.accountType != requiredRole {

                throw APIError.unauthorizedRole
            }

            requestSessionIdentifier = session.sessionIdentifier

            requestUserId = currentUser.id

            request.setValue(
                "Bearer \(accessToken)",
                forHTTPHeaderField: "Authorization"
            )
        }

        do {

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {

                throw APIError.invalidResponse
            }

            // Ignorar respuestas pertenecientes a otra sesión
            // o a un perfil que ya no está activo.

            if requiresAuthentication {

                guard session.sessionIdentifier ==
                        requestSessionIdentifier,
                      session.currentUser?.id ==
                        requestUserId else {

                    throw APIError.sessionChanged
                }
            }

            // Gestionar expiración del JWT

            if httpResponse.statusCode == 401,
               requiresAuthentication {

                // Invalidar inmediatamente todos los perfiles.

                session.logout()

                // Notificar al AppCoordinator.

                NotificationCenter.default.post(
                    name: .legalisSessionExpired,
                    object: nil
                )

                throw APIError.sessionExpired
            }

            // Validar código HTTP

            let isSuccessful: Bool

            if let expectedStatusCode = expectedStatusCode {

                isSuccessful = (
                    httpResponse.statusCode == expectedStatusCode
                )

            } else {

                isSuccessful = (
                    200...299
                ).contains(httpResponse.statusCode)
            }

            guard isSuccessful else {

                let message = extractServerError(from: data)

                if let message = message {

                    throw NSError(
                        domain: errorDomain,
                        code: httpResponse.statusCode,
                        userInfo: [
                            NSLocalizedDescriptionKey: message
                        ]
                    )
                }

                throw APIError.serverError(
                    httpResponse.statusCode
                )
            }

            // Decodificar respuesta

            return try makeDecoder().decode(
                responseType,
                from: data
            )

        } catch let error as APIError {

            throw error

        } catch is DecodingError {

            throw APIError.decodingError

        } catch let error as URLError {

            if error.code == .cancelled {

                throw CancellationError()
            }

            throw APIError.networkError

        } catch {

            throw error
        }
    }

    // MARK: - EXTRAER ERRORES DE FASTAPI

    private func extractServerError(
        from data: Data
    ) -> String? {

        guard let json = try? JSONSerialization.jsonObject(
            with: data
        ) as? [String: Any] else {

            return nil
        }

        // Errores HTTPException

        if let detail = json["detail"] as? String {

            return detail
        }

        // Errores de validación de Pydantic

        if let details = json["detail"] as? [[String: Any]] {

            let messages = details.compactMap { item -> String? in

                guard let message = item["msg"] as? String else {

                    return nil
                }

                let location = (
                    item["loc"] as? [Any] ?? []
                )
                .map { String(describing: $0) }
                .filter { $0 != "body" }
                .joined(separator: ".")

                return location.isEmpty
                    ? message
                    : "\(location): \(message)"
            }

            return messages.isEmpty
                ? nil
                : messages.joined(separator: "\n")
        }

        return nil
    }

    // ==========================================
    // AUTENTICACIÓN Y USUARIOS
    // ==========================================

    // MARK: - INICIAR SESIÓN

    func login(
        credentials: LoginRequestModel
    ) async throws -> LoginResponseModel {

        try await performRequest(
            endpoint: APIEndopoint.login,
            method: .post,
            body: try encodeBody(credentials),
            requiresAuthentication: false,
            expectedStatusCode: 200,
            errorDomain: "LegalisApp.Login",
            responseType: LoginResponseModel.self
        )
    }

    // MARK: - REGISTRAR USUARIO

    func registerUser(
        user: UserRegistrationModel
    ) async throws -> UserModel {

        try await performRequest(
            endpoint: APIEndopoint.users,
            method: .post,
            body: try encodeBody(user),
            requiresAuthentication: false,
            expectedStatusCode: 201,
            errorDomain: "LegalisApp.Registration",
            responseType: UserModel.self
        )
    }

    // MARK: - CONSULTAR USUARIOS

    func getUser() async throws -> [UserModel] {

        try await performRequest(
            endpoint: APIEndopoint.users,
            method: .get,
            requiresAuthentication: true,
            responseType: [UserModel].self
        )
    }

    // MARK: - AUTENTICACIÓN DESPUÉS DEL REGISTRO

    func authenticateRegisteredUser(
        user: UserModel,
        credentials: LoginRequestModel
    ) async throws -> AuthenticatedProfileModel {

        let response = try await login(
            credentials: credentials
        )

        guard response.primaryUserId == user.id,
              response.primaryAccountType == user.accountType else {

            throw APIError.invalidResponse
        }

        SessionManager.shared.startSession(
            with: response
        )

        guard let profile = SessionManager.shared.activeProfile,
              profile.user.id == user.id else {

            SessionManager.shared.logout()

            throw APIError.invalidResponse
        }

        return profile
    }

    // MARK: - CREAR SEGUNDO PERFIL

    func createSecondaryProfile(
        accountType: String,
        accessToken: String
    ) async throws -> AuthenticatedProfileModel {

        // Conservar la firma existente y verificar que el token
        // recibido corresponde al perfil activo.

        guard accessToken == SessionManager.shared.accessToken else {

            throw APIError.sessionChanged
        }

        let profileData = SecondaryProfileCreateModel(
            accountType: accountType
        )

        return try await performRequest(
            endpoint: APIEndopoint.createProfile,
            method: .post,
            body: try encodeBody(profileData),
            expectedStatusCode: 201,
            errorDomain: "LegalisApp.Profiles",
            responseType: AuthenticatedProfileModel.self
        )
    }

    // ==========================================
    // ABOGADOS Y DISPONIBILIDAD
    // ==========================================

    // MARK: - CONSULTAR ABOGADOS

    func getLawyers() async throws -> [LawyerResponseModel] {

        try await performRequest(
            endpoint: APIEndopoint.lawyers,
            method: .get,
            responseType: [LawyerResponseModel].self
        )
    }

    // MARK: - HORARIOS SEMANALES

    func getLawyerSchedules(
        lawyerId: Int
    ) async throws -> [LawyerScheduleModel] {

        try await performRequest(
            endpoint: APIEndopoint.lawyerSchedules(
                lawyerId: lawyerId
            ),
            method: .get,
            responseType: [LawyerScheduleModel].self
        )
    }

  // MARK: - DISPONIBILIDAD DEL ABOGADO

  func getLawyerAvailability(
      lawyerId: Int,
      date: String,
      excludeAppointmentId: Int? = nil
  ) async throws -> LawyerAvailabilityModel {

      try await performRequest(
          endpoint: APIEndopoint.lawyerAvailability(
              lawyerId: lawyerId,
              date: date,
              excludeAppointmentId: excludeAppointmentId
          ),
          method: .get,
          expectedStatusCode: 200,
          responseType: LawyerAvailabilityModel.self
      )
  }

    // ==========================================
    // CITAS
    // ==========================================

    // MARK: - CREAR CITA

    func createAppointment(
        appointment: AppointmentCreateModel
    ) async throws -> AppointmentResponseModel {

        try await performRequest(
            endpoint: APIEndopoint.appointments,
            method: .post,
            body: try encodeBody(appointment),
            requiredRole: "client",
            expectedStatusCode: 201,
            errorDomain: "LegalisApp.Appointments",
            responseType: AppointmentResponseModel.self
        )
    }

    // MARK: - CONSULTAR MIS CITAS

    func getAppointments() async throws -> [AppointmentResponseModel] {

        try await performRequest(
            endpoint: APIEndopoint.appointments,
            method: .get,
            expectedStatusCode: 200,
            errorDomain: "LegalisApp.Appointments",
            responseType: [AppointmentResponseModel].self
        )
    }

    // MARK: - ACTUALIZAR O REAGENDAR CITA

    func updateAppointment(
        appointmentId: Int,
        appointment: AppointmentUpdateModel
    ) async throws -> AppointmentResponseModel {

        try await performRequest(
            endpoint: APIEndopoint.appointments + "\(appointmentId)",
            method: .patch,
            body: try encodeBody(appointment),
            expectedStatusCode: 200,
            errorDomain: "LegalisApp.Appointments",
            responseType: AppointmentResponseModel.self
        )
    }
  
  // MARK: - REAGENDAR CITA

  func rescheduleAppointment(
      appointmentId: Int,
      startTime: Date
  ) async throws -> AppointmentResponseModel {

      guard SessionManager.shared.clientId != nil else {

          throw APIError.unauthorizedRole
      }

      let appointment = AppointmentUpdateModel(
          startTime: startTime
      )

      return try await updateAppointment(
          appointmentId: appointmentId,
          appointment: appointment
      )
  }

    // MARK: - CANCELAR CITA

    func cancelAppointment(
        appointmentId: Int
    ) async throws -> AppointmentResponseModel {

        let appointment = AppointmentUpdateModel(
            appointmentStatus: "CANCELLED"
        )

        return try await updateAppointment(
            appointmentId: appointmentId,
            appointment: appointment
        )
    }

  
  // MARK: - CONFIRMAR CITA

  func confirmAppointment(
      appointmentId: Int
  ) async throws -> AppointmentResponseModel {

      guard SessionManager.shared.lawyerId != nil else {
          throw APIError.unauthorizedRole
      }

      let appointment = AppointmentUpdateModel(
          appointmentStatus: "CONFIRMED"
      )

      return try await updateAppointment(
          appointmentId: appointmentId,
          appointment: appointment
      )
  }

  
    // MARK: - FINALIZAR CITA

    func concludeAppointment(
        appointmentId: Int
    ) async throws -> AppointmentResponseModel {

        guard SessionManager.shared.lawyerId != nil else {

            throw APIError.unauthorizedRole
        }

        let appointment = AppointmentUpdateModel(
            appointmentStatus: "CONCLUDED"
        )

        return try await updateAppointment(
            appointmentId: appointmentId,
            appointment: appointment
        )
    }

    // ==========================================
    // PAGOS
    // ==========================================

    // MARK: - REGISTRAR PAGO

    func registerPayment(
        payment: PaymentCreateModel
    ) async throws -> PaymentResponseModel {

        try await performRequest(
            endpoint: APIEndopoint.payments,
            method: .post,
            body: try encodeBody(payment),
            requiredRole: "client",
            expectedStatusCode: 201,
            errorDomain: "LegalisApp.Payments",
            responseType: PaymentResponseModel.self
        )
    }

  
  // MARK: - CONFIRMAR RECEPCIÓN DE EFECTIVO

  func confirmCashPayment(
      paymentId: Int
  ) async throws -> PaymentResponseModel {

      try await performRequest(
          endpoint: APIEndopoint.confirmCashPayment(
              paymentId: paymentId
          ),
          method: .patch,
          requiredRole: "lawyer",
          expectedStatusCode: 200,
          errorDomain: "LegalisApp.Payments",
          responseType: PaymentResponseModel.self
      )
  }

  
    // MARK: - CONSULTAR MIS PAGOS

    func getPayments() async throws -> [PaymentResponseModel] {

        try await performRequest(
            endpoint: APIEndopoint.payments,
            method: .get,
            expectedStatusCode: 200,
            errorDomain: "LegalisApp.Payments",
            responseType: [PaymentResponseModel].self
        )
    }

    // MARK: - CONSULTAR PAGO POR ID

    func getPayment(
        paymentId: Int
    ) async throws -> PaymentResponseModel {

        try await performRequest(
            endpoint: APIEndopoint.payments + "\(paymentId)",
            method: .get,
            expectedStatusCode: 200,
            errorDomain: "LegalisApp.Payments",
            responseType: PaymentResponseModel.self
        )
    }
  
  // MARK: - Festivos colombianos
  func getColombianHolidays(year: Int, month: Int) async throws -> [LawyerHolidayModel] {

      return try await performRequest(
          endpoint: APIEndopoint.colombianHolidays(
              year: year,
              month: month
          ),
          method: .get,
          expectedStatusCode: 200,
          responseType: [LawyerHolidayModel].self
      )
  }
}
