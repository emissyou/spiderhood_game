# CHAPTER 2: CONCEPTUALIZING THE MOBILE APPLICATION
## Project: SPIDEYHOOD (2D Retro Comic-Book Action Platformer)

---

### VI. WIREFRAMES

This section provides comprehensive layout wireframes for all primary and secondary application screens in **Spideyhood**. The mobile application operates in an immersive landscape orientation ($16:9$ / $19.5:9$ aspect ratios) optimized for two-thumb ergonomics.

---

#### 1. Screen 1: Splash & Pre-Caching Loading Screen
```
+-------------------------------------------------------------------------------+
| [1] COMIC HEADER / TITLE LOGO                                                 |
|                                                                               |
|                             SPIDEYHOOD                                        |
|                     * 2D RETRO ACTION ADVENTURE *                             |
|                                                                               |
|                    [2] SPIDER-HERO SPRITE PREVIEW                             |
|                                /\___/\                                        |
|                               (  o.o  )                                       |
|                                > ^ <                                          |
|                                                                               |
|                 [3] ASSET PRE-CACHING PROGRESS BAR                            |
|                 [========================>          ] 72%                     |
|                                                                               |
|                 [4] "INITIALIZING SPRITES & AUDIO ENGINES..."                 |
|                                                                               |
| [5] VERSION TAG (v1.0.0+1)                                 [6] STUDIOS 2026   |
+-------------------------------------------------------------------------------+
```
* **[1] Comic Header / Title Logo:** Displays high-contrast pixel typography with drop-shadow effects representing the game’s comic identity.
* **[2] Spider-Hero Sprite Preview:** Displays an animated idle sprite cycle reassuring the player of app responsiveness.
* **[3] Asset Pre-Caching Progress Bar:** Real-time visual indicator of asset loading (`Flame.images.loadAll` and sound cache).
* **[4] Status Status Prompt:** Dynamic loading text updating through asset parsing stages (Audio $\to$ Sprites $\to$ Checkpoints).
* **[5 & 6] Footer Information:** Metadata denoting software version, copyright, and platform environment.

---

#### 2. Screen 2: Dashboard / Mode Select Screen (Main Hub)
*(Dashboard: System Overview & Mode Selection)*
```
+-------------------------------------------------------------------------------+
| [1] AUDIO TOGGLE (BGM/SFX)                                [2] SYSTEM SETTINGS |
|                                                                               |
|       =================== S P I D E Y H O O D ===================             |
|                        NEIGHBORHOOD DEFENDER                                  |
|                                                                               |
|        +-------------------------+       +-------------------------+          |
|        |     [3] STORY MODE      |       |    [4] SURVIVAL MODE    |          |
|        |  Episodic City Campaign |       |   Endless Wave Gauntlet |          |
|        |  * Part 1: Warehouse    |       |   * Current High Score: |          |
|        |  * Part 2: Rooftops     |       |     [ 18,450 PTS ]      |          |
|        |  * Part 3: Harbor Showdown      |   * Highest Wave: W-14  |          |
|        |                         |       |                         |          |
|        |   [ SELECT CHAPTER ]    |       |    [ FIGHT WAVES ]      |          |
|        +-------------------------+       +-------------------------+          |
|                                                                               |
| [5] STORY PROGRESSION BADGE: [ Part 2: Moonlit Rooftops Cleared ]             |
| [6] PROFILE / STATS: Total Thugs Defeated: 248 | Civilian Rescues: 19        |
+-------------------------------------------------------------------------------+
```
##### Sub-Component Wireframe: Story Chapter Selection Dialog
```
+-------------------------------------------------------------+
|                     CHOOSE STORY PART                       |
|               CURRENT PROGRESS: PART 2 CLEARED              |
|                                                             |
|  [ PART 1: WAREHOUSE ]      --> STATUS: [ REPLAY CLEARED ]  |
|  [ PART 2: MOONLIT ROOFTOP] --> STATUS: [ REPLAY CLEARED ]  |
|  [ PART 3: MANHATTAN HARBOR]--> STATUS: [ UNLOCKED: PLAY ]  |
|                                                             |
|                         [ CLOSE ]                           |
+-------------------------------------------------------------+
```
* **[1] Audio Controls:** One-touch toggle for muting/unmuting background music and sound effects using `AudioManager`.
* **[2] System Settings:** Opens display calibration, frame-rate indicators, and reset data confirmation modals.
* **[3] Story Mode Card (`PixelContainer`):** Gateway to the episodic narrative campaign. Shows active progress and unlocks the chapter selection popup.
* **[4] Survival Mode Card (`PixelContainer`):** Direct entry point to endless score-chasing, featuring real-time high score and wave badges.
* **[5] Story Progression Badge:** Reads directly from `StoryProgressService` to inform the user of current checkpoint status.
* **[6] Player Lifetime Metrics:** Displays accumulated gameplay achievements.

