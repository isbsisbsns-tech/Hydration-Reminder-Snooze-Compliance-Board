;; plant-envy-correlation-probe
;; Benchmarks your wilting vs your pothos thriving
;; This contract compares human hydration status with plant care attention

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INVALID_INPUT (err u201))
(define-constant ERR_USER_NOT_FOUND (err u202))
(define-constant ERR_PLANT_NOT_FOUND (err u203))
(define-constant ERR_INSUFFICIENT_DATA (err u204))
(define-constant ERR_OVERFLOW (err u205))

;; Health status levels
(define-constant HEALTH_THRIVING u5)
(define-constant HEALTH_HEALTHY u4)
(define-constant HEALTH_OKAY u3)
(define-constant HEALTH_STRUGGLING u2)
(define-constant HEALTH_WILTING u1)

;; Plant types for different care requirements
(define-constant PLANT_POTHOS u1)
(define-constant PLANT_SUCCULENT u2)
(define-constant PLANT_FERN u3)
(define-constant PLANT_MONSTERA u4)
(define-constant PLANT_SNAKE_PLANT u5)

;; Minimum daily water intake in ml
(define-constant MIN_DAILY_WATER_ML u2000)
(define-constant OPTIMAL_DAILY_WATER_ML u3000)

;; data maps and vars
;; Track user hydration data
(define-map user-hydration
    { user: principal }
    {
        total-water-ml: uint,
        hydration-events: uint,
        last-hydration-time: uint,
        daily-average: uint,
        health-status: uint,
        dehydration-warnings: uint
    }
)

;; Track plant data per user
(define-map user-plants
    { user: principal, plant-id: uint }
    {
        plant-type: uint,
        plant-name: (string-ascii 50),
        total-waterings: uint,
        last-watering-time: uint,
        health-status: uint,
        days-without-water: uint,
        thriving-score: uint
    }
)

;; Track wellness comparison metrics
(define-map wellness-comparison
    { user: principal }
    {
        human-wellness-score: uint,
        plant-wellness-score: uint,
        envy-coefficient: uint, ;; How much better plants are doing
        guilt-index: uint,
        total-plants: uint,
        comparison-count: uint
    }
)

;; Daily hydration tracking
(define-map daily-hydration
    { user: principal, day: uint }
    {
        water-consumed-ml: uint,
        hydration-goal-met: bool,
        plant-care-completed: bool,
        wellness-delta: int
    }
)

;; Plant care reminders and alerts
(define-map care-alerts
    { user: principal }
    {
        pending-plant-care: uint,
        pending-self-care: uint,
        last-alert-time: uint,
        alert-count: uint
    }
)

;; Global statistics
(define-data-var total-tracked-users uint u0)
(define-data-var total-plants-registered uint u0)
(define-data-var global-hydration-ml uint u0)
(define-data-var global-plant-waterings uint u0)
(define-data-var plant-superiority-cases uint u0)

;; Milestone achievements
(define-map user-milestones
    { user: principal }
    {
        hydration-champion: bool,
        plant-parent: bool,
        balanced-wellness: bool,
        self-care-priority: bool,
        consistency-star: bool
    }
)

;; private functions
;; Calculate current day
(define-private (get-current-day)
    (/ stacks-block-height u144)
)

;; Initialize user hydration tracking
(define-private (initialize-user-hydration (user principal))
    (if (is-none (map-get? user-hydration { user: user }))
        (begin
            (map-set user-hydration { user: user }
                {
                    total-water-ml: u0,
                    hydration-events: u0,
                    last-hydration-time: stacks-block-height,
                    daily-average: u0,
                    health-status: HEALTH_OKAY,
                    dehydration-warnings: u0
                }
            )
            (map-set wellness-comparison { user: user }
                {
                    human-wellness-score: u50,
                    plant-wellness-score: u50,
                    envy-coefficient: u100,
                    guilt-index: u0,
                    total-plants: u0,
                    comparison-count: u0
                }
            )
            (map-set care-alerts { user: user }
                {
                    pending-plant-care: u0,
                    pending-self-care: u0,
                    last-alert-time: stacks-block-height,
                    alert-count: u0
                }
            )
            (var-set total-tracked-users (+ (var-get total-tracked-users) u1))
            true
        )
        true
    )
)

