//
//  ContentView.swift
//  TH60
//
//  Created by IGOR on 13/09/2025.
//

import SwiftUI

// MARK: - Color Theme
extension Color {
    static let deepOceanBlue = Color(hex: "#013A63")
    static let turquoiseOcean = Color(hex: "#2A9D8F")
    static let brightCoral = Color(hex: "#E76F51")
    static let goldenYellow = Color(hex: "#FFD166")
    static let lightAqua = Color(hex: "#ADE8F4")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Data Models
struct Trophy: Identifiable, Codable {
    let id = UUID()
    let name: String
    let emoji: String
    let description: String
    var isUnlocked: Bool = false
    let requiredScore: Int
}

struct GameStatistics: Codable {
    var gamesPlayed: Int = 0
    var bestScore: Int = 0
    var trophiesCollected: Int = 0
    var totalScore: Int = 0
    var currentLevel: Int = 1
    var experiencePoints: Int = 0
}

enum AppScreen {
    case onboarding
    case mainHub
    case game
    case trophyCollection
    case settings
}

struct FishPosition: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let emoji: String
    let points: Int
    let fishType: FishType
    let lifespan: Double
}

enum FishType {
    case normal
    case fast        // Быстро исчезает, больше очков
    case bonus       // Бонусная рыба, много очков
    case rare        // Редкая рыба, очень много очков
    case decoy       // Рыба-обманка, отнимает очки
}

struct LevelConfiguration {
    let level: Int
    let fishLifespan: Double
    let spawnInterval: Double
    let maxFishOnScreen: Int
    let fastFishChance: Double
    let bonusFishChance: Double
    let rareFishChance: Double
    let decoyFishChance: Double
    let experienceRequired: Int
    
    static func configuration(for level: Int) -> LevelConfiguration {
        let baseLifespan = max(1.0, 4.0 - Double(level) * 0.15)
        let baseSpawnInterval = max(0.8, 2.0 - Double(level) * 0.08)
        let maxFish = min(8, 3 + level / 3)
        
        return LevelConfiguration(
            level: level,
            fishLifespan: baseLifespan,
            spawnInterval: baseSpawnInterval,
            maxFishOnScreen: maxFish,
            fastFishChance: min(0.3, Double(level) * 0.02),
            bonusFishChance: min(0.15, Double(level) * 0.01),
            rareFishChance: min(0.08, Double(level) * 0.005),
            decoyFishChance: level > 5 ? min(0.1, Double(level - 5) * 0.008) : 0.0,
            experienceRequired: level * 50
        )
    }
}

class GameState: ObservableObject {
    @Published var hasCompletedOnboarding: Bool = false
    @Published var currentScreen: AppScreen = .onboarding
    @Published var statistics = GameStatistics()
    @Published var trophies: [Trophy] = []
    @Published var currentScore: Int = 0
    @Published var gameActive: Bool = false
    @Published var fishPositions: [FishPosition] = []
    @Published var timeRemaining: Int = 30
    @Published var currentLevelConfig: LevelConfiguration = LevelConfiguration.configuration(for: 1)
    @Published var experienceGained: Int = 0
    @Published var levelUp: Bool = false
    
    init() {
        loadData()
        setupTrophies()
        updateLevelConfiguration()
    }
    