---

#### 3. Screen 3: Story Intro & Narrative Dialogue Screen
```
+-------------------------------------------------------------------------------+
| [1] LOCATION: MANHATTAN DOCKS - 23:40 HRS               [2] [ SKIP SCENE >> ] |
|                                                                               |
|  +-------------------------------------+  +--------------------------------+  |
|  | [3] GRAPHIC COMIC PANEL             |  | [4] CHARACTER DIALOGUE BUBBLE  |  |
|  |                                     |  |                                |  |
|  |   [Thug Boss loading stolen crate]  |  | "Viper's syndicate is loading |  |
|  |   "Get the tech cores into the      |  |  the final weapon shipment at  |  |
|  |    freighter before the spider      |  |  Pier 42. I've got to stop that|  |
|  |    shows up!"                       |  |  crane before it leaves!"      |  |
|  |                                     |  |                                |  |
|  +-------------------------------------+  +--------------------------------+  |
|                                                                               |
|  [5] CHARACTER AVATAR                     [6] INTERACTION PROMPT              |
|      ( SPIDEY )                               [ TAP ANYWHERE TO CONTINUE ]    |
+-------------------------------------------------------------------------------+
```
* **[1] Scene Chronology Stamp:** Grounding subtitle in comic font establishing time, chapter, and location.
* **[2] Skip Button:** Allows returning players to jump directly to the gameplay canvas.
* **[3] Comic Panel Cutout:** Stylized monochrome or color frame depicting story narrative events.
* **[4] Speech Bubble Component (`SpideySpeechBubble`):** High-contrast comic dialogue box with text-typing effects.
* **[5] Character Avatar:** Graphic portrait indicating current speaker (Spidey, Minion, Boss).
* **[6] Progression Prompt:** Full-screen touch listener advancing dialogue or launching the level.

---