;; Calculate health status based on hydration
(define-private (calculate-health-status (total-ml uint) (events uint))
    (let (
        (average (if (> events u0) (/ total-ml events) u0))
    )
        (if (>= average OPTIMAL_DAILY_WATER_ML)
            HEALTH_THRIVING
            (if (>= average MIN_DAILY_WATER_ML)
                HEALTH_HEALTHY
                (if (>= average u1500)
                    HEALTH_OKAY
                    (if (>= average u1000)
                        HEALTH_STRUGGLING
                        HEALTH_WILTING
                    )
                )
            )
        )
    )
)

;; Calculate plant health based on watering frequency
(define-private (calculate-plant-health (plant-type uint) (days-without-water uint))
    (if (is-eq plant-type PLANT_SUCCULENT)
        (if (<= days-without-water u14) HEALTH_THRIVING
            (if (<= days-without-water u21) HEALTH_HEALTHY HEALTH_STRUGGLING)
        )
        (if (is-eq plant-type PLANT_POTHOS)
            (if (<= days-without-water u7) HEALTH_THRIVING
                (if (<= days-without-water u10) HEALTH_HEALTHY HEALTH_WILTING)
            )
            (if (is-eq plant-type PLANT_FERN)
                (if (<= days-without-water u3) HEALTH_THRIVING
                    (if (<= days-without-water u5) HEALTH_HEALTHY HEALTH_WILTING)
                )
                (if (<= days-without-water u7) HEALTH_HEALTHY HEALTH_STRUGGLING)
            )
        )
    )
)

;; Calculate wellness comparison
(define-private (update-wellness-comparison (user principal))
    (let (
        (hydration (unwrap-panic (map-get? user-hydration { user: user })))
        (comparison (unwrap-panic (map-get? wellness-comparison { user: user })))
        (human-score (get health-status hydration))
        (total-plants (get total-plants comparison))
    )
        (if (> total-plants u0)
            (let (
                (avg-plant-score (calculate-average-plant-health user total-plants))
                (envy (if (> avg-plant-score human-score)
                    (/ (* (- avg-plant-score human-score) u100) human-score)
                    u0
                ))
            )
                (map-set wellness-comparison { user: user }
                    (merge comparison {
                        human-wellness-score: (* human-score u20),
                        plant-wellness-score: (* avg-plant-score u20),
                        envy-coefficient: (+ u100 envy),
                        guilt-index: (if (> avg-plant-score human-score)
                            (+ (get guilt-index comparison) u1)
                            (get guilt-index comparison)
                        ),
                        comparison-count: (+ (get comparison-count comparison) u1)
                    })
                )
                (if (> avg-plant-score human-score)
                    (var-set plant-superiority-cases (+ (var-get plant-superiority-cases) u1))
                    true
                )
            )
            true
        )
        true
    )
)

;; Calculate average plant health for a user
(define-private (calculate-average-plant-health (user principal) (total-plants uint))
    ;; Simplified calculation - in reality would iterate through all plants
    HEALTH_HEALTHY
)

