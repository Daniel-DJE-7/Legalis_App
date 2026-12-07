//
//  APIEndpoint.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 9/11/26.
//

import Foundation

enum APIEndopoint {

    static let baseURL = "http://127.0.0.1:8000"
    static let users = "\(baseURL)/users/"
    static let login = "\(baseURL)/users/login"
    static let createProfile = "\(baseURL)/users/profiles"
    static let appointments = "\(baseURL)/appointments/"
    static let payments = "\(baseURL)/payments/"
    static let lawyers = "\(baseURL)/lawyers/"
    static let clients = "\(baseURL)/clients/"
    static func lawyerAvailability(lawyerId: Int, date: String) -> String {
        "\(baseURL)/lawyer-schedules/availability/\(lawyerId)?target_date=\(date)"
    }

    static func lawyerSchedules(lawyerId: Int) -> String {
        "\(baseURL)/lawyer-schedules/lawyer/\(lawyerId)"
    }
  
    static func colombianHolidays(year: Int, month: Int) -> String {
        return "\(baseURL)/lawyer-schedules/holidays/\(year)/\(month)"
    }
}
