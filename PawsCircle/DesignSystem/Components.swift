import SwiftUI

/// Circular avatar: remote photo when available, warm initials disc otherwise.
struct AvatarView: View {
    let name: String
    let photoURL: String?
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let photoURL, let url = URL(string: photoURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        initialsDisc
                    }
                }
            } else {
                initialsDisc
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first.map(String.init) }
        return letters.isEmpty ? "?" : letters.joined().uppercased()
    }

    private var initialsDisc: some View {
        ZStack {
            Circle().fill(PawTheme.accent.opacity(0.2))
            Text(initials)
                .font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
                .foregroundStyle(PawTheme.accent)
        }
    }
}

/// Large rounded dog photo — the hero element of the app.
struct DogPhotoView: View {
    let dog: Dog
    var height: CGFloat = 220
    var cornerRadius: CGFloat = PawTheme.corner

    var body: some View {
        Group {
            if let photoURL = dog.photoURL, let url = URL(string: photoURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityLabel("Photo of \(dog.name)")
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(PawTheme.accent.opacity(0.15))
            Image(systemName: "pawprint.fill")
                .font(.system(size: height * 0.3))
                .foregroundStyle(PawTheme.accent.opacity(0.6))
        }
    }
}

/// Small rounded status chip, e.g. "Pending", "Confirmed", "Needs cover".
struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .fontDesign(.rounded)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.16), in: Capsule())
            .foregroundStyle(color)
    }
}

/// The trust-signal chip: how a member knows the dog.
struct RelationshipBadge: View {
    let membership: Membership

    var body: some View {
        Label(membership.relationshipDisplay, systemImage: icon)
            .font(.caption.weight(.medium))
            .fontDesign(.rounded)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(PawTheme.accent.opacity(0.12), in: Capsule())
            .foregroundStyle(PawTheme.accent)
            .accessibilityLabel("Relationship: \(membership.relationshipDisplay)")
    }

    private var icon: String {
        switch membership.relationship {
        case .owner: return "house.fill"
        case .ownerFriend, .partnerFriend: return "person.2.fill"
        case .ownerFamily: return "heart.fill"
        case .metBefore: return "pawprint.fill"
        case .professional: return "briefcase.fill"
        case .other: return "person.fill.questionmark"
        }
    }
}

/// Friendly empty state with an icon, message, and optional action.
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 44))
                .foregroundStyle(PawTheme.accent.opacity(0.6))
            Text(title)
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .combine)
    }
}