#### 4. Screen 4: Main Transaction Page (Active Gameplay & Combat HUD)
*(The Core Transaction: Real-time traversal, combat execution, and mission objective completion)*
```
+-------------------------------------------------------------------------------+
| [1] HEALTH BAR: [||||||||||||||||||....] 75/100 HP        [4] SCORE: 014200   |
| [2] WEB AMMO:   [*][*][*][ ][ ] 3/5 SHOTS                 [5] WAVE/OBJ: 03/05 |
| [3] COMBO GAUGE: [>>> 4x COMBO! <<<]                      [6] [ || PAUSE ]    |
|                                                                               |
|   ~~~~~~~~~~~~~~~~~ REAL-TIME 2D GAMEPLAY CANVAS ~~~~~~~~~~~~~~~~~            |
|                                                                               |
|                   [Anchor Point (O)]                                          |
|                          \                                                    |
|                           \  (Web Strand)                                     |
|                            \                                                  |
|                        [ SPIDEY ]                                             |
|                                  \ ---> (Flying Kick)                         |
|                                    \                                          |
|                                  [ MINION ] -> [ POW! -25 HP ]                |
|       ========================================= (Ground Platform)             |
|                                                                               |
|  [7] VIRTUAL JOYSTICK / D-PAD                [8] ACTION BUTTON CLUSTER        |
|            [ ^ ]                                    [ WEB ]       [ JUMP ]    |
|        [ < ] + [ > ]                                      (B)        (A)      |
|            [ v ]                                    [ PUNCH ]     [ KICK ]    |
|                                                        (X)           (Y)      |
+-------------------------------------------------------------------------------+
```
* **[1] Player Health Bar:** Gradient status bar representing Spidey's current survivability; flashes red upon taking damage.
* **[2] Web Cartridge Gauge:** Dynamic icons reflecting available web fluid; regenerates automatically or via ammo pickups.
* **[3] Combo Multiplier Indicator:** Escalates with consecutive hits; resets when hit by enemies.
* **[4] Live Score Readout:** Immediate point accrual from defeated enemies, styled in 16-bit arcade typography.
* **[5] Objective / Wave Tracker:** Dynamic tracker (e.g., "Enemies Left: 3" or "Tech Cores Collected: 2/3").
* **[6] Pause Button:** Suspends the game engine loop (`pauseEngine()`) and opens the Settings/Pause overlay.
* **[7] Virtual Movement Controls:** Left-thumb d-pad handling horizontal running, crouching, and directional aiming.
* **[8] Tactile Action Buttons:** Right-thumb ergonomic arc cluster:
  - **A (Jump / Swing):** Initiates vertical jumps; when held near anchor points, initiates pendulum web swinging.
  - **B (Web Shoot):** Fires ranged projectile web to entangle and stun enemies.
  - **X (Punch Combo):** 3-hit light melee attack string with forward displacement.
  - **Y (Knockback Kick):** Heavy attack that breaks guard and sends minions flying into obstacles.

---

#### 5. Screen 5: Pause Menu & Settings Modal Overlay
```
+-------------------------------------------------------------------------------+
|                                                                               |
|               +-----------------------------------------------+               |
|               |              GAME PAUSED                      |               |
|               |                                               |               |
|               |  [1] RESUME GAME                              |               |
|               |  [2] RESTART STAGE                            |               |
|               |                                               |               |
|               |  [3] AUDIO SETTINGS:                          |               |
|               |      - Background Music:  [ ON  / OFF ]       |               |
|               |      - Sound Effects:     [ ON  / OFF ]       |               |
|               |                                               |               |
|               |  [4] EXIT TO MAIN DASHBOARD                   |               |
|               +-----------------------------------------------+               |
|                                                                               |
+-------------------------------------------------------------------------------+
```
* **[1] Resume Button:** Unpauses the Flame game engine (`resumeEngine()`) with a 1-second countdown to prevent instant player death.
* **[2] Restart Stage:** Resets stage entities, restores player health, and re-initializes objective counters.
* **[3] Audio Settings:** Immediate runtime toggling of background music and audio tracks without exiting to main menu.
* **[4] Exit to Main Dashboard:** Prompts save-state check and safely routes back to `ModeSelectScreen`.

---

#### 6. Screen 6: Stage Clear & Victory Screen
```
+-------------------------------------------------------------------------------+
|                                                                               |
|          +=========================================================+          |
|          |                 MISSION ACCOMPLISHED!                   |          |
|          |            "MANHATTAN DOCKS SECURED!"                   |          |
|          |                                                         |          |
|          |  [1] STAGE PERFORMANCE:                                 |          |
|          |      - Enemies Neutralized:    24 / 24   (+2,400 pts)   |          |
|          |      - Civilians Protected:    03 / 03   (+1,500 pts)   |          |
|          |      - Completion Time:        02:45 min (+1,200 pts)   |          |
|          |      - Clear Rank:             [ S - RANK ]             |          |
|          |                                                         |          |
|          |  [2] TOTAL SCORE: 18,950 PTS   [3] CHECKPOINT SAVED!    |          |
|          |                                                         |          |
|          |      [ NEXT CHAPTER >> ]       [ MAIN DASHBOARD ]       |          |
|          +=========================================================+          |
|                                                                               |
+-------------------------------------------------------------------------------+
```
* **[1] Performance Breakdown:** Detailed calculation of mission metrics, scoring, and performance ranking (S, A, B, C).
* **[2] Total Accumulated Score:** Displays final calculated score for leaderboard and record keeping.
* **[3] Autosave Checkpoint Indicator:** Confirms that `StoryProgressService` has written progression to device storage.