;; Check and award milestones
(define-private (check-milestones (user principal))
    (let (
        (hydration (unwrap-panic (map-get? user-hydration { user: user })))
        (comparison (unwrap-panic (map-get? wellness-comparison { user: user })))
        (current-milestones (default-to
            { hydration-champion: false, plant-parent: false, balanced-wellness: false, self-care-priority: false, consistency-star: false }
            (map-get? user-milestones { user: user })
        ))
    )
        (map-set user-milestones { user: user }
            {
                hydration-champion: (or (get hydration-champion current-milestones) 
                    (>= (get health-status hydration) HEALTH_THRIVING)),
                plant-parent: (or (get plant-parent current-milestones)
                    (>= (get total-plants comparison) u5)),
                balanced-wellness: (or (get balanced-wellness current-milestones)
                    (and (>= (get human-wellness-score comparison) u80)
                         (>= (get plant-wellness-score comparison) u80))),
                self-care-priority: (or (get self-care-priority current-milestones)
                    (> (get human-wellness-score comparison) (get plant-wellness-score comparison))),
                consistency-star: (or (get consistency-star current-milestones)
                    (>= (get hydration-events hydration) u100))
            }
        )
        true
    )
)

;; public functions
;; Log a hydration event
(define-public (log-hydration (amount-ml uint))
    (let (
        (user tx-sender)
        (current (default-to
            { total-water-ml: u0, hydration-events: u0, last-hydration-time: u0, daily-average: u0, health-status: HEALTH_OKAY, dehydration-warnings: u0 }
            (map-get? user-hydration { user: user })
        ))
        (new-total (+ (get total-water-ml current) amount-ml))
        (new-events (+ (get hydration-events current) u1))
    )
        (asserts! (and (> amount-ml u0) (<= amount-ml u2000)) ERR_INVALID_INPUT)
        
        (initialize-user-hydration user)
        
        (let (
            (new-health (calculate-health-status new-total new-events))
        )
            (map-set user-hydration { user: user }
                {
                    total-water-ml: new-total,
                    hydration-events: new-events,
                    last-hydration-time: stacks-block-height,
                    daily-average: (/ new-total (+ (get-current-day) u1)),
                    health-status: new-health,
                    dehydration-warnings: (get dehydration-warnings current)
                }
            )
        )
        
        ;; Update daily tracking
        (let (
            (today (get-current-day))
            (daily (default-to
                { water-consumed-ml: u0, hydration-goal-met: false, plant-care-completed: false, wellness-delta: 0 }
                (map-get? daily-hydration { user: user, day: today })
            ))
            (new-daily-total (+ (get water-consumed-ml daily) amount-ml))
        )
            (map-set daily-hydration { user: user, day: today }
                {
                    water-consumed-ml: new-daily-total,
                    hydration-goal-met: (>= new-daily-total MIN_DAILY_WATER_ML),
                    plant-care-completed: (get plant-care-completed daily),
                    wellness-delta: (get wellness-delta daily)
                }
            )
        )
        
        (var-set global-hydration-ml (+ (var-get global-hydration-ml) amount-ml))
        (update-wellness-comparison user)
        (check-milestones user)
        (ok true)
    )
)

;; Register a new plant
(define-public (register-plant (plant-type uint) (plant-name (string-ascii 50)))
    (let (
        (user tx-sender)
        (comparison (unwrap-panic (map-get? wellness-comparison { user: user })))
        (plant-id (+ (get total-plants comparison) u1))
    )
        (asserts! (and (>= plant-type u1) (<= plant-type u5)) ERR_INVALID_INPUT)
        (asserts! (> (len plant-name) u0) ERR_INVALID_INPUT)
        
        (initialize-user-hydration user)
        
        (map-set user-plants { user: user, plant-id: plant-id }
            {
                plant-type: plant-type,
                plant-name: plant-name,
                total-waterings: u0,
                last-watering-time: stacks-block-height,
                health-status: HEALTH_HEALTHY,
                days-without-water: u0,
                thriving-score: u100
            }
        )
        
        (map-set wellness-comparison { user: user }
            (merge comparison {
                total-plants: plant-id
            })
        )
        
        (var-set total-plants-registered (+ (var-get total-plants-registered) u1))
        (ok plant-id)
    )
)

