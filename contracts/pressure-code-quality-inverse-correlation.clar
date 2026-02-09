;; title: pressure-code-quality-inverse-correlation
;; version: 1.0.0
;; summary: Tracks relationship between sprint velocity demands and code quality degradation
;; description: Chronicles the inverse correlation between development pressure and code quality,
;;              monitoring anti-patterns like 'utils2Final_ACTUAL.js' and providing historical analysis

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Quality score thresholds
(define-constant quality-excellent u90)
(define-constant quality-good u70)
(define-constant quality-poor u50)
(define-constant quality-critical u30)

;; data vars
;;
(define-data-var sprint-counter uint u0)
(define-data-var total-sprints-recorded uint u0)
(define-data-var total-anti-patterns uint u0)
(define-data-var average-quality-score uint u100)

;; data maps
;;

;; Map to store sprint records by sprint ID
(define-map sprint-records
  { sprint-id: uint }
  {
    velocity-target: uint,
    actual-velocity: uint,
    quality-score: uint,
    anti-patterns-count: uint,
    sprint-name: (string-ascii 50),
    recorded-at: uint,
    recorded-by: principal
  }
)

;; Map to store anti-pattern occurrences
(define-map anti-patterns
  { pattern-id: uint }
  {
    sprint-id: uint,
    pattern-name: (string-ascii 100),
    severity: uint,
    description: (string-ascii 200),
    detected-at: uint
  }
)

;; Map to track sprint participation by principal
(define-map user-sprint-records
  { user: principal, sprint-id: uint }
  { contributed: bool }
)

;; Map for correlation metrics
(define-map correlation-metrics
  { metric-id: uint }
  {
    period-start: uint,
    period-end: uint,
    avg-velocity: uint,
    avg-quality: uint,
    correlation-score: int,
    total-sprints: uint
  }
)

;; public functions
;;

;; Record a new sprint with velocity and quality metrics
(define-public (record-sprint-metrics
    (velocity-target uint)
    (actual-velocity uint)
    (quality-score uint)
    (sprint-name (string-ascii 50)))
  (let
    (
      (new-sprint-id (+ (var-get sprint-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (and (> velocity-target u0) (> actual-velocity u0)) err-invalid-input)
    (asserts! (<= quality-score u100) err-invalid-input)
    
    ;; Store sprint record
    (map-set sprint-records
      { sprint-id: new-sprint-id }
      {
        velocity-target: velocity-target,
        actual-velocity: actual-velocity,
        quality-score: quality-score,
        anti-patterns-count: u0,
        sprint-name: sprint-name,
        recorded-at: current-block,
        recorded-by: tx-sender
      }
    )
    
    ;; Update counters
    (var-set sprint-counter new-sprint-id)
    (var-set total-sprints-recorded (+ (var-get total-sprints-recorded) u1))
    
    ;; Update average quality score
    (var-set average-quality-score
      (/ (+ (* (var-get average-quality-score) (- (var-get total-sprints-recorded) u1))
            quality-score)
         (var-get total-sprints-recorded)))
    
    ;; Mark user participation
    (map-set user-sprint-records
      { user: tx-sender, sprint-id: new-sprint-id }
      { contributed: true })
    
    (ok new-sprint-id)
  )
)

;; Log an anti-pattern occurrence
(define-public (log-anti-pattern
    (sprint-id uint)
    (pattern-name (string-ascii 100))
    (severity uint)
    (description (string-ascii 200)))
  (let
    (
      (pattern-id (+ (var-get total-anti-patterns) u1))
      (sprint-data (unwrap! (map-get? sprint-records { sprint-id: sprint-id }) err-not-found))
    )
    ;; Validate severity (1-10 scale)
    (asserts! (and (>= severity u1) (<= severity u10)) err-invalid-input)
    
    ;; Store anti-pattern
    (map-set anti-patterns
      { pattern-id: pattern-id }
      {
        sprint-id: sprint-id,
        pattern-name: pattern-name,
        severity: severity,
        description: description,
        detected-at: stacks-block-height
      }
    )
    
    ;; Update sprint record with incremented anti-pattern count
    (map-set sprint-records
      { sprint-id: sprint-id }
      (merge sprint-data { anti-patterns-count: (+ (get anti-patterns-count sprint-data) u1) })
    )
    
    ;; Update total counter
    (var-set total-anti-patterns pattern-id)
    
    (ok pattern-id)
  )
)

;; Calculate and store correlation metrics for a period
(define-public (calculate-correlation-metrics
    (metric-id uint)
    (period-start uint)
    (period-end uint)
    (avg-velocity uint)
    (avg-quality uint)
    (correlation-score int)
    (total-sprints uint))
  (begin
    ;; Only contract owner can calculate metrics
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< period-start period-end) err-invalid-input)
    
    (map-set correlation-metrics
      { metric-id: metric-id }
      {
        period-start: period-start,
        period-end: period-end,
        avg-velocity: avg-velocity,
        avg-quality: avg-quality,
        correlation-score: correlation-score,
        total-sprints: total-sprints
      }
    )
    (ok true)
  )
)

;; read only functions
;;

;; Get sprint record by ID
(define-read-only (get-sprint-record (sprint-id uint))
  (map-get? sprint-records { sprint-id: sprint-id })
)

;; Get anti-pattern by ID
(define-read-only (get-anti-pattern (pattern-id uint))
  (map-get? anti-patterns { pattern-id: pattern-id })
)

;; Get correlation metrics by ID
(define-read-only (get-correlation-metrics (metric-id uint))
  (map-get? correlation-metrics { metric-id: metric-id })
)

;; Get current sprint counter
(define-read-only (get-sprint-counter)
  (ok (var-get sprint-counter))
)

;; Get total sprints recorded
(define-read-only (get-total-sprints)
  (ok (var-get total-sprints-recorded))
)

;; Get total anti-patterns detected
(define-read-only (get-total-anti-patterns)
  (ok (var-get total-anti-patterns))
)

;; Get average quality score
(define-read-only (get-average-quality-score)
  (ok (var-get average-quality-score))
)

;; Check if user participated in a sprint
(define-read-only (get-user-sprint-participation (user principal) (sprint-id uint))
  (map-get? user-sprint-records { user: user, sprint-id: sprint-id })
)

;; Get quality assessment based on score
(define-read-only (get-quality-assessment (quality-score uint))
  (if (>= quality-score quality-excellent)
    (ok "excellent")
    (if (>= quality-score quality-good)
      (ok "good")
      (if (>= quality-score quality-poor)
        (ok "poor")
        (ok "critical")
      )
    )
  )
)

;; Calculate velocity pressure ratio (actual/target * 100)
(define-read-only (calculate-velocity-pressure (sprint-id uint))
  (match (map-get? sprint-records { sprint-id: sprint-id })
    sprint-data
      (ok (/ (* (get actual-velocity sprint-data) u100)
             (get velocity-target sprint-data)))
    err-not-found
  )
)