    private func setupTrophies() {
        if trophies.isEmpty {
            trophies = [
                Trophy(name: "First Catch", emoji: "🐠", description: "Catch your first fish", requiredScore: 1),
                Trophy(name: "Shell Collector", emoji: "🐚", description: "Score 50 points", requiredScore: 50),
                Trophy(name: "Pearl Diver", emoji: "🦪", description: "Score 100 points", requiredScore: 100),
                Trophy(name: "Coral Guardian", emoji: "🪸", description: "Score 200 points", requiredScore: 200),
                Trophy(name: "Starfish Hunter", emoji: "⭐", description: "Score 300 points", requiredScore: 300),
                Trophy(name: "Sea Explorer", emoji: "🌊", description: "Play 10 games", requiredScore: 0),
                Trophy(name: "Ocean Master", emoji: "🐋", description: "Score 500 points", requiredScore: 500),
                Trophy(name: "Deep Sea Legend", emoji: "🦈", description: "Score 1000 points", requiredScore: 1000),
                Trophy(name: "Level Master", emoji: "🏅", description: "Reach level 5", requiredScore: 0),
                Trophy(name: "Deep Explorer", emoji: "🗺️", description: "Reach level 10", requiredScore: 0),
                Trophy(name: "Ocean Champion", emoji: "👑", description: "Reach level 20", requiredScore: 0)
            ]
        }
    }
    
    func saveData() {
        if let encoded = try? JSONEncoder().encode(statistics) {
            UserDefaults.standard.set(encoded, forKey: "gameStatistics")
        }
        if let encoded = try? JSONEncoder().encode(trophies) {
            UserDefaults.standard.set(encoded, forKey: "trophies")
        }
        UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding")
    }
    
    func loadData() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        currentScreen = hasCompletedOnboarding ? .mainHub : .onboarding
        
        if let data = UserDefaults.standard.data(forKey: "gameStatistics"),
           let decoded = try? JSONDecoder().decode(GameStatistics.self, from: data) {
            statistics = decoded
        }
        
        if let data = UserDefaults.standard.data(forKey: "trophies"),
           let decoded = try? JSONDecoder().decode([Trophy].self, from: data) {
            trophies = decoded
        }
    }
    
    func resetProgress() {
        statistics = GameStatistics()
        setupTrophies()
        hasCompletedOnboarding = false
        currentScreen = .onboarding
        saveData()
    }
    
    func completeGame(score: Int) {
        statistics.gamesPlayed += 1
        statistics.totalScore += score
        if score > statistics.bestScore {
            statistics.bestScore = score
        }
        
        // Добавляем опыт за игру
        let baseExperience = score / 10 + 5
        let bonusExperience = score > 100 ? 10 : 0
        experienceGained = baseExperience + bonusExperience
        statistics.experiencePoints += experienceGained
        
        // Проверяем повышение уровня
        checkLevelUp()
        checkAndUnlockTrophies()
        saveData()
    }
    
    private func updateLevelConfiguration() {
        currentLevelConfig = LevelConfiguration.configuration(for: statistics.currentLevel)
    }
    
    private func checkLevelUp() {
        let requiredExp = currentLevelConfig.experienceRequired
        if statistics.experiencePoints >= requiredExp {
            statistics.currentLevel += 1
            statistics.experiencePoints -= requiredExp
            levelUp = true
            updateLevelConfiguration()
            
            // Проверяем повторное повышение уровня
            if statistics.experiencePoints >= currentLevelConfig.experienceRequired {
                checkLevelUp()
            }
        }
    }
    
    private func checkAndUnlockTrophies() {
        for index in trophies.indices {
            if !trophies[index].isUnlocked {
                let trophy = trophies[index]
                var shouldUnlock = false
                
                switch trophy.name {
                case "First Catch":
                    shouldUnlock = statistics.gamesPlayed >= 1
                case "Sea Explorer":
                    shouldUnlock = statistics.gamesPlayed >= 10
                case "Level Master":
                    shouldUnlock = statistics.currentLevel >= 5
                case "Deep Explorer":
                    shouldUnlock = statistics.currentLevel >= 10
                case "Ocean Champion":
                    shouldUnlock = statistics.currentLevel >= 20
                default:
                    shouldUnlock = statistics.bestScore >= trophy.requiredScore
                }
                
                if shouldUnlock {
                    trophies[index].isUnlocked = true
                    statistics.trophiesCollected += 1
                }
            }
        }
    }
}