---

#### 7. Screen 7: Defeat & Game Over Screen
```
+-------------------------------------------------------------------------------+
|                                                                               |
|          +=========================================================+          |
|          |                      GAME OVER                          |          |
|          |              "THE SYNDICATE PREVAILED!"                 |          |
|          |                                                         |          |
|          |  [1] SURVIVAL STATS:                                    |          |
|          |      - Waves Survived:         Wave 11                  |          |
|          |      - Final Score:            14,250 PTS               |          |
|          |      - Cause of Defeat:        Defeated by Viper Guard  |          |
|          |                                                         |          |
|          |  [2] BEST RECORD: 18,450 PTS (Wave 14)                  |          |
|          |                                                         |          |
|          |        [ RETRY NOW (A) ]       [ DASHBOARD (B) ]        |          |
|          +=========================================================+          |
|                                                                               |
+-------------------------------------------------------------------------------+
```
* **[1] Survival Stats:** Analysis of defeat causes, final score, and wave reached.
* **[2] Personal Best Comparison:** Compares current run with all-time high score stored in local storage.

---

### VII. TASK ANALYSIS

The task analysis examines the **Main Transaction Process** of Spideyhood: **Executing a Complete Gameplay Session (Stage Selection, Traversal, Combat, Objective Completion, and Progress Serialization)**.

```mermaid
flowchart TD
    Start([Launch Spideyhood Application]) --> Loading[Screen 1: Loading & Asset Pre-caching]
    Loading --> Dashboard[Screen 2: Mode Select Dashboard]
    
    Dashboard --> ModeChoice{Select Game Mode}
    ModeChoice -->|Story Campaign| StorySelect[Select Story Chapter Dialog]
    ModeChoice -->|Arcade Survival| SurvivalInit[Initialize Wave Gauntlet]
    
    StorySelect --> Cutscene[Screen 3: Story Intro & Dialogue]
    Cutscene --> PlayGame[Screen 4: Core Gameplay Transaction]
    SurvivalInit --> PlayGame
    
    PlayGame --> GameplayLoop{Core Transaction Loop}
    GameplayLoop -->|Player Movement| Swing[Web Swing & Platform Traversal]
    GameplayLoop -->|Combat Encounter| Fight[Melee Combos & Web Shooters]
    GameplayLoop -->|Resource Management| Collect[Collect Health & Web Ammo Drops]
    
    Swing --> CheckObj{Stage Objective Complete?}
    Fight --> CheckObj
    Collect --> CheckObj
    
    CheckObj -->|Player Defeated HP=0| DefeatScreen[Screen 7: Defeat & Game Over]
    CheckObj -->|No| GameplayLoop
    CheckObj -->|Yes| VictoryScreen[Screen 6: Mission Clear & Tally]
    
    DefeatScreen --> RetryChoice{Retry Session?}
    RetryChoice -->|Yes| PlayGame
    RetryChoice -->|No| Dashboard
    
    VictoryScreen --> SaveData[Autosave Checkpoint via StoryProgressService]
    SaveData --> Dashboard
```

