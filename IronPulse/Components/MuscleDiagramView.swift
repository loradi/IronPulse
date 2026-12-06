import SwiftUI

enum DiagramZone: CaseIterable {
    case shoulders, chest, arms, core, legs
}

private extension MuscleGroup {
    var diagramZone: DiagramZone {
        switch self {
        case .shoulders: return .shoulders
        case .chest, .back: return .chest
        case .arms, .biceps, .triceps: return .arms
        case .core: return .core
        case .legs, .glutes, .calves: return .legs
        case .fullBody: return .chest
        }
    }
}

func zones(primary: MuscleGroup, secondary: [MuscleGroup]) -> (highlighted: Set<DiagramZone>, dimmed: Set<DiagramZone>) {
    if primary == .fullBody {
        return (Set(DiagramZone.allCases), [])
    }
    let highlighted: Set<DiagramZone> = [primary.diagramZone]
    let dimmed = Set(secondary.map(\.diagramZone)).subtracting(highlighted)
    return (highlighted, dimmed)
}

struct MuscleDiagramView: View {
    let primary: MuscleGroup
    let secondary: [MuscleGroup]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(anatomyTitle)
                .font(.wwHeadline)

            HStack(alignment: .top, spacing: Spacing.lg) {
                AnatomyBodyView(side: .front, primary: primary, secondary: secondary)
                AnatomyBodyView(side: .back, primary: primary, secondary: secondary)
            }
            .frame(maxWidth: .infinity)