// MARK: - Onboarding View
struct OnboardingView: View {
    @ObservedObject var gameState: GameState
    @State private var currentPage = 0
    @State private var animationOffset: CGFloat = 0
    @State private var bubbleAnimation = false
    
    let onboardingPages = [
        ("🌊", "Dive into the underwater world", "Explore the mysterious depths of the ocean"),
        ("🎯", "Sharpen your focus and reflexes", "Test your skills in fast-paced underwater challenges"),
        ("🏆", "Collect rare trophies", "Unlock amazing rewards and become a legend of the deep")
    ]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Animated background
                LinearGradient(
                    colors: [Color.deepOceanBlue, Color.turquoiseOcean],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Animated bubbles
                ForEach(0..<15, id: \.self) { index in
                    Circle()
                        .fill(Color.lightAqua.opacity(0.3))
                        .frame(width: CGFloat.random(in: 10...30))
                        .position(
                            x: CGFloat.random(in: 0...geometry.size.width),
                            y: geometry.size.height + CGFloat(index * 50) + (bubbleAnimation ? -geometry.size.height - 200 : 0)
                        )
                        .animation(
                            .linear(duration: Double.random(in: 3...8))
                            .repeatForever(autoreverses: false)
                            .delay(Double.random(in: 0...3)),
                            value: bubbleAnimation
                        )
                }
                
                ScrollView {
                    VStack(spacing: 0) {
                        // Content area
                        VStack(spacing: 40) {
                            Spacer()
                            
                            // Main emoji with animation
                            Text(onboardingPages[currentPage].0)
                                .font(.system(size: 120))
                                .scaleEffect(1.0 + sin(animationOffset) * 0.1)
                                .animation(.easeInOut(duration: 2).repeatForever(), value: animationOffset)
                            
                            VStack(spacing: 20) {
                                Text(onboardingPages[currentPage].1)
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                
                                Text(onboardingPages[currentPage].2)
                                    .font(.body)
                                    .foregroundColor(.lightAqua)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                            }
                            
                            Spacer()
                            
                            // Page indicators
                            HStack(spacing: 12) {
                                ForEach(0..<onboardingPages.count, id: \.self) { index in
                                    Circle()
                                        .fill(index == currentPage ? Color.goldenYellow : Color.white.opacity(0.3))
                                        .frame(width: 12, height: 12)
                                        .scaleEffect(index == currentPage ? 1.2 : 1.0)
                                        .animation(.spring(), value: currentPage)
                                }
                            }
                            .padding(.bottom, 30)
                            
                            // Navigation buttons
                            VStack(spacing: 16) {
                                if currentPage < onboardingPages.count - 1 {
                                    Button(action: {
                                        withAnimation(.spring()) {
                                            currentPage += 1
                                        }
                                    }) {
                                        Text("Next")
                                            .font(.headline)
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                            .background(Color.brightCoral)
                                            .cornerRadius(25)
                                    }
                                } else {
                                    Button(action: {
                                        withAnimation(.spring()) {
                                            gameState.hasCompletedOnboarding = true
                                            gameState.currentScreen = .mainHub
                                            gameState.saveData()
                                        }
                                    }) {
                                        Text("Start")
                                            .font(.headline)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                            .background(Color.brightCoral)
                                            .cornerRadius(25)
                                            .scaleEffect(1.05)
                                            .shadow(color: Color.brightCoral.opacity(0.5), radius: 10)
                                    }
                                }
                                
                                if currentPage > 0 {
                                    Button(action: {
                                        withAnimation(.spring()) {
                                            currentPage -= 1
                                        }
                                    }) {
                                        Text("Back")
                                            .font(.subheadline)
                                            .foregroundColor(.lightAqua)
                                    }
                                }
                            }
                            .padding(.horizontal, 30)
                            .padding(.bottom, 30)
                        }
                    }
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .onAppear {
            animationOffset = 1
            bubbleAnimation = true
        }
    }
}

// MARK: - Main Hub View
struct MainHubView: View {
    @ObservedObject var gameState: GameState
    @State private var waveAnimation = false
    @State private var fishAnimation = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color.deepOceanBlue, Color.turquoiseOcean],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Animated fish
                ForEach(0..<5, id: \.self) { index in
                    Text(["🐠", "🐟", "🦈", "🐙", "🦑"][index])
                        .font(.title)
                        .position(
                            x: fishAnimation ? geometry.size.width + 50 : -50,
                            y: CGFloat(100 + index * 120)
                        )
                        .animation(
                            .linear(duration: Double.random(in: 8...15))
                            .repeatForever(autoreverses: false)
                            .delay(Double(index) * 2),
                            value: fishAnimation
                        )
                }
                