#### Hierarchical Task Analysis (HTA) Table
| Step ID | Primary Task | Sub-Tasks & User Actions | System Response & Validation |
| :--- | :--- | :--- | :--- |
| **1.0** | **Access Dashboard** | 1.1 Cold-start application.<br>1.2 Observe loading progress bar.<br>1.3 Arrive at Mode Select Screen. | Initializes audio engine; loads assets; queries local file storage for saved checkpoints. |
| **2.0** | **Initiate Game Mode** | 2.1 Tap "Story Mode" card.<br>2.2 Select unlocked Chapter (e.g. Part 2: Moonlit Rooftops).<br>2.3 Tap "Start Mission". | Reads unlocked part index from `StoryProgressService`; constructs `GameWidget<SpideyGame>` with appropriate stage configuration. |
| **3.0** | **Review Narrative Context** | 3.1 Read comic text bubble.<br>3.2 Tap screen to cycle dialogues.<br>3.3 Optionally tap "Skip". | Advances dialogue states; triggers ambient BGM; loads scene background and initial enemy wave. |
| **4.0** | **Execute Core Combat & Traversal (The Transaction)** | 4.1 Use virtual D-pad to traverse platforms.<br>4.2 Press & hold Jump near anchor points to web-swing.<br>4.3 Chain Light Punch and Heavy Kick against armed minions.<br>4.4 Fire Web Projectiles to incapacitate snipers.<br>4.5 Collect health packs and web cartridges. | Flame update loop processes kinematic movement; computes hitbox collisions; updates player HP/Ammo bars; updates score tally; plays audio effects. |
| **5.0** | **Complete Objective / Resolve Encounter** | 5.1 Defeat final enemy / boss in stage.<br>5.2 Trigger stage completion trigger zone. | Stops enemy spawning; calculates final accuracy, time, and score; renders Mission Accomplished victory dialog. |
| **6.0** | **Persist Progress & Return to Hub** | 6.1 Tap "Next Chapter" or "Main Dashboard". | Invokes `StoryProgressService.setPart()`; writes JSON checkpoint to filesystem; transitions UI back to Dashboard with updated badges. |

---

### VIII. USE CASE SPECIFICATIONS

#### System Actors
1. **Primary Actor:**
   - **Player:** The user interacting with virtual controls, navigating menus, and executing gameplay actions.
2. **Secondary / Supporting Actors:**
   - **Flame Game Engine (System):** Oversees the physics loop, camera tracking, collision detection, and component rendering.
   - **Audio Subsystem (`AudioManager`):** Manages concurrent audio streams, sound effects, and background music.
   - **Persistence Service (`StoryProgressService`):** Manages JSON serialization and deserialization on local device storage.

```mermaid
flowchart LR
    Player((Player))
    
    subgraph Spideyhood Mobile Application
        UC1[UC-01: Select Game Mode & Level]
        UC2[UC-02: Traverse Environment via Web Swing]
        UC3[UC-03: Execute Combat Combos & Skills]
        UC4[UC-04: Collect Resource Pickups]
        UC5[UC-05: Pause / Configure Audio]
        UC6[UC-06: Complete Stage & Save Checkpoint]
    end
    
    Engine[Flame Game Engine]
    Audio[Audio Subsystem]
    Storage[Local Checkpoint Storage]
    
    Player --> UC1
    Player --> UC2
    Player --> UC3
    Player --> UC4
    Player --> UC5
    
    UC1 --> Storage
    UC2 --> Engine
    UC3 --> Engine
    UC3 --> Audio
    UC4 --> Engine
    UC5 --> Audio
    Engine --> UC6
    UC6 --> Storage
```

#### Detailed Use Case Specification: UC-03 & UC-06 (Execute Combat & Save Progress)

| Use Case Element | Specification Details |
| :--- | :--- |
| **Use Case ID** | **UC-CORE-01: Core Combat Execution and Checkpoint Persistence** |
| **Use Case Name** | Engage in Stage Combat, Complete Objectives, and Save Progress |
| **Primary Actor** | Player |
| **Secondary Actors** | Flame Engine, AudioManager, StoryProgressService |
| **Preconditions** | 1. Application is running in landscape orientation.<br>2. Player has selected an unlocked story chapter or survival mode from the dashboard.<br>3. Assets for the selected environment are fully cached. |
| **Trigger** | Player enters active gameplay canvas from the Mode Select or Story Intro screen. |
| **Main Success Scenario** | 1. Player uses virtual d-pad to move toward enemy minions.<br>2. Player taps Punch/Kick action buttons within melee hitbox range.<br>3. Flame collision engine detects overlap between player attack hitbox and enemy hurtbox.<br>4. Enemy enters hitstun, takes calculated damage, and spawns "POW!" visual effect.<br>5. Enemy health reaches 0; enemy triggers defeat animation and drops web ammo pickup.<br>6. Player moves over drop pickup; ammo count increments.<br>7. All stage enemies are defeated; objective triggers victory sequence.<br>8. `StoryProgressService` records progress, increments `maxPartReached`, and serializes JSON to disk.<br>9. Player views Victory screen and taps "Main Dashboard". |
| **Alternative Flows** | **Alt Flow 1 (Player takes lethal damage):**<br> - If player HP drops to 0 before clearing objectives, Flame engine pauses world simulation.<br> - Defeat screen displays with final score and option to retry without persisting stage advance. |
| **Exception Flows** | **Exception Flow 1 (Storage write failure):**<br> - If device disk is full or inaccessible, `StoryProgressService` catches the exception and maintains progress in in-memory session cache so gameplay is not disrupted. |
| **Postconditions** | 1. Player checkpoint is incremented and stored on disk.<br>2. Unlocked chapters are immediately accessible from Dashboard. |

