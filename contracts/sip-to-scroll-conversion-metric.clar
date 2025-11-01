;; sip-to-scroll-conversion-metric
;; Quantifies how often 'water break' becomes 'timeline voyage'
;; This contract tracks hydration intentions vs actual behavior patterns

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_INPUT (err u101))
(define-constant ERR_USER_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_DATA (err u103))
(define-constant ERR_OVERFLOW (err u104))

;; Intention types
(define-constant INTENTION_WATER_BREAK u1)
(define-constant INTENTION_QUICK_CHECK u2)
(define-constant INTENTION_MINDFUL_SIP u3)

;; Behavior outcomes
(define-constant BEHAVIOR_ACTUAL_HYDRATION u1)
(define-constant BEHAVIOR_SCROLL_SESSION u2)
(define-constant BEHAVIOR_MIXED_OUTCOME u3)
(define-constant BEHAVIOR_TOTAL_DISTRACTION u4)

;; data maps and vars
;; Track user hydration intentions
(define-map user-intentions
    { user: principal }
    {
        total-intentions: uint,
        water-break-intentions: uint,
        quick-check-intentions: uint,
        mindful-sip-intentions: uint,
        last-intention-time: uint
    }
)

;; Track actual user behaviors
(define-map user-behaviors
    { user: principal }
    {
        total-behaviors: uint,
        actual-hydrations: uint,
        scroll-sessions: uint,
        mixed-outcomes: uint,
        total-distractions: uint,
        last-behavior-time: uint
    }
)

;; Track conversion rates for analysis
(define-map user-metrics
    { user: principal }
    {
        conversion-rate: uint, ;; percentage * 100 for precision
        streak-count: uint,
        best-streak: uint,
        total-sessions: uint,
        efficiency-score: uint
    }
)

;; Daily tracking for trend analysis
(define-map daily-stats
    { user: principal, day: uint }
    {
        intentions: uint,
        successful-hydrations: uint,
        scroll-time: uint,
        productivity-score: uint
    }
)

;; Global statistics
(define-data-var total-users uint u0)
(define-data-var global-intentions uint u0)
(define-data-var global-successful-hydrations uint u0)
(define-data-var global-scroll-sessions uint u0)

;; Achievement tracking
(define-map user-achievements
    { user: principal }
    {
        hydration-master: bool,
        focus-champion: bool,
        consistency-king: bool,
        mindful-sipper: bool,
        digital-detox: bool
    }
)

;; private functions
;; Calculate current day number (simplified)
(define-private (get-current-day)
    (/ stacks-block-height u144) ;; Roughly 1 day in blocks
)

;; Initialize user data if not exists
(define-private (initialize-user (user principal))
    (if (is-none (map-get? user-intentions { user: user }))
        (begin
            (map-set user-intentions { user: user }
                {
                    total-intentions: u0,
                    water-break-intentions: u0,
                    quick-check-intentions: u0,
                    mindful-sip-intentions: u0,
                    last-intention-time: stacks-block-height
                }
            )
            (map-set user-behaviors { user: user }
                {
                    total-behaviors: u0,
                    actual-hydrations: u0,
                    scroll-sessions: u0,
                    mixed-outcomes: u0,
                    total-distractions: u0,
                    last-behavior-time: stacks-block-height
                }
            )
            (map-set user-metrics { user: user }
                {
                    conversion-rate: u0,
                    streak-count: u0,
                    best-streak: u0,
                    total-sessions: u0,
                    efficiency-score: u0
                }
            )
            (var-set total-users (+ (var-get total-users) u1))
            true
        )
        true
    )
)

;; Calculate conversion rate with precision
(define-private (calculate-conversion-rate (successful uint) (total uint))
    (if (> total u0)
        (/ (* successful u10000) total) ;; Multiply by 10000 for 2 decimal precision
        u0
    )
)

;; Update user metrics after behavior recording
(define-private (update-user-metrics (user principal))
    (let (
        (behaviors (unwrap-panic (map-get? user-behaviors { user: user })))
        (current-metrics (unwrap-panic (map-get? user-metrics { user: user })))
        (successful (get actual-hydrations behaviors))
        (total (get total-behaviors behaviors))
        (new-rate (calculate-conversion-rate successful total))
    )
        (map-set user-metrics { user: user }
            (merge current-metrics {
                conversion-rate: new-rate,
                total-sessions: total,
                efficiency-score: (if (> total u0) 
                    (/ (* successful u100) total) 
                    u0
                )
            })
        )
        true
    )
)