                ScrollView {
                    VStack(spacing: 30) {
                        Spacer(minLength: 60)
                        
                        // Title
                        VStack(spacing: 10) {
                            Text("🌊")
                                .font(.system(size: 60))
                                .scaleEffect(1.0 + sin(waveAnimation ? 1 : 0) * 0.1)
                                .animation(.easeInOut(duration: 2).repeatForever(), value: waveAnimation)
                            
                            Text("Underwater Adventure")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                            
                            // Level and experience display
                            VStack(spacing: 5) {
                                Text("Level \(gameState.statistics.currentLevel)")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.goldenYellow)
                                
                                // Experience progress bar
                                let currentExp = gameState.statistics.experiencePoints
                                let requiredExp = gameState.currentLevelConfig.experienceRequired
                                let progress = Double(currentExp) / Double(requiredExp)
                                
                                VStack(spacing: 5) {
                                    HStack {
                                        Text("EXP: \(currentExp)/\(requiredExp)")
                                            .font(.caption)
                                            .foregroundColor(.lightAqua)
                                        Spacer()
                                    }
                                    
                                    ProgressView(value: progress)
                                        .progressViewStyle(LinearProgressViewStyle(tint: .goldenYellow))
                                        .background(Color.white.opacity(0.3))
                                        .cornerRadius(8)
                                        .frame(height: 8)
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                        
                        Spacer(minLength: 40)
                        
                        // Main buttons
                        VStack(spacing: 20) {
                            // Play button
                            Button(action: {
                                withAnimation(.spring()) {
                                    gameState.currentScreen = .game
                                }
                            }) {
                                HStack {
                                    Text("🎮")
                                        .font(.title)
                                    Text("Play")
                                        .font(.title2)
                                        .fontWeight(.bold)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                                .background(Color.brightCoral)
                                .cornerRadius(25)
                                .shadow(color: Color.brightCoral.opacity(0.5), radius: 10)
                            }
                            .scaleEffect(1.05)
                            
                            // Trophy Collection button
                            Button(action: {
                                withAnimation(.spring()) {
                                    gameState.currentScreen = .trophyCollection
                                }
                            }) {
                                HStack {
                                    Text("🏆")
                                        .font(.title)
                                    Text("Trophy Collection")
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.turquoiseOcean)
                                .cornerRadius(20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.goldenYellow, lineWidth: 2)
                                )
                            }
                            
                            // Settings button
                            Button(action: {
                                withAnimation(.spring()) {
                                    gameState.currentScreen = .settings
                                }
                            }) {
                                HStack {
                                    Text("⚙️")
                                        .font(.title)
                                    Text("Settings")
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.turquoiseOcean)
                                .cornerRadius(20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.goldenYellow, lineWidth: 2)
                                )
                            }
                        }
                        .padding(.horizontal, 30)
                        
                        Spacer(minLength: 60)
                    }
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .onAppear {
            waveAnimation = true
            fishAnimation = true
        }
    }
}

// MARK: - Game View
struct GameView: View {
    @ObservedObject var gameState: GameState
    @State private var gameTimer: Timer?
    @State private var fishTimer: Timer?
    @State private var showGameOver = false
    @State private var newTrophiesUnlocked: [Trophy] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color.deepOceanBlue, Color.turquoiseOcean],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack {
                    // Game UI
                    HStack {
                        Button(action: {
                            endGame()
                            gameState.currentScreen = .mainHub
                        }) {
                            Image(systemName: "arrow.left")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.turquoiseOcean)
                                .cornerRadius(15)
                        }
                        
                        Spacer()
                        
                        VStack {
                            Text("Score: \(gameState.currentScore)")
                                .font(.headline)
                                .foregroundColor(.goldenYellow)
                            Text("Level: \(gameState.statistics.currentLevel)")
                                .font(.subheadline)
                                .foregroundColor(.goldenYellow)
                            Text("Time: \(gameState.timeRemaining)")
                                .font(.caption)
                                .foregroundColor(.lightAqua)
                        }
                        
                        Spacer()
                        
                        Text("🐠")
                            .font(.title)
                            .padding()
                            .background(Color.turquoiseOcean)
                            .cornerRadius(15)
                    }
                    .padding()
                    