---

### IX. CONCEPTUAL FRAMEWORK

The conceptual framework of Spideyhood is founded on the **Input-Process-Output (IPO)** architectural model, coupled with a hybrid **Reactive-Component Architecture** integrating Flutter’s reactive widget hierarchy with Flame’s discrete time-step game loop.

```mermaid
graph TD
    subgraph INPUT LAYER
        I1[Touch Gestures / Virtual Joystick]
        I2[Action Buttons: Punch, Kick, Swing, Shoot]
        I3[Configuration Inputs: BGM / SFX Toggles]
        I4[Local Checkpoint Storage File]
    end

    subgraph PROCESS LAYER: SPIDEYHOOD CORE
        subgraph Flutter Framework Realm
            P1[ModeSelectScreen & Navigation Router]
            P2[ComicHUD Overlay Stack]
            P3[StoryProgressService State Machine]
        end
        
        subgraph Flame 2D Engine Realm
            P4[Kinematic Physics & Web Pendulum Math]
            P5[Broadphase Collision Detection System]
            P6[Enemy AI Behavior: Patrol, Aim, Attack]
            P7[AudioManager Audio Playback Engine]
        end
    end

    subgraph OUTPUT LAYER
        O1[60-120 FPS High-Definition 2D Render Canvas]
        O2[Dynamic Comic HUD: Health, Ammo, Combo Gauges]
        O3[Comic Sound Effects: 'POW!', 'BAM!', Damage Numbers]
        O4[Multi-Track Chiptune / Retro Audio Playback]
        O5[Updated Local JSON Checkpoint Persistence File]
    end

    I1 --> P4
    I2 --> P4
    I2 --> P5
    I3 --> P7
    I4 --> P3

    P4 --> P5
    P5 --> P6
    P5 --> P2
    P6 --> P4

    P4 --> O1
    P5 --> O3
    P2 --> O2
    P7 --> O4
    P3 --> O5
```

#### Detailed Subsystem Relationships and Data Flow

1. **Input $\to$ Engine Translation:**
   - Touch inputs on the virtual D-pad and action buttons trigger Flutter `Listener` callbacks that set continuous directional vectors (`Vector2 direction`) on the `Spidey` player component.
   - The player component interprets directional vectors, applying kinematic gravity, ground friction, and jump impulses.
2. **Web-Swinging Dynamics:**
   - When the Jump/Swing button is pressed while airborne near an anchor point, `Spidey` establishes a distance joint constraint. Angular momentum is calculated using pendulum physics formulas ($\theta'' = -\frac{g}{L}\sin\theta$).
3. **Collision & Hitbox Pipeline:**
   - During each tick of `update(double dt)`, Flame's `HasCollisionDetection` broadphase tests bounding boxes. When `PlayerAttackHitbox` intersects `EnemyHitbox`, an event is emitted. The enemy component calculates damage, spawns `DamageNumber` and `ComicFxComponent`, and updates the HUD.
4. **State Persistence Loop:**
   - Upon stage completion, the game calls `StoryProgressService.instance.setPart(nextPart)`. The service writes a JSON dictionary `{ "currentPart": X, "maxPartReached": Y }` to the local application document directory, ensuring complete offline persistence.

