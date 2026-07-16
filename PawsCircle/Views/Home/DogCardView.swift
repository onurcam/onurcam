import SwiftUI

/// A dog on the home screen: photo, name, the viewer's role, and the next gap.
struct DogCardView: View {
    let item: DogListItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DogPhotoView(dog: item.dog, height: 170)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.dog.name)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    if let breed = item.dog.breed, !breed.isEmpty {
                        Text(breed)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                StatusBadge(
                    text: roleText,
                    color: item.membership.role == .owner ? PawTheme.accent : PawTheme.covered
                )
            }

            gapLine
        }
        .pawCard()
        .accessibilityElement(children: .combine)
    }

    private var roleText: String {
        switch (item.membership.role, item.membership.status) {
        case (.owner, _): return "Owner"
        case (.helper, .pending): return "Awaiting approval"
        case (.helper, _): return "Helper"
        }
    }

    @ViewBuilder
    private var gapLine: some View {
        if let gap = item.nextGap {
            Label {
                Text("Needs cover \(PawFormat.range(gap))")
                    .font(.footnote.weight(.semibold))
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .foregroundStyle(PawTheme.uncovered)
        } else {
            Label {
                Text("All care dates covered")
                    .font(.footnote.weight(.medium))
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .foregroundStyle(PawTheme.covered)
        }
    }
}

#Preview {
    DogCardView(item: DogListItem(
        dog: MockServices.sampleDog,
        membership: Membership(
            id: "m", uid: "m", role: .owner, relationship: .owner, relationshipNote: nil,
            status: .approved, displayName: "Onur Cam", photoURL: nil, inviteCode: nil, joinedAt: .now
        ),
        nextGap: Date.now...Date.now.addingTimeInterval(86400 * 4)
    ))
    .padding()
    .background(PawTheme.background)
}