            HStack(spacing: Spacing.md) {
                legend(color: .ironDanger, title: primaryTitle)
                legend(color: .ironDanger.opacity(0.42), title: secondaryTitle)
            }
            .font(.wwCaption)
            .foregroundStyle(Color.ironTextSecondary)
        }
        .ironCard()
    }

    private func legend(color: Color, title: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(title)
        }
    }

    private var anatomyTitle: String {
        String(localized: "exercise.anatomy.title", defaultValue: "Muscles activated", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var primaryTitle: String {
        String(localized: "exercise.anatomy.primary", defaultValue: "Primary", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }

    private var secondaryTitle: String {
        String(localized: "exercise.anatomy.secondary", defaultValue: "Secondary", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
    }
}

private enum AnatomySide {
    case front
    case back

    var title: String {
        switch self {
        case .front:
            String(localized: "exercise.anatomy.front", defaultValue: "Front", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        case .back:
            String(localized: "exercise.anatomy.back", defaultValue: "Back", bundle: AppLanguage.current.bundle, locale: AppLanguage.current.locale)
        }
    }
}

private enum AnatomyRegion {
    case shoulders, chest, back, biceps, triceps, core, quads, hamstrings, glutes, calves

    func matches(_ group: MuscleGroup) -> Bool {
        switch self {
        case .shoulders: group == .shoulders || group == .fullBody
        case .chest: group == .chest || group == .fullBody
        case .back: group == .back || group == .fullBody
        case .biceps: group == .biceps || group == .arms || group == .fullBody
        case .triceps: group == .triceps || group == .arms || group == .fullBody
        case .core: group == .core || group == .fullBody
        case .quads, .hamstrings: group == .legs || group == .fullBody
        case .glutes: group == .glutes || group == .fullBody
        case .calves: group == .calves || group == .legs || group == .fullBody
        }
    }
}

private struct AnatomyBodyView: View {
    let side: AnatomySide
    let primary: MuscleGroup
    let secondary: [MuscleGroup]

    var body: some View {
        VStack(spacing: Spacing.xs) {
            AnatomyCanvas(side: side, primary: primary, secondary: secondary)
                .frame(width: 122, height: 210)
            Text(side.title)
                .font(.wwCaption)
                .foregroundStyle(Color.ironTextSecondary)
        }
    }
}

private struct AnatomyCanvas: View {
    let side: AnatomySide
    let primary: MuscleGroup
    let secondary: [MuscleGroup]

    var body: some View {
        Canvas { context, size in
            drawBaseBody(context: &context, size: size)
            switch side {
            case .front:
                drawFrontMuscles(context: &context, size: size)
            case .back:
                drawBackMuscles(context: &context, size: size)
            }
        }
        .accessibilityHidden(true)
    }

    private func color(for region: AnatomyRegion) -> Color {
        if region.matches(primary) { return .ironDanger }
        if secondary.contains(where: region.matches) { return .ironDanger.opacity(0.42) }
        return .ironBorder.opacity(0.75)
    }

    private func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, in size: CGSize) -> CGRect {
        CGRect(x: size.width * x / 120, y: size.height * y / 210, width: size.width * width / 120, height: size.height * height / 210)
    }

    private func fill(_ context: inout GraphicsContext, _ rect: CGRect, radius: CGFloat, color: Color) {
        context.fill(RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: rect), with: .color(color))
    }

    private func ellipse(_ context: inout GraphicsContext, _ rect: CGRect, color: Color) {
        context.fill(Path(ellipseIn: rect), with: .color(color))
    }

    private func drawBaseBody(context: inout GraphicsContext, size: CGSize) {
        let base = Color.ironCardElevated
        ellipse(&context, rect(47, 6, 26, 26, in: size), color: base)
        fill(&context, rect(53, 28, 14, 11, in: size), radius: 5, color: base)

        var torso = Path()
        torso.move(to: CGPoint(x: size.width * 28 / 120, y: size.height * 45 / 210))
        torso.addQuadCurve(to: CGPoint(x: size.width * 92 / 120, y: size.height * 45 / 210), control: CGPoint(x: size.width * 60 / 120, y: size.height * 34 / 210))
        torso.addQuadCurve(to: CGPoint(x: size.width * 77 / 120, y: size.height * 124 / 210), control: CGPoint(x: size.width * 87 / 120, y: size.height * 89 / 210))
        torso.addLine(to: CGPoint(x: size.width * 43 / 120, y: size.height * 124 / 210))
        torso.addQuadCurve(to: CGPoint(x: size.width * 28 / 120, y: size.height * 45 / 210), control: CGPoint(x: size.width * 33 / 120, y: size.height * 89 / 210))
        context.fill(torso, with: .color(base))

        fill(&context, rect(14, 49, 14, 77, in: size), radius: 7, color: base)
        fill(&context, rect(92, 49, 14, 77, in: size), radius: 7, color: base)
        fill(&context, rect(38, 120, 20, 81, in: size), radius: 9, color: base)
        fill(&context, rect(62, 120, 20, 81, in: size), radius: 9, color: base)
    }

    private func drawFrontMuscles(context: inout GraphicsContext, size: CGSize) {
        let shoulderColor = color(for: .shoulders)
        ellipse(&context, rect(25, 43, 25, 23, in: size), color: shoulderColor)
        ellipse(&context, rect(70, 43, 25, 23, in: size), color: shoulderColor)

        let chestColor = color(for: .chest)
        ellipse(&context, rect(33, 63, 26, 23, in: size), color: chestColor)
        ellipse(&context, rect(61, 63, 26, 23, in: size), color: chestColor)

        let bicepsColor = color(for: .biceps)
        fill(&context, rect(15, 68, 12, 31, in: size), radius: 6, color: bicepsColor)
        fill(&context, rect(93, 68, 12, 31, in: size), radius: 6, color: bicepsColor)

        let coreColor = color(for: .core)
        for y in [91, 106] {
            fill(&context, rect(46, CGFloat(y), 12, 12, in: size), radius: 4, color: coreColor)
            fill(&context, rect(62, CGFloat(y), 12, 12, in: size), radius: 4, color: coreColor)
        }

        let quadsColor = color(for: .quads)
        fill(&context, rect(40, 130, 17, 48, in: size), radius: 8, color: quadsColor)
        fill(&context, rect(63, 130, 17, 48, in: size), radius: 8, color: quadsColor)

        let calvesColor = color(for: .calves)
        fill(&context, rect(41, 178, 15, 20, in: size), radius: 7, color: calvesColor)
        fill(&context, rect(64, 178, 15, 20, in: size), radius: 7, color: calvesColor)
    }

    private func drawBackMuscles(context: inout GraphicsContext, size: CGSize) {
        let shoulderColor = color(for: .shoulders)
        ellipse(&context, rect(25, 43, 25, 23, in: size), color: shoulderColor)
        ellipse(&context, rect(70, 43, 25, 23, in: size), color: shoulderColor)

        let backColor = color(for: .back)
        fill(&context, rect(34, 61, 52, 47, in: size), radius: 14, color: backColor)
        fill(&context, rect(47, 72, 26, 43, in: size), radius: 9, color: backColor.opacity(0.82))

        let tricepsColor = color(for: .triceps)
        fill(&context, rect(15, 68, 12, 31, in: size), radius: 6, color: tricepsColor)
        fill(&context, rect(93, 68, 12, 31, in: size), radius: 6, color: tricepsColor)

        let glutesColor = color(for: .glutes)
        ellipse(&context, rect(37, 119, 23, 25, in: size), color: glutesColor)
        ellipse(&context, rect(60, 119, 23, 25, in: size), color: glutesColor)

        let hamstringsColor = color(for: .hamstrings)
        fill(&context, rect(40, 142, 17, 37, in: size), radius: 8, color: hamstringsColor)
        fill(&context, rect(63, 142, 17, 37, in: size), radius: 8, color: hamstringsColor)

        let calvesColor = color(for: .calves)
        fill(&context, rect(41, 178, 15, 20, in: size), radius: 7, color: calvesColor)
        fill(&context, rect(64, 178, 15, 20, in: size), radius: 7, color: calvesColor)
    }
}