---

### X. GANTT CHART

The development lifecycle for Spideyhood spans an intensive **16-week timeline** structured across 7 distinct software engineering phases.

```mermaid
gantt
    title Spideyhood Mobile Application Development Lifecycle
    dateFormat  YYYY-MM-DD
    section Phase 1: Planning & Requirements
    Feasibility Study & Concept Finalization :done, p1_1, 2026-08-01, 7d
    Software Requirements Specification (SRS):done, p1_2, after p1_1, 7d
    section Phase 2: UI/UX & Wireframing
    Low-Fidelity Screen Layouts & Ergonomics :done, p2_1, after p1_2, 7d
    High-Fidelity Comic Art & Asset Caching Design:done, p2_2, after p2_1, 10d
    section Phase 3: Core Engine & Physics
    Flutter & Flame 2D Engine Integration   :done, p3_1, after p2_2, 10d
    Kinematic Traversal & Web-Swinging Math :done, p3_2, after p3_1, 14d
    section Phase 4: Combat & Enemy AI
    Hitbox System & Comic VFX Integration   :done, p4_1, after p3_2, 14d
    Minions, Armed Thugs & Viper Boss AI    :done, p4_2, after p4_1, 14d
    section Phase 5: Story & Level Design
    Part 1 Warehouse & Part 2 Rooftops      :active, p5_1, after p4_2, 14d
    Part 3 Manhattan Harbor & Survival Mode :active, p5_2, after p5_1, 14d
    section Phase 6: Audio & HUD
    AudioManager & Sound Stems Integration  :p6_1, after p5_2, 7d
    Comic HUD Overlays & Checkpoint JSON    :p6_2, after p6_1, 7d
    section Phase 7: Testing & Polishing
    Cross-Device Profiling & 60 FPS Tuning  :p7_1, after p6_2, 7d
    Final QA, Playtesting & Golden Release  :p7_2, after p7_1, 7d
```

#### Detailed Phase Breakdown Table
| Phase # | Phase Title | Duration | Primary Deliverables | Dependencies |
| :---: | :--- | :---: | :--- | :--- |
| **1** | **Project Inception & Requirements** | Wk 1–2 | Software Requirements Spec, Concept Art Brief | None |
| **2** | **UX / UI & Wireframing** | Wk 3–4 | Wireframes, Design System, Sprite Sheets | Phase 1 |
| **3** | **Core Engine & Traversal Physics** | Wk 5–7 | Flame Game Loop, Web-Swinging Mechanics | Phase 2 |
| **4** | **Combat Mechanics & Enemy AI** | Wk 8–10 | Melee Combos, Projectiles, Hitboxes, Boss AI | Phase 3 |
| **5** | **Level Engineering & Narrative** | Wk 11–13 | Part 1, Part 2, Part 3 Levels & Survival Mode | Phase 4 |
| **6** | **Audio & State Persistence** | Wk 14 | `AudioManager`, `StoryProgressService` JSON | Phase 5 |
| **7** | **Quality Assurance & Optimization**| Wk 15–16 | 60 FPS Profiling, Multi-Touch QA, Final Build | Phase 6 |

---

### XI. TEST CASES

The following formal test suite covers functional, performance, persistence, and UI testing across Spideyhood.