;; Check and award achievements
(define-private (check-achievements (user principal))
    (let (
        (metrics (unwrap-panic (map-get? user-metrics { user: user })))
        (behaviors (unwrap-panic (map-get? user-behaviors { user: user })))
        (current-achievements (default-to 
            { hydration-master: false, focus-champion: false, consistency-king: false, mindful-sipper: false, digital-detox: false }
            (map-get? user-achievements { user: user })
        ))
    )
        (map-set user-achievements { user: user }
            {
                hydration-master: (or (get hydration-master current-achievements) (>= (get actual-hydrations behaviors) u100)),
                focus-champion: (or (get focus-champion current-achievements) (>= (get conversion-rate metrics) u8000)),
                consistency-king: (or (get consistency-king current-achievements) (>= (get best-streak metrics) u30)),
                mindful-sipper: (or (get mindful-sipper current-achievements) (>= (get efficiency-score metrics) u90)),
                digital-detox: (or (get digital-detox current-achievements) (< (get scroll-sessions behaviors) u10))
            }
        )
        true
    )
)

;; public functions
;; Record a hydration intention
(define-public (record-intention (intention-type uint))
    (let (
        (user tx-sender)
        (current-intentions (default-to 
            { total-intentions: u0, water-break-intentions: u0, quick-check-intentions: u0, mindful-sip-intentions: u0, last-intention-time: u0 }
            (map-get? user-intentions { user: user })
        ))
    )
        (asserts! (or (is-eq intention-type INTENTION_WATER_BREAK)
                     (is-eq intention-type INTENTION_QUICK_CHECK)
                     (is-eq intention-type INTENTION_MINDFUL_SIP)) ERR_INVALID_INPUT)
        
        (initialize-user user)
        
        (map-set user-intentions { user: user }
            {
                total-intentions: (+ (get total-intentions current-intentions) u1),
                water-break-intentions: (if (is-eq intention-type INTENTION_WATER_BREAK)
                    (+ (get water-break-intentions current-intentions) u1)
                    (get water-break-intentions current-intentions)
                ),
                quick-check-intentions: (if (is-eq intention-type INTENTION_QUICK_CHECK)
                    (+ (get quick-check-intentions current-intentions) u1)
                    (get quick-check-intentions current-intentions)
                ),
                mindful-sip-intentions: (if (is-eq intention-type INTENTION_MINDFUL_SIP)
                    (+ (get mindful-sip-intentions current-intentions) u1)
                    (get mindful-sip-intentions current-intentions)
                ),
                last-intention-time: stacks-block-height
            }
        )
        
        (var-set global-intentions (+ (var-get global-intentions) u1))
        (ok true)
    )
)