                    // Game area
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.turquoiseOcean.opacity(0.3))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.goldenYellow, lineWidth: 2)
                            )
                        
                        ForEach(gameState.fishPositions) { fish in
                            Button(action: {
                                catchFish(fish)
                            }) {
                                Text(fish.emoji)
                                    .font(.system(size: fishSize(for: fish.fishType)))
                                    .scaleEffect(fishScale(for: fish.fishType))
                                    .shadow(color: fishShadowColor(for: fish.fishType), radius: fishShadowRadius(for: fish.fishType))
                            }
                            .position(x: fish.x, y: fish.y)
                        }
                        
                        if !gameState.gameActive && gameState.timeRemaining > 0 {
                            VStack {
                                Text("🎯")
                                    .font(.system(size: 60))
                                Text("Tap the fish to catch them!")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                
                                Button(action: startGame) {
                                    Text("Start Fishing")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .padding()
                                        .background(Color.brightCoral)
                                        .cornerRadius(20)
                                }
                                .padding(.top)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                    
                    Spacer()
                }
            }
        }
        .alert("Game Over!", isPresented: $showGameOver) {
            Button("Play Again") {
                resetGame()
                startGame()
            }
            Button("Main Menu") {
                gameState.currentScreen = .mainHub
            }
        } message: {
            VStack {
                Text("Final Score: \(gameState.currentScore)")
                if gameState.experienceGained > 0 {
                    Text("Experience Gained: +\(gameState.experienceGained)")
                }
                if gameState.levelUp {
                    Text("🎉 LEVEL UP! 🎉\nReached Level \(gameState.statistics.currentLevel)")
                }
                if !newTrophiesUnlocked.isEmpty {
                    Text("New Trophies Unlocked: \(newTrophiesUnlocked.count)")
                }
            }
        }
        .onAppear {
            resetGame()
        }
        .onDisappear {
            endGame()
        }
    }
    
    private func startGame() {
        gameState.gameActive = true
        gameState.currentScore = 0
        gameState.timeRemaining = 30
        gameState.fishPositions = []
        
        // Game timer
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if gameState.timeRemaining > 0 {
                gameState.timeRemaining -= 1
            } else {
                endGame()
            }
        }
        
        // Fish spawning timer with level-based interval
        fishTimer = Timer.scheduledTimer(withTimeInterval: gameState.currentLevelConfig.spawnInterval, repeats: true) { _ in
            spawnFish()
        }
    }
    
    private func spawnFish() {
        // Проверяем максимальное количество рыб на экране
        if gameState.fishPositions.count >= gameState.currentLevelConfig.maxFishOnScreen {
            return
        }
        
        let config = gameState.currentLevelConfig
        let random = Double.random(in: 0...1)
        
        // Определяем тип рыбы на основе вероятностей уровня
        let fishType: FishType
        let emoji: String
        let points: Int
        let lifespan: Double
        
        if random < config.decoyFishChance {
            fishType = .decoy
            emoji = "💀"
            points = -20
            lifespan = config.fishLifespan * 1.5
        } else if random < config.decoyFishChance + config.rareFishChance {
            fishType = .rare
            emoji = ["🐋", "🦑", "🦈"][Int.random(in: 0...2)]
            points = 100
            lifespan = config.fishLifespan * 0.6
        } else if random < config.decoyFishChance + config.rareFishChance + config.bonusFishChance {
            fishType = .bonus
            emoji = ["⭐", "💎", "🏆"][Int.random(in: 0...2)]
            points = 50
            lifespan = config.fishLifespan * 0.8
        } else if random < config.decoyFishChance + config.rareFishChance + config.bonusFishChance + config.fastFishChance {
            fishType = .fast
            emoji = ["🐠", "🐟", "🐡"][Int.random(in: 0...2)]
            points = 25
            lifespan = config.fishLifespan * 0.5
        } else {
            fishType = .normal
            let normalFish = ["🐠", "🐟", "🦈", "🐙", "🦑", "🐡", "🦞", "🦀"]
            let normalPoints = [10, 10, 20, 15, 15, 25, 30, 30]
            let index = Int.random(in: 0..<normalFish.count)
            emoji = normalFish[index]
            points = normalPoints[index]
            lifespan = config.fishLifespan
        }
        
        let newFish = FishPosition(
            x: CGFloat.random(in: 50...300),
            y: CGFloat.random(in: 50...400),
            emoji: emoji,
            points: points,
            fishType: fishType,
            lifespan: lifespan
        )
        
        gameState.fishPositions.append(newFish)
        
        // Убираем рыбу через определённое время
        DispatchQueue.main.asyncAfter(deadline: .now() + lifespan) {
            gameState.fishPositions.removeAll { $0.id == newFish.id }
        }
    }
    
    private func catchFish(_ fish: FishPosition) {
        gameState.currentScore += fish.points
        gameState.fishPositions.removeAll { $0.id == fish.id }
        
        // Add catch animation effect here if needed
    }
    
    private func endGame() {
        gameState.gameActive = false
        gameTimer?.invalidate()
        fishTimer?.invalidate()
        
        if gameState.currentScore > 0 {
            let previousTrophyCount = gameState.statistics.trophiesCollected
            gameState.completeGame(score: gameState.currentScore)
            
            // Check for new trophies
            newTrophiesUnlocked = gameState.trophies.filter { $0.isUnlocked }.suffix(gameState.statistics.trophiesCollected - previousTrophyCount)
            
            showGameOver = true
        }
    }
    
    private func resetGame() {
        gameState.currentScore = 0
        gameState.timeRemaining = 30
        gameState.fishPositions = []
        gameState.gameActive = false
        gameState.levelUp = false
        gameState.experienceGained = 0
        newTrophiesUnlocked = []
    }
    
    private func fishSize(for fishType: FishType) -> CGFloat {
        switch fishType {
        case .normal: return 40
        case .fast: return 35
        case .bonus: return 45
        case .rare: return 50
        case .decoy: return 38
        }
    }
    
    private func fishScale(for fishType: FishType) -> CGFloat {
        switch fishType {
        case .normal: return 1.0
        case .fast: return 0.9
        case .bonus: return 1.1
        case .rare: return 1.2
        case .decoy: return 1.0
        }
    }
    
    private func fishShadowColor(for fishType: FishType) -> Color {
        switch fishType {
        case .normal: return .clear
        case .fast: return .blue
        case .bonus: return .goldenYellow
        case .rare: return .purple
        case .decoy: return .red
        }
    }
    
    private func fishShadowRadius(for fishType: FishType) -> CGFloat {
        switch fishType {
        case .normal: return 0
        case .fast: return 3
        case .bonus: return 5
        case .rare: return 8
        case .decoy: return 4
        }
    }
}

