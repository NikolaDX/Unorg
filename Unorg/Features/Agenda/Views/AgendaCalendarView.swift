import SwiftUI

struct AgendaCalendarView: View {
    let viewModel: AgendaScreen.ViewModel
    let onOpen: (NotesIndexService.Section) -> Void

    @State private var zoom: CGFloat = 1
    @State private var viewportState = ViewportState()
    @State private var position = ScrollPosition()
    @State private var isPickingMonth = false

    @ScaledMetric(relativeTo: .caption) private var chipHeight: CGFloat = 20
    @ScaledMetric(relativeTo: .callout) private var dayHeaderHeight: CGFloat = 26
    @ScaledMetric(relativeTo: .caption) private var weekdayHeaderHeight: CGFloat = 24

    var body: some View {
        let days = viewModel.monthGrid

        VStack(spacing: 0) {
            header

            Divider()

            GeometryReader { proxy in
                let viewport = proxy.size

                ScrollView([.horizontal, .vertical]) {
                    grid(days, size: CGSize(width: viewport.width * zoom, height: viewport.height * zoom), viewport: viewport)
                }
                .scrollPosition($position)
                .onScrollGeometryChange(for: CGPoint.self) { geometry in
                    geometry.contentOffset
                } action: { _, offset in
                    viewportState.scrollOffset = offset
                }
                .scrollIndicators(zoom > 1 ? .automatic : .hidden)
                .scrollBounceBehavior(.basedOnSize, axes: [.horizontal, .vertical])
                .modifier(PinchScale(state: viewportState))
                .clipped()
                .contentShape(.rect)
                .simultaneousGesture(magnifyGesture(viewport: viewport))
                .onTapGesture(count: 2) { location in
                    setZoom(zoom > 1 ? 1 : 2.5, around: location, viewport: viewport)
                }
                .accessibilityZoomAction { action in
                    let center = CGPoint(x: viewport.width / 2, y: viewport.height / 2)
                    switch action.direction {
                    case .zoomIn: setZoom(zoom * 1.5, around: center, viewport: viewport)
                    case .zoomOut: setZoom(zoom / 1.5, around: center, viewport: viewport)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                isPickingMonth = true
            } label: {
                HStack(spacing: 6) {
                    Text(viewModel.displayedMonth.formatted(.dateTime.month(.wide).year()))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.tint)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Choose a month and year")
            .popover(isPresented: $isPickingMonth) {
                MonthPicker(month: viewModel.displayedMonth) { date in
                    viewModel.showMonth(date)
                }
                .presentationCompactAdaptation(.popover)
            }

            Spacer()

            Group {
                Button("Previous Month", systemImage: "chevron.left") {
                    viewModel.moveMonth(by: -1)
                }
                Button("Next Month", systemImage: "chevron.right") {
                    viewModel.moveMonth(by: 1)
                }
            }
            .labelStyle(.iconOnly)
            .font(.title3.weight(.semibold))
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func grid(_ days: [AgendaDay], size: CGSize, viewport: CGSize) -> some View {
        let rows = max(days.count / 7, 1)
        let cellSize = CGSize(
            width: size.width / 7,
            height: max((size.height - weekdayHeaderHeight) / CGFloat(rows), dayHeaderHeight)
        )

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(days.prefix(7)) { day in
                    Text(day.date.formatted(.dateTime.weekday(zoom >= 2 ? .wide : .abbreviated)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(width: cellSize.width, height: weekdayHeaderHeight)
                }
            }

            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(Array(days[(row * 7)..<min(row * 7 + 7, days.count)].enumerated()), id: \.element.id) { column, day in
                        AgendaDayCell(
                            day: day,
                            isInMonth: viewModel.isInDisplayedMonth(day.date),
                            size: cellSize,
                            headerHeight: dayHeaderHeight,
                            chipHeight: chipHeight,
                            onToggle: { viewModel.toggle($0) },
                            onSelect: { viewModel.setTodo($0, for: $1) },
                            onOpen: { onOpen($0.task) },
                            onShowMore: {
                                showAll(of: day, row: row, column: column, cellSize: cellSize, viewport: viewport)
                            }
                        )
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func magnifyGesture(viewport: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                viewportState.anchor = value.startAnchor
                viewportState.scale = clamped(zoom * value.magnification) / zoom
            }
            .onEnded { value in
                let anchor = CGPoint(x: value.startAnchor.x * viewport.width, y: value.startAnchor.y * viewport.height)
                setZoom(zoom * value.magnification, around: anchor, viewport: viewport)
                viewportState.scale = 1
            }
    }

    private func showAll(of day: AgendaDay, row: Int, column: Int, cellSize: CGSize, viewport: CGSize) {
        let neededHeight = dayHeaderHeight + AgendaDayCell.padding * 2
            + CGFloat(day.entries.count) * (chipHeight + AgendaDayCell.spacing)
        let center = CGPoint(
            x: (CGFloat(column) + 0.5) * cellSize.width - viewportState.scrollOffset.x,
            y: weekdayHeaderHeight + (CGFloat(row) + 0.5) * cellSize.height - viewportState.scrollOffset.y
        )
        withAnimation(.smooth) {
            setZoom(zoom * neededHeight / cellSize.height, around: center, viewport: viewport)
        }
    }

    private func setZoom(_ proposed: CGFloat, around point: CGPoint, viewport: CGSize) {
        let newZoom = clamped(proposed)
        let scale = newZoom / zoom
        let scrollOffset = viewportState.scrollOffset
        let target = CGPoint(
            x: (scrollOffset.x + point.x) * scale - point.x,
            y: (scrollOffset.y + point.y) * scale - point.y
        )
        let maxOffset = CGPoint(x: viewport.width * (newZoom - 1), y: viewport.height * (newZoom - 1))
        zoom = newZoom
        Task {
            position.scrollTo(point: CGPoint(
                x: min(max(target.x, 0), maxOffset.x),
                y: min(max(target.y, 0), maxOffset.y)
            ))
        }
    }

    private func clamped(_ zoom: CGFloat) -> CGFloat {
        min(max(zoom, 1), AgendaConstants.maxCalendarZoom)
    }
}

@Observable
private final class ViewportState {
    var scale: CGFloat = 1
    var anchor = UnitPoint.center
    @ObservationIgnored var scrollOffset = CGPoint.zero
}

private struct PinchScale: ViewModifier {
    let state: ViewportState

    func body(content: Content) -> some View {
        content.scaleEffect(state.scale, anchor: state.anchor)
    }
}

#Preview {
    NavigationStack {
        AgendaCalendarView(viewModel: AgendaScreen.ViewModel(), onOpen: { _ in })
    }
}