;; Record actual behavior outcome
(define-public (record-behavior (behavior-type uint) (duration-minutes uint))
    (let (
        (user tx-sender)
        (current-behaviors (default-to 
            { total-behaviors: u0, actual-hydrations: u0, scroll-sessions: u0, mixed-outcomes: u0, total-distractions: u0, last-behavior-time: u0 }
            (map-get? user-behaviors { user: user })
        ))
        (current-metrics (default-to
            { conversion-rate: u0, streak-count: u0, best-streak: u0, total-sessions: u0, efficiency-score: u0 }
            (map-get? user-metrics { user: user })
        ))
    )
        (asserts! (and (<= behavior-type u4) (> behavior-type u0)) ERR_INVALID_INPUT)
        (asserts! (< duration-minutes u1440) ERR_INVALID_INPUT) ;; Max 24 hours
        
        (initialize-user user)
        
        ;; Update behavior counts
        (map-set user-behaviors { user: user }
            {
                total-behaviors: (+ (get total-behaviors current-behaviors) u1),
                actual-hydrations: (if (is-eq behavior-type BEHAVIOR_ACTUAL_HYDRATION)
                    (+ (get actual-hydrations current-behaviors) u1)
                    (get actual-hydrations current-behaviors)
                ),
                scroll-sessions: (if (is-eq behavior-type BEHAVIOR_SCROLL_SESSION)
                    (+ (get scroll-sessions current-behaviors) u1)
                    (get scroll-sessions current-behaviors)
                ),
                mixed-outcomes: (if (is-eq behavior-type BEHAVIOR_MIXED_OUTCOME)
                    (+ (get mixed-outcomes current-behaviors) u1)
                    (get mixed-outcomes current-behaviors)
                ),
                total-distractions: (if (is-eq behavior-type BEHAVIOR_TOTAL_DISTRACTION)
                    (+ (get total-distractions current-behaviors) u1)
                    (get total-distractions current-behaviors)
                ),
                last-behavior-time: stacks-block-height
            }
        )
        
        ;; Update streak count
        (if (is-eq behavior-type BEHAVIOR_ACTUAL_HYDRATION)
            (let (
                (new-streak (+ (get streak-count current-metrics) u1))
            )
                (map-set user-metrics { user: user }
                    (merge current-metrics {
                        streak-count: new-streak,
                        best-streak: (if (> new-streak (get best-streak current-metrics))
                            new-streak
                            (get best-streak current-metrics)
                        )
                    })
                )
            )
            (map-set user-metrics { user: user }
                (merge current-metrics { streak-count: u0 })
            )
        )
        
        ;; Update global stats
        (if (is-eq behavior-type BEHAVIOR_ACTUAL_HYDRATION)
            (var-set global-successful-hydrations (+ (var-get global-successful-hydrations) u1))
            (if (is-eq behavior-type BEHAVIOR_SCROLL_SESSION)
                (var-set global-scroll-sessions (+ (var-get global-scroll-sessions) u1))
                true
            )
        )
        
        ;; Update daily stats
        (let (
            (today (get-current-day))
            (current-daily (default-to 
                { intentions: u0, successful-hydrations: u0, scroll-time: u0, productivity-score: u0 }
                (map-get? daily-stats { user: user, day: today })
            ))
        )
            (map-set daily-stats { user: user, day: today }
                {
                    intentions: (get intentions current-daily),
                    successful-hydrations: (if (is-eq behavior-type BEHAVIOR_ACTUAL_HYDRATION)
                        (+ (get successful-hydrations current-daily) u1)
                        (get successful-hydrations current-daily)
                    ),
                    scroll-time: (if (is-eq behavior-type BEHAVIOR_SCROLL_SESSION)
                        (+ (get scroll-time current-daily) duration-minutes)
                        (get scroll-time current-daily)
                    ),
                    productivity-score: (calculate-conversion-rate 
                        (get successful-hydrations current-daily)
                        (+ (get successful-hydrations current-daily) (get scroll-time current-daily))
                    )
                }
            )
        )
        
        (update-user-metrics user)
        (check-achievements user)
        (ok true)
    )
)

;; Get user's conversion rate
(define-read-only (get-conversion-rate (user principal))
    (match (map-get? user-metrics { user: user })
        metrics (ok (get conversion-rate metrics))
        ERR_USER_NOT_FOUND
    )
)

;; Get user's current streak
(define-read-only (get-current-streak (user principal))
    (match (map-get? user-metrics { user: user })
        metrics (ok (get streak-count metrics))
        ERR_USER_NOT_FOUND
    )
)

;; Get user's full statistics
(define-read-only (get-user-stats (user principal))
    (match (map-get? user-intentions { user: user })
        intentions (match (map-get? user-behaviors { user: user })
            behaviors (match (map-get? user-metrics { user: user })
                metrics (ok {
                    intentions: intentions,
                    behaviors: behaviors,
                    metrics: metrics
                })
                ERR_USER_NOT_FOUND
            )
            ERR_USER_NOT_FOUND
        )
        ERR_USER_NOT_FOUND
    )
)

;; Get global platform statistics
(define-read-only (get-global-stats)
    (ok {
        total-users: (var-get total-users),
        global-intentions: (var-get global-intentions),
        global-successful-hydrations: (var-get global-successful-hydrations),
        global-scroll-sessions: (var-get global-scroll-sessions),
        global-conversion-rate: (if (> (var-get global-intentions) u0)
            (calculate-conversion-rate (var-get global-successful-hydrations) (var-get global-intentions))
            u0
        )
    })
)

;; Get user achievements
(define-read-only (get-user-achievements (user principal))
    (ok (default-to 
        { hydration-master: false, focus-champion: false, consistency-king: false, mindful-sipper: false, digital-detox: false }
        (map-get? user-achievements { user: user })
    ))
)

;; Reset user stats (for testing or fresh start)
(define-public (reset-user-stats)
    (let ((user tx-sender))
        (map-delete user-intentions { user: user })
        (map-delete user-behaviors { user: user })
        (map-delete user-metrics { user: user })
        (map-delete user-achievements { user: user })
        (ok true)
    )
)