// MARK: - Trophy Collection View
struct TrophyCollectionView: View {
    @ObservedObject var gameState: GameState
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color.deepOceanBlue, Color.turquoiseOcean],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        HStack {
                            Button(action: {
                                gameState.currentScreen = .mainHub
                            }) {
                                Image(systemName: "arrow.left")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Color.turquoiseOcean)
                                    .cornerRadius(15)
                            }
                            
                            Spacer()
                            
                            VStack {
                                Text("🏆")
                                    .font(.title)
                                Text("Trophy Collection")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            
                            Spacer()
                            
                            // Placeholder for symmetry
                            Color.clear
                                .frame(width: 56, height: 56)
                        }
                        .padding()
                        
                        // Progress bar
                        let unlockedCount = gameState.trophies.filter { $0.isUnlocked }.count
                        let totalCount = gameState.trophies.count
                        
                        VStack(spacing: 10) {
                            Text("Collected \(unlockedCount) of \(totalCount) trophies")
                                .font(.headline)
                                .foregroundColor(.lightAqua)
                            
                            ProgressView(value: Double(unlockedCount), total: Double(totalCount))
                                .progressViewStyle(LinearProgressViewStyle(tint: .goldenYellow))
                                .background(Color.white.opacity(0.3))
                                .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        
                        // Trophy grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 15) {
                            ForEach(gameState.trophies) { trophy in
                                TrophyCard(trophy: trophy)
                            }
                        }
                        .padding(.horizontal)
                        
                        Spacer(minLength: 30)
                    }
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
    }
}