;; Log plant care/watering
(define-public (log-plant-care (plant-id uint))
    (let (
        (user tx-sender)
        (plant (unwrap! (map-get? user-plants { user: user, plant-id: plant-id }) ERR_PLANT_NOT_FOUND))
        (new-waterings (+ (get total-waterings plant) u1))
    )
        (map-set user-plants { user: user, plant-id: plant-id }
            (merge plant {
                total-waterings: new-waterings,
                last-watering-time: stacks-block-height,
                days-without-water: u0,
                health-status: HEALTH_THRIVING,
                thriving-score: u100
            })
        )
        
        ;; Update daily tracking
        (let (
            (today (get-current-day))
            (daily (default-to
                { water-consumed-ml: u0, hydration-goal-met: false, plant-care-completed: false, wellness-delta: 0 }
                (map-get? daily-hydration { user: user, day: today })
            ))
        )
            (map-set daily-hydration { user: user, day: today }
                (merge daily { plant-care-completed: true })
            )
        )
        
        (var-set global-plant-waterings (+ (var-get global-plant-waterings) u1))
        (update-wellness-comparison user)
        (ok true)
    )
)

;; Update plant health (called periodically)
(define-public (update-plant-status (plant-id uint))
    (let (
        (user tx-sender)
        (plant (unwrap! (map-get? user-plants { user: user, plant-id: plant-id }) ERR_PLANT_NOT_FOUND))
        (blocks-since-water (- stacks-block-height (get last-watering-time plant)))
        (days-without-water (/ blocks-since-water u144))
        (new-health (calculate-plant-health (get plant-type plant) days-without-water))
    )
        (map-set user-plants { user: user, plant-id: plant-id }
            (merge plant {
                days-without-water: days-without-water,
                health-status: new-health,
                thriving-score: (* new-health u20)
            })
        )
        
        (update-wellness-comparison user)
        (ok true)
    )
)

;; Get wellness comparison for user
(define-read-only (get-wellness-comparison (user principal))
    (match (map-get? wellness-comparison { user: user })
        comparison (ok comparison)
        ERR_USER_NOT_FOUND
    )
)

;; Get user hydration stats
(define-read-only (get-hydration-stats (user principal))
    (match (map-get? user-hydration { user: user })
        stats (ok stats)
        ERR_USER_NOT_FOUND
    )
)

;; Get plant details
(define-read-only (get-plant-info (user principal) (plant-id uint))
    (match (map-get? user-plants { user: user, plant-id: plant-id })
        plant (ok plant)
        ERR_PLANT_NOT_FOUND
    )
)

;; Get care alerts
(define-read-only (get-care-alerts (user principal))
    (match (map-get? care-alerts { user: user })
        alerts (ok alerts)
        ERR_USER_NOT_FOUND
    )
)

;; Get user milestones
(define-read-only (get-milestones (user principal))
    (ok (default-to
        { hydration-champion: false, plant-parent: false, balanced-wellness: false, self-care-priority: false, consistency-star: false }
        (map-get? user-milestones { user: user })
    ))
)

;; Get global platform statistics
(define-read-only (get-global-stats)
    (ok {
        total-tracked-users: (var-get total-tracked-users),
        total-plants-registered: (var-get total-plants-registered),
        global-hydration-ml: (var-get global-hydration-ml),
        global-plant-waterings: (var-get global-plant-waterings),
        plant-superiority-cases: (var-get plant-superiority-cases),
        average-envy-coefficient: (if (> (var-get total-tracked-users) u0)
            (/ (var-get plant-superiority-cases) (var-get total-tracked-users))
            u0
        )
    })
)

;; Get daily hydration summary
(define-read-only (get-daily-summary (user principal) (day uint))
    (match (map-get? daily-hydration { user: user, day: day })
        daily (ok daily)
        (ok { water-consumed-ml: u0, hydration-goal-met: false, plant-care-completed: false, wellness-delta: 0 })
    )
)