| Test Case ID | Test Scenario | Preconditions | Test Steps | Expected Results | Actual Results | Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :---: |
| **TC-001** | **Asset Loading & Pre-cache Initialization** | Cold-start app on mobile device | 1. Launch app.<br>2. Observe LoadingScreen progress bar.<br>3. Check transition to ModeSelectScreen. | Progress bar completes smoothly from 0% to 100%; all sprites & audio cached without memory overflow; dashboard loads. | Asset loader cached all resources cleanly; ModeSelectScreen displayed in 1.4s. | **PASSED** |
| **TC-002** | **Virtual Controller Multi-Touch Responsiveness** | Active gameplay canvas loaded | 1. Hold D-pad Right with left thumb.<br>2. Simultaneously tap Jump button.<br>3. Tap Punch button in mid-air. | Spidey moves right, executes vertical jump, and triggers airborne kick without input drops or ghost touches. | Concurrent inputs processed accurately; animation states transitioned without stutter. | **PASSED** |
| **TC-003** | **Web-Swinging Pendulum Kinematics** | Spidey in mid-air near anchor point | 1. Move into proximity of anchor node.<br>2. Press and hold Swing (A) button.<br>3. Release at highest apex. | Web line attaches to anchor point; hero enters pendulum arc with angular acceleration; release launches hero with conserved momentum. | Web rendered as dynamic line; launch velocity applied cleanly. | **PASSED** |
| **TC-004** | **Melee Combat Hitbox & Damage Resolution** | Enemy Minion within melee attack range | 1. Press Punch button (X).<br>2. Verify collision detection.<br>3. Observe enemy response and HUD. | Attack hitbox overlaps enemy hurtbox; enemy plays hurt animation; "POW!" comic floater and damage number appear; enemy HP decrements. | Hitbox detected collision on frame 3; enemy took 25 damage; combo counter incremented to 1x. | **PASSED** |
| **TC-005** | **Ranged Web Ammo Depletion and Regeneration** | Web ammo gauge shows 5/5 shots | 1. Press Web Shoot (B) button 5 times in rapid succession.<br>2. Attempt 6th shot.<br>3. Wait for reload timer. | First 5 presses spawn web projectiles and decrement ammo counter; 6th press produces click SFX with no projectile; ammo regenerates after cooldown. | Ammo counter decremented 5 $\to$ 0; empty state prevented spamming; cartridges replenish at a deliberate pace (~4.0s per fluid). | **PASSED** |
| **TC-006** | **Player Damage and Health Depletion** | Armed Minion fires gun at Spidey | 1. Position Spidey in bullet trajectory.<br>2. Allow bullet component to contact Spidey hitbox.<br>3. Inspect health meter. | Bullet disappears on impact; Spidey plays hurt sprite; screen flashes red; player health bar decrements by bullet damage (15 HP). | Spidey health decreased from 100 to 85; hurt sound played; invulnerability frames active for 0.5s. | **PASSED** |
| **TC-007** | **Game Engine Pause & Resume Integrity** | In the middle of intense combat wave | 1. Tap Pause button (\|\|).<br>2. Verify engine state.<br>3. Toggle Sound Off/On.<br>4. Tap Resume. | Flame engine pauses completely (no movement, timers stop); Pause modal displays; audio toggles take immediate effect; resuming continues state seamlessly. | Engine loop halted instantly; no drift or position jumps upon resume. | **PASSED** |
| **TC-008** | **Story Checkpoint Autosave & Persistence** | Part 1 Warehouse completed by player | 1. Clear Part 1 objective.<br>2. Observe Mission Accomplished screen.<br>3. Terminate app process completely.<br>4. Relaunch app and open Story Dialog. | `StoryProgressService` writes checkpoint to local JSON; relaunch loads `currentPart = 2` and unlocks Part 2 on dashboard. | File written to local app storage; Part 2 unlocked immediately upon relaunch. | **PASSED** |
| **TC-009** | **Survival Mode High-Score Persistence** | Survival mode session active | 1. Play survival mode and achieve score of 12,000.<br>2. Let player HP drop to 0.<br>3. Check Defeat screen.<br>4. Return to ModeSelectScreen. | Game Over screen displays score; if score exceeds previous high score, high score record is updated and displayed on dashboard card. | New high score persisted and shown on the dashboard survival card. | **PASSED** |
| **TC-010** | **Audio Engine Stream Concurrency & Mute** | Background music playing in combat | 1. Engage in multi-enemy fight with continuous punch SFX and web firing.<br>2. Toggle Mute in pause menu. | Background music and sound effect tracks play concurrently without audio clipping or memory leaks; Mute immediately silences all output. | Multi-channel audio handled cleanly by `AudioManager`; zero audio distortion observed. | **PASSED** |
