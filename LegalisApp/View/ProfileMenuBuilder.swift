//
//  ProfileMenuBuilder.swift
//  LegalisApp
//
//  Created by Daniel Figueredo on 30/11/26.
//

import UIKit

@MainActor
enum ProfileMenuBuilder {

    static func makeMenu(onProfileSelected: @escaping (Int) -> Void) -> UIMenu {

        let session = SessionManager.shared

        let actions: [UIAction] = session.profiles.map { profile in

            let user = profile.user

            let isLawyer = user.accountType == "lawyer"

            let isActive = session.currentUser?.id == user.id

            let isPrimary = session.primaryUserId == user.id

            let title = isLawyer
                ? "Perfil abogado"
                : "Perfil cliente"

            let subtitle = isPrimary ? "Perfil principal" : "Perfil secundario"

            return UIAction(
                title: title,
                subtitle: subtitle,
                image: UIImage(systemName: isLawyer ? "briefcase" : "person"),
                attributes: isActive ? .disabled : [],
                state: isActive ? .on : .off ) { _ in

                onProfileSelected(user.id)

            }

        }

        return UIMenu(
            title: "Mis perfiles",
            children: actions
        )

    }

}
