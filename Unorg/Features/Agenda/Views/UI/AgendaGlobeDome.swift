import SwiftUI

struct AgendaGlobeDome: View {
    struct Request: Equatable {
        let index: Int
        let token = UUID()
    }

    let days: [AgendaDay]
    let firstIndex: Int
    let displayedMonth: Date
    let request: Request?
    let onFocus: (Int) -> Void

    @State private var focus: CGPoint
    @State private var dragOrigin: CGPoint?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        days: [AgendaDay],
        firstIndex: Int,
        initialIndex: Int,
        displayedMonth: Date,
        request: Request?,
        onFocus: @escaping (Int) -> Void
    ) {
        self.days = days
        self.firstIndex = firstIndex
        self.displayedMonth = displayedMonth
        self.request = request
        self.onFocus = onFocus
        _focus = State(initialValue: Self.point(for: initialIndex))
    }

    var body: some View {
        GeometryReader { proxy in
            let radius = max(min(proxy.size.width * 0.46, (proxy.size.height - 48) / 2), 60)

            GlobeSurface(
                focus: focus,
                days: days,
                firstIndex: firstIndex,
                displayedMonth: displayedMonth,
                radius: radius,
                onSelect: { move(to: $0) }
            )
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(.rect)
            .gesture(dragGesture(radius: radius))
        }
        .clipped()
        .onChange(of: focusedIndex) { _, index in
            onFocus(index)
        }
        .onChange(of: request) { _, request in
            if let request {
                move(to: request.index)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(day(at: focusedIndex)?.date ?? .now, format: .dateTime.weekday(.wide).month(.wide).day().year()))
        .accessibilityValue(Text("^[\(day(at: focusedIndex)?.entries.count ?? 0) item](inflect: true)"))
        .accessibilityHint("Swipe up or down to change the day")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: move(to: focusedIndex + 1)
            case .decrement: move(to: focusedIndex - 1)
            @unknown default: break
            }
        }
    }

    private var focusedIndex: Int {
        Self.index(for: focus)
    }

    private func day(at index: Int) -> AgendaDay? {
        let offset = index - firstIndex
        return days.indices.contains(offset) ? days[offset] : nil
    }

    private func dragGesture(radius: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                let origin = dragOrigin ?? focus
                dragOrigin = origin
                focus = CGPoint(
                    x: Self.rubberBand(origin.x - value.translation.width / (radius * AgendaConstants.globeColumnAngle)),
                    y: origin.y - value.translation.height / (radius * AgendaConstants.globeRowAngle)
                )
            }
            .onEnded { value in
                let origin = dragOrigin ?? focus
                dragOrigin = nil
                let predicted = CGPoint(
                    x: origin.x - value.predictedEndTranslation.width / (radius * AgendaConstants.globeColumnAngle),
                    y: origin.y - value.predictedEndTranslation.height / (radius * AgendaConstants.globeRowAngle)
                )
                let column = Int(min(max(predicted.x, 0), 6).rounded())
                let week = Int(predicted.y.rounded())
                move(to: week * 7 + column)
            }
    }

    private func move(to index: Int) {
        let target = Self.point(for: index)
        guard abs(target.y - focus.y) <= CGFloat(AgendaConstants.globeAnimatedJumpWeeks) else {
            focus = target
            return
        }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.45, bounce: 0.15)) {
            focus = target
        }
    }

    static func week(of index: Int) -> Int {
        Int((Double(index) / 7).rounded(.down))
    }

    static func column(of index: Int) -> Int {
        ((index % 7) + 7) % 7
    }

    private static func point(for index: Int) -> CGPoint {
        CGPoint(x: CGFloat(column(of: index)), y: CGFloat(week(of: index)))
    }

    private static func index(for point: CGPoint) -> Int {
        Int(point.y.rounded()) * 7 + Int(min(max(point.x, 0), 6).rounded())
    }

    private static func rubberBand(_ x: CGFloat) -> CGFloat {
        if x < 0 { return x / 3 }
        if x > 6 { return 6 + (x - 6) / 3 }
        return x
    }
}

private struct GlobeSurface: View, Animatable {
    var focus: CGPoint
    let days: [AgendaDay]
    let firstIndex: Int
    let displayedMonth: Date
    let radius: CGFloat
    let onSelect: (Int) -> Void

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(focus.x, focus.y) }
        set { focus = CGPoint(x: newValue.first, y: newValue.second) }
    }

    var body: some View {
        let focusedIndex = Int(focus.y.rounded()) * 7 + Int(min(max(focus.x, 0), 6).rounded())
        let tileSize = CGSize(
            width: radius * AgendaConstants.globeColumnAngle * 0.92,
            height: radius * AgendaConstants.globeRowAngle * 0.92
        )

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.accentColor.opacity(0.14), Color.accentColor.opacity(0.03)],
                        center: .center,
                        startRadius: 0,
                        endRadius: radius * 1.1
                    )
                )
                .frame(width: radius * 2.15, height: radius * 2.15)

            weekdayLabels

            ForEach(Array(days.enumerated()), id: \.element.id) { offset, day in
                tile(day, index: firstIndex + offset, focusedIndex: focusedIndex, size: tileSize)
            }
        }
    }

    private var weekdayLabels: some View {
        let calendar = Calendar.current
        let symbols = calendar.veryShortStandaloneWeekdaySymbols

        return ForEach(0..<7, id: \.self) { column in
            let longitude = (CGFloat(column) - focus.x) * AgendaConstants.globeColumnAngle
            Text(symbols[(calendar.firstWeekday - 1 + column) % 7])
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .opacity(max(cos(longitude), 0))
                .offset(x: radius * sin(longitude), y: -radius - 18)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func tile(_ day: AgendaDay, index: Int, focusedIndex: Int, size: CGSize) -> some View {
        let longitude = (CGFloat(AgendaGlobeDome.column(of: index)) - focus.x) * AgendaConstants.globeColumnAngle
        let latitude = (focus.y - CGFloat(AgendaGlobeDome.week(of: index))) * AgendaConstants.globeRowAngle
        let depth = cos(latitude) * cos(longitude)

        if abs(latitude) < .pi / 2, depth > 0.12 {
            AgendaGlobeTile(
                day: day,
                isFocused: index == focusedIndex,
                isInMonth: Calendar.current.isDate(day.date, equalTo: displayedMonth, toGranularity: .month),
                showsChips: depth > 0.85
            )
            .frame(width: size.width, height: size.height)
            .rotation3DEffect(.radians(latitude), axis: (x: 1, y: 0, z: 0))
            .rotation3DEffect(.radians(longitude), axis: (x: 0, y: 1, z: 0))
            .brightness(-(1 - depth) * 0.2)
            .opacity(min((depth - 0.12) / 0.25, 1))
            .offset(x: radius * cos(latitude) * sin(longitude), y: -radius * sin(latitude))
            .zIndex(depth)
            .onTapGesture { onSelect(index) }
        }
    }
}