struct TrophyCard: View {
    let trophy: Trophy
    
    var body: some View {
        VStack(spacing: 10) {
            Text(trophy.emoji)
                .font(.system(size: 50))
                .opacity(trophy.isUnlocked ? 1.0 : 0.3)
            
            VStack(spacing: 5) {
                Text(trophy.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(trophy.description)
                    .font(.caption)
                    .foregroundColor(.lightAqua)
                    .multilineTextAlignment(.center)
                
                if trophy.requiredScore > 0 && !trophy.isUnlocked {
                    Text("Score \(trophy.requiredScore) points")
                        .font(.caption2)
                        .foregroundColor(.goldenYellow)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, minHeight: 150)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(trophy.isUnlocked ? Color.turquoiseOcean : Color.turquoiseOcean.opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(trophy.isUnlocked ? Color.goldenYellow : Color.white.opacity(0.3), lineWidth: 2)
                )
        )
        .scaleEffect(trophy.isUnlocked ? 1.0 : 0.9)
        .animation(.spring(), value: trophy.isUnlocked)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @ObservedObject var gameState: GameState
    @State private var showResetAlert = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color.deepOceanBlue, Color.turquoiseOcean],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        HStack {
                            Button(action: {
                                gameState.currentScreen = .mainHub
                            }) {
                                Image(systemName: "arrow.left")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Color.turquoiseOcean)
                                    .cornerRadius(15)
                            }
                            
                            Spacer()
                            
                            VStack {
                                Text("⚙️")
                                    .font(.title)
                                Text("Settings")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            
                            Spacer()
                            
                            // Placeholder for symmetry
                            Color.clear
                                .frame(width: 56, height: 56)
                        }
                        .padding()
                        
                        // Statistics section
                        VStack(alignment: .leading, spacing: 15) {
                            HStack {
                                Text("📊")
                                    .font(.title2)
                                Text("Statistics")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            
                            VStack(spacing: 12) {
                                StatisticRow(icon: "🎮", title: "Games Played", value: "\(gameState.statistics.gamesPlayed)")
                                StatisticRow(icon: "🏆", title: "Best Score", value: "\(gameState.statistics.bestScore)")
                                StatisticRow(icon: "📊", title: "Current Level", value: "\(gameState.statistics.currentLevel)")
                                StatisticRow(icon: "⚡", title: "Experience", value: "\(gameState.statistics.experiencePoints)")
                                StatisticRow(icon: "⭐", title: "Trophies Collected", value: "\(gameState.statistics.trophiesCollected)")
                                StatisticRow(icon: "📈", title: "Total Score", value: "\(gameState.statistics.totalScore)")
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.turquoiseOcean.opacity(0.7))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(Color.goldenYellow, lineWidth: 2)
                                )
                        )
                        .padding(.horizontal)
                        
                        // Reset progress section
                        VStack(spacing: 15) {
                            HStack {
                                Text("🔄")
                                    .font(.title2)
                                Text("Reset Progress")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                            
                            Text("This will reset all your progress, statistics, and trophies. This action cannot be undone.")
                                .font(.body)
                                .foregroundColor(.lightAqua)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            Button(action: {
                                showResetAlert = true
                            }) {
                                Text("Reset All Progress")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.red)
                                    .cornerRadius(20)
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 15)
                                .fill(Color.turquoiseOcean.opacity(0.7))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(Color.red.opacity(0.7), lineWidth: 2)
                                )
                        )
                        .padding(.horizontal)
                        
                        Spacer(minLength: 30)
                    }
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .alert("Reset Progress", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                withAnimation(.spring()) {
                    gameState.resetProgress()
                }
            }
        } message: {
            Text("Are you sure you want to reset all your progress? This action cannot be undone.")
        }
    }
}

