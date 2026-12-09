import SwiftUI

private struct Planet: Identifiable {
    let id: Int
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    let strength: CGFloat
    let tint: Color
}

private struct Point {
    var x: CGFloat
    var y: CGFloat
}

struct ContentView: View {
    @State private var angle: Double = 23
    @State private var power: Double = 0.72
    @State private var shotCount = 0
    @State private var activeShot: [Point] = []
    @State private var projectile: Point?
    @State private var isFiring = false
    @State private var hasWon = false
    @State private var showResult = false
    @State private var fieldSize = CGSize(width: 1000, height: 500)

    @State private var planets = [
        Planet(id: 0, x: 0.35, y: 0.36, radius: 0.052, strength: 0.48, tint: Color(red: 0.50, green: 0.72, blue: 0.96)),
        Planet(id: 1, x: 0.49, y: 0.68, radius: 0.073, strength: 0.82, tint: Color(red: 0.72, green: 0.52, blue: 0.90)),
        Planet(id: 2, x: 0.60, y: 0.30, radius: 0.043, strength: 0.34, tint: Color(red: 0.96, green: 0.68, blue: 0.40)),
        Planet(id: 3, x: 0.72, y: 0.61, radius: 0.061, strength: 0.65, tint: Color(red: 0.38, green: 0.80, blue: 0.72)),
        Planet(id: 4, x: 0.80, y: 0.35, radius: 0.035, strength: 0.27, tint: Color(red: 0.95, green: 0.55, blue: 0.63))
    ]

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let fieldHeight = max(1, size.height - 96)
            VStack(spacing: 0) {
                HStack(spacing: 18) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(Color.cyan)
                        Text("ORBITAL")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .tracking(2)
                        Text("RANGE")
                            .font(.system(size: 15, weight: .light, design: .rounded))
                            .tracking(2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    Label("SHOTS  \(shotCount)", systemImage: "scope")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.8))
                    if hasWon {
                        Label("TARGET HIT", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.green)
                    }
                    Button(action: resetGame) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 14, weight: .bold))
                            .frame(width: 34, height: 34)
                            .background(.white.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Restart game")
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .frame(height: 48)

                ZStack {
                    gameField(size: CGSize(width: size.width, height: fieldHeight))
                    VStack {
                        Spacer()
                        controls
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 9)
                    if showResult {
                        Text("NICE SHOT!")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .tracking(3)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 14)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 1))
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(height: fieldHeight)
                .clipped()
            }
            .background(Color(red: 0.025, green: 0.045, blue: 0.105))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .preferredColorScheme(.dark)
            .onAppear { fieldSize = CGSize(width: size.width, height: fieldHeight) }
            .onChange(of: size) { _, newSize in
                fieldSize = CGSize(width: newSize.width, height: max(1, newSize.height - 48))
            }
        }
    }

    private func gameField(size: CGSize) -> some View {
        let launch = Point(x: size.width * 0.09, y: size.height * 0.70)
        let target = Point(x: size.width * 0.92, y: size.height * 0.40)
        let scaledPlanets = planets.map {
            Planet(id: $0.id, x: $0.x, y: $0.y, radius: $0.radius * min(size.width, size.height), strength: $0.strength, tint: $0.tint)
        }
        let preview = hasWon || isFiring ? [] : simulate(in: size, launch: launch, target: target, planets: scaledPlanets)

        return Canvas { context, canvasSize in
            let bounds = CGRect(origin: .zero, size: canvasSize)
            context.fill(Path(bounds), with: .color(Color(red: 0.025, green: 0.045, blue: 0.105)))

            for index in 0..<70 {
                let x = CGFloat((index * 137 + 29) % 997) / 997 * canvasSize.width
                let y = CGFloat((index * 271 + 71) % 991) / 991 * canvasSize.height
                let r: CGFloat = index % 7 == 0 ? 1.5 : 0.8
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(index % 7 == 0 ? 0.48 : 0.24)))
            }

            var ground = Path()
            ground.move(to: CGPoint(x: 0, y: canvasSize.height * 0.82))
            ground.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height * 0.82))
            context.stroke(ground, with: .color(.white.opacity(0.14)), lineWidth: 1)

            for planet in scaledPlanets {
                let center = CGPoint(x: planet.x * canvasSize.width, y: planet.y * canvasSize.height)
                let glow = CGRect(x: center.x - planet.radius * 1.8, y: center.y - planet.radius * 1.8, width: planet.radius * 3.6, height: planet.radius * 3.6)
                context.fill(Path(ellipseIn: glow), with: .color(planet.tint.opacity(0.08)))
                let disk = CGRect(x: center.x - planet.radius, y: center.y - planet.radius, width: planet.radius * 2, height: planet.radius * 2)
                context.fill(Path(ellipseIn: disk), with: .linearGradient(Gradient(colors: [planet.tint.opacity(0.95), planet.tint.opacity(0.52)]), startPoint: CGPoint(x: disk.minX, y: disk.minY), endPoint: CGPoint(x: disk.maxX, y: disk.maxY)))
                context.stroke(Path(ellipseIn: disk.insetBy(dx: -4, dy: -4)), with: .color(planet.tint.opacity(0.25)), lineWidth: 1)
            }

            if preview.count > 1 {
                var path = Path()
                path.move(to: CGPoint(x: preview[0].x, y: preview[0].y))
                for point in preview.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: point.y)) }
                context.stroke(path, with: .color(Color.cyan.opacity(0.16)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                context.stroke(path, with: .color(Color.cyan.opacity(0.88)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 6]))
                for point in preview.indices where point % 12 == 0 {
                    let p = preview[point]
                    context.fill(Path(ellipseIn: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)), with: .color(.white.opacity(0.8)))
                }
            }

            let baseRect = CGRect(x: launch.x - 25, y: launch.y - 21, width: 50, height: 39)
            context.fill(Path(roundedRect: baseRect, cornerRadius: 8), with: .color(Color(red: 0.20, green: 0.32, blue: 0.52)))
            context.fill(Path(ellipseIn: CGRect(x: launch.x - 18, y: launch.y + 10, width: 15, height: 15)), with: .color(Color(red: 0.09, green: 0.14, blue: 0.24)))
            context.fill(Path(ellipseIn: CGRect(x: launch.x + 4, y: launch.y + 10, width: 15, height: 15)), with: .color(Color(red: 0.09, green: 0.14, blue: 0.24)))
            let barrelEnd = CGPoint(x: launch.x + cos(angle * .pi / 180) * 42, y: launch.y - sin(angle * .pi / 180) * 42)
            var barrel = Path()
            barrel.move(to: CGPoint(x: launch.x, y: launch.y))
            barrel.addLine(to: barrelEnd)
            context.stroke(barrel, with: .color(Color(red: 0.55, green: 0.78, blue: 0.98)), style: StrokeStyle(lineWidth: 10, lineCap: .round))

            let targetRect = CGRect(x: target.x - 15, y: target.y - 29, width: 30, height: 58)
            context.stroke(Path(roundedRect: targetRect, cornerRadius: 5), with: .color(Color(red: 1, green: 0.38, blue: 0.46)), lineWidth: 3)
            context.stroke(Path(ellipseIn: targetRect.insetBy(dx: 7, dy: 17)), with: .color(Color(red: 1, green: 0.54, blue: 0.60)), lineWidth: 2)
            context.fill(Path(ellipseIn: CGRect(x: target.x - 3, y: target.y - 3, width: 6, height: 6)), with: .color(.white))

            if let projectile {
                context.fill(Path(ellipseIn: CGRect(x: projectile.x - 6, y: projectile.y - 6, width: 12, height: 12)), with: .color(.white))
                context.fill(Path(ellipseIn: CGRect(x: projectile.x - 3, y: projectile.y - 3, width: 6, height: 6)), with: .color(.cyan))
            }
        }
        .overlay(alignment: .topLeading) {
            Text("GRAVITY FIELD")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.38))
                .padding(.leading, 19)
                .padding(.top, 12)
        }
    }

    private var controls: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("ANGLE")
                    Spacer()
                    Text("\(Int(angle))°")
                        .foregroundStyle(Color.cyan)
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                Slider(value: $angle, in: 5...75, step: 1)
                    .tint(.cyan)
                    .disabled(isFiring || hasWon)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("THRUST")
                    Spacer()
                    Text("\(Int(power * 100))%")
                        .foregroundStyle(Color.orange)
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                Slider(value: $power, in: 0.40...1.0, step: 0.01)
                    .tint(.orange)
                    .disabled(isFiring || hasWon)
            }
            Button(action: fire) {
                HStack(spacing: 8) {
                    Image(systemName: "paperplane.fill")
                    Text(isFiring ? "IN FLIGHT" : hasWon ? "VICTORY" : "FIRE")
                        .tracking(1)
                }
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 124, height: 42)
                .background(isFiring || hasWon ? Color.gray.opacity(0.5) : Color(red: 0.13, green: 0.48, blue: 0.78), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(isFiring || hasWon)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.1), lineWidth: 1))
    }

    private func simulate(in size: CGSize, launch: Point, target: Point, planets: [Planet]) -> [Point] {
        var position = launch
        let speed = size.width * (0.40 + power * 0.75)
        let radians = angle * .pi / 180
        var velocity = Point(x: cos(radians) * speed, y: -sin(radians) * speed)
        var points = [position]
        let dt: CGFloat = 0.018

        for _ in 0..<800 {
            var ax: CGFloat = 0
            var ay: CGFloat = size.height * 0.24
            for planet in planets {
                let dx = planet.x * size.width - position.x
                let dy = planet.y * size.height - position.y
                let distanceSquared = max(dx * dx + dy * dy, planet.radius * planet.radius * 1.4)
                let pull = planet.strength * size.width * size.width * 0.16 / distanceSquared
                ax += dx * pull
                ay += dy * pull
            }
            velocity.x += ax * dt
            velocity.y += ay * dt
            position.x += velocity.x * dt
            position.y += velocity.y * dt
            points.append(position)

            let hitPlanet = planets.contains { planet in
                let planetX = planet.x * size.width
                let planetY = planet.y * size.height
                return hypot(position.x - planetX, position.y - planetY) <= planet.radius + 6
            }
            if hitPlanet { break }

            if hypot(position.x - target.x, position.y - target.y) < 18 { break }
            if position.x > size.width || position.y > size.height * 0.84 || position.y < 0 { break }
        }
        return points
    }

    private func fire() {
        guard !isFiring, !hasWon else { return }
        shotCount += 1
        isFiring = true
        let width = fieldSize.width
        let height = fieldSize.height
        let launch = Point(x: width * 0.09, y: height * 0.70)
        let target = Point(x: width * 0.92, y: height * 0.40)
        let scaledPlanets = planets.map {
            Planet(id: $0.id, x: $0.x, y: $0.y, radius: $0.radius * min(width, height), strength: $0.strength, tint: $0.tint)
        }
        activeShot = simulate(in: CGSize(width: width, height: height), launch: launch, target: target, planets: scaledPlanets)

        Task { @MainActor in
            for point in activeShot.indices {
                projectile = activeShot[point]
                if distance(activeShot[point], to: target) < 18 {
                    hasWon = true
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { showResult = true }
                    break
                }
                if point % 2 == 0 { try? await Task.sleep(for: .milliseconds(12)) }
            }
            projectile = nil
            isFiring = false
        }
    }

    private func distance(_ point: Point, to target: Point) -> CGFloat {
        hypot(point.x - target.x, point.y - target.y)
    }

    private func resetGame() {
        var randomizedPlanets: [Planet] = []
        let planetScale = min(fieldSize.width, fieldSize.height)
        for planet in planets {
            var candidate = Planet(
                id: planet.id,
                x: 0.5,
                y: 0.5,
                radius: planet.radius,
                strength: planet.strength,
                tint: planet.tint
            )
            while true {
                candidate = Planet(
                    id: planet.id,
                    x: CGFloat.random(in: 0.28...0.84),
                    y: CGFloat.random(in: 0.20...0.72),
                    radius: planet.radius,
                    strength: planet.strength,
                    tint: planet.tint
                )
                let hasClearance = randomizedPlanets.allSatisfy { placedPlanet in
                    let dx = (candidate.x - placedPlanet.x) * fieldSize.width
                    let dy = (candidate.y - placedPlanet.y) * fieldSize.height
                    let minimumDistance = (candidate.radius + placedPlanet.radius) * planetScale + 12
                    return hypot(dx, dy) >= minimumDistance
                }
                if hasClearance { break }
            }
            randomizedPlanets.append(candidate)
        }
        planets = randomizedPlanets
        shotCount = 0
        activeShot = []
        projectile = nil
        isFiring = false
        hasWon = false
        showResult = false
        angle = 23
        power = 0.72
    }
}

#Preview {
    ContentView()
}