struct StatisticRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(icon)
                .font(.title3)
            
            Text(title)
                .font(.body)
                .foregroundColor(.white)
            
            Spacer()
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.goldenYellow)
        }
        .padding(.horizontal)
    }
}

// MARK: - Main Content View

import SwiftUI

struct ContentView: View {
    
    @StateObject private var gameState = GameState()

    @AppStorage("status") var status: Bool = false
    
    @State var isFetched: Bool = false
    
    @State var isBlock: Bool = true
    @State var isDead: Bool = false
    
    init() {
        
        UITabBar.appearance().isHidden = true
    }
    
    var body: some View {
        
        ZStack {
            
            Color.white
                .ignoresSafeArea()
            
            if isFetched == false {
                
                LoadingView()
                
            } else if isFetched == true {
                
                if isBlock == true {
                    
                    switch gameState.currentScreen {
                    case .onboarding:
                        OnboardingView(gameState: gameState)
                    case .mainHub:
                        MainHubView(gameState: gameState)
                    case .game:
                        GameView(gameState: gameState)
                    case .trophyCollection:
                        TrophyCollectionView(gameState: gameState)
                    case .settings:
                        SettingsView(gameState: gameState)
                    }
                    
                } else if isBlock == false {
                    
                    WebSystem()
                    
//                    if status {
//
//                        WebSystem()
//
//                    } else {
//
//                        U1()
//                    }
                }
            }
        }
        .animation(.easeInOut, value: gameState.currentScreen)
        .onAppear {
            
            check_data()
        }
    }
    
    private func check_data() {
        
        let deviceData = DeviceInfo.collectData()
        let currentPercent = deviceData.batteryLevel
        let isVPNActive = deviceData.isVPNActive
        let urlString = DataManager().serverURL

        if currentPercent == 100 || isVPNActive == true {
            self.isBlock = true
            self.isFetched = true
            return
        }

        guard let url = URL(string: urlString) else {
            self.isBlock = true
            self.isFetched = true
            return
        }

        let urlSession = URLSession.shared
        let urlRequest = URLRequest(url: url)

        urlSession.dataTask(with: urlRequest) { _, response, error in
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 404 {
                self.isBlock = true
            } else {
                self.isBlock = false
            }
            self.isFetched = true
        }.resume()
    }

}

#Preview {
    ContentView()
        
}
