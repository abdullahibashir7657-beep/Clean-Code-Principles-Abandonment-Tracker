;; title: technical-debt-future-problem-deferral
;; version: 1.0.0
;; summary: Running tally of 'we'll fix this next sprint' promises
;; description: Maintains a permanent record of technical debt promises and tracks
;;              which ones were actually fixed versus indefinitely deferred (94% never fixed)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-resolved (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-status (err u205))

;; Status constants
(define-constant status-open u1)
(define-constant status-fixed u2)
(define-constant status-deferred u3)
(define-constant status-abandoned u4)

;; Priority levels
(define-constant priority-critical u5)
(define-constant priority-high u4)
(define-constant priority-medium u3)
(define-constant priority-low u2)
(define-constant priority-trivial u1)

;; data vars
;;
(define-data-var debt-counter uint u0)
(define-data-var total-debts-created uint u0)
(define-data-var total-debts-fixed uint u0)
(define-data-var total-debts-deferred uint u0)
(define-data-var total-debts-abandoned uint u0)
(define-data-var fix-rate-percentage uint u0)

;; data maps
;;

;; Map to store technical debt records
(define-map debt-records
  { debt-id: uint }
  {
    description: (string-ascii 200),
    sprint-promised: uint,
    sprint-due: uint,
    priority: uint,
    status: uint,
    created-by: principal,
    created-at: uint,
    resolved-at: (optional uint),
    resolved-by: (optional principal),
    deferred-count: uint,
    tags: (string-ascii 100)
  }
)

;; Map to track deferral history
(define-map deferral-history
  { debt-id: uint, deferral-index: uint }
  {
    previous-sprint: uint,
    new-sprint: uint,
    reason: (string-ascii 150),
    deferred-at: uint,
    deferred-by: principal
  }
)

;; Map to track user debt creation
(define-map user-debt-stats
  { user: principal }
  {
    total-created: uint,
    total-fixed: uint,
    total-deferred: uint,
    reliability-score: uint
  }
)

;; Map for sprint statistics
(define-map sprint-debt-stats
  { sprint-id: uint }
  {
    debts-promised: uint,
    debts-fixed: uint,
    debts-deferred: uint,
    completion-rate: uint
  }
)

;; Map to track debt categories
(define-map debt-categories
  { category-name: (string-ascii 50) }
  {
    total-count: uint,
    fixed-count: uint,
    deferred-count: uint
  }
)

;; public functions
;;

;; Create a new technical debt promise
(define-public (create-debt-promise
    (description (string-ascii 200))
    (sprint-promised uint)
    (sprint-due uint)
    (priority uint)
    (tags (string-ascii 100)))
  (let
    (
      (new-debt-id (+ (var-get debt-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> sprint-due sprint-promised) err-invalid-input)
    (asserts! (and (>= priority u1) (<= priority u5)) err-invalid-input)
    
    ;; Store debt record
    (map-set debt-records
      { debt-id: new-debt-id }
      {
        description: description,
        sprint-promised: sprint-promised,
        sprint-due: sprint-due,
        priority: priority,
        status: status-open,
        created-by: tx-sender,
        created-at: current-block,
        resolved-at: none,
        resolved-by: none,
        deferred-count: u0,
        tags: tags
      }
    )
    
    ;; Update counters
    (var-set debt-counter new-debt-id)
    (var-set total-debts-created (+ (var-get total-debts-created) u1))
    
    ;; Update user stats
    (match (map-get? user-debt-stats { user: tx-sender })
      user-stats
        (map-set user-debt-stats
          { user: tx-sender }
          (merge user-stats { total-created: (+ (get total-created user-stats) u1) }))
      (map-set user-debt-stats
        { user: tx-sender }
        { total-created: u1, total-fixed: u0, total-deferred: u0, reliability-score: u100 })
    )
    
    ;; Update sprint stats
    (match (map-get? sprint-debt-stats { sprint-id: sprint-due })
      sprint-stats
        (map-set sprint-debt-stats
          { sprint-id: sprint-due }
          (merge sprint-stats { debts-promised: (+ (get debts-promised sprint-stats) u1) }))
      (map-set sprint-debt-stats
        { sprint-id: sprint-due }
        { debts-promised: u1, debts-fixed: u0, debts-deferred: u0, completion-rate: u0 })
    )
    
    (ok new-debt-id)
  )
)

;; Mark a debt as fixed
(define-public (mark-debt-fixed (debt-id uint))
  (let
    (
      (debt-data (unwrap! (map-get? debt-records { debt-id: debt-id }) err-not-found))
      (current-block stacks-block-height)
    )
    ;; Check if debt is still open
    (asserts! (is-eq (get status debt-data) status-open) err-already-resolved)
    
    ;; Update debt record
    (map-set debt-records
      { debt-id: debt-id }
      (merge debt-data {
        status: status-fixed,
        resolved-at: (some current-block),
        resolved-by: (some tx-sender)
      })
    )
    
    ;; Update global counters
    (var-set total-debts-fixed (+ (var-get total-debts-fixed) u1))
    
    ;; Recalculate fix rate
    (var-set fix-rate-percentage
      (/ (* (var-get total-debts-fixed) u100)
         (var-get total-debts-created)))
    
    ;; Update user stats
    (match (map-get? user-debt-stats { user: (get created-by debt-data) })
      user-stats
        (let
          (
            (new-fixed (+ (get total-fixed user-stats) u1))
            (new-reliability (/ (* new-fixed u100) (get total-created user-stats)))
          )
          (map-set user-debt-stats
            { user: (get created-by debt-data) }
            (merge user-stats {
              total-fixed: new-fixed,
              reliability-score: new-reliability
            }))
        )
      true
    )
    
    ;; Update sprint stats
    (match (map-get? sprint-debt-stats { sprint-id: (get sprint-due debt-data) })
      sprint-stats
        (let
          (
            (new-fixed-count (+ (get debts-fixed sprint-stats) u1))
            (new-completion-rate (/ (* new-fixed-count u100) (get debts-promised sprint-stats)))
          )
          (map-set sprint-debt-stats
            { sprint-id: (get sprint-due debt-data) }
            (merge sprint-stats {
              debts-fixed: new-fixed-count,
              completion-rate: new-completion-rate
            }))
        )
      true
    )
    
    (ok true)
  )
)

;; Defer a debt to a future sprint
(define-public (defer-debt
    (debt-id uint)
    (new-sprint uint)
    (reason (string-ascii 150)))
  (let
    (
      (debt-data (unwrap! (map-get? debt-records { debt-id: debt-id }) err-not-found))
      (current-deferral-count (get deferred-count debt-data))
      (current-block stacks-block-height)
    )
    ;; Check if debt is still open
    (asserts! (is-eq (get status debt-data) status-open) err-already-resolved)
    (asserts! (> new-sprint (get sprint-due debt-data)) err-invalid-input)
    
    ;; Record deferral history
    (map-set deferral-history
      { debt-id: debt-id, deferral-index: (+ current-deferral-count u1) }
      {
        previous-sprint: (get sprint-due debt-data),
        new-sprint: new-sprint,
        reason: reason,
        deferred-at: current-block,
        deferred-by: tx-sender
      }
    )
    
    ;; Update debt record
    (map-set debt-records
      { debt-id: debt-id }
      (merge debt-data {
        sprint-due: new-sprint,
        deferred-count: (+ current-deferral-count u1),
        status: status-deferred
      })
    )
    
    ;; Update global counter
    (var-set total-debts-deferred (+ (var-get total-debts-deferred) u1))
    
    ;; Update user stats
    (match (map-get? user-debt-stats { user: (get created-by debt-data) })
      user-stats
        (map-set user-debt-stats
          { user: (get created-by debt-data) }
          (merge user-stats { total-deferred: (+ (get total-deferred user-stats) u1) }))
      true
    )
    
    (ok true)
  )
)

;; Abandon a debt (mark as won't fix)
(define-public (abandon-debt (debt-id uint) (reason (string-ascii 150)))
  (let
    (
      (debt-data (unwrap! (map-get? debt-records { debt-id: debt-id }) err-not-found))
      (current-block stacks-block-height)
    )
    ;; Only creator or contract owner can abandon
    (asserts! (or (is-eq tx-sender (get created-by debt-data))
                  (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status debt-data) status-open) err-already-resolved)
    
    ;; Update debt record
    (map-set debt-records
      { debt-id: debt-id }
      (merge debt-data {
        status: status-abandoned,
        resolved-at: (some current-block),
        resolved-by: (some tx-sender)
      })
    )
    
    ;; Update counter
    (var-set total-debts-abandoned (+ (var-get total-debts-abandoned) u1))
    
    (ok true)
  )
)

;; read only functions
;;

;; Get debt record by ID
(define-read-only (get-debt-record (debt-id uint))
  (map-get? debt-records { debt-id: debt-id })
)

;; Get deferral history for a debt
(define-read-only (get-deferral-history (debt-id uint) (deferral-index uint))
  (map-get? deferral-history { debt-id: debt-id, deferral-index: deferral-index })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-debt-stats { user: user })
)

;; Get sprint statistics
(define-read-only (get-sprint-stats (sprint-id uint))
  (map-get? sprint-debt-stats { sprint-id: sprint-id })
)

;; Get total debts created
(define-read-only (get-total-debts-created)
  (ok (var-get total-debts-created))
)

;; Get total debts fixed
(define-read-only (get-total-debts-fixed)
  (ok (var-get total-debts-fixed))
)

;; Get total debts deferred
(define-read-only (get-total-debts-deferred)
  (ok (var-get total-debts-deferred))
)

;; Get fix rate percentage
(define-read-only (get-fix-rate-percentage)
  (ok (var-get fix-rate-percentage))
)

;; Get debt counter
(define-read-only (get-debt-counter)
  (ok (var-get debt-counter))
)

;; Calculate never-fixed rate (debts not fixed)
(define-read-only (get-never-fixed-rate)
  (let
    (
      (total (var-get total-debts-created))
      (fixed (var-get total-debts-fixed))
    )
    (if (> total u0)
      (ok (/ (* (- total fixed) u100) total))
      (ok u0)
    )
  )
)

;; Check if debt is overdue (based on current block vs promised sprint)
(define-read-only (is-debt-overdue (debt-id uint) (current-sprint uint))
  (match (map-get? debt-records { debt-id: debt-id })
    debt-data
      (ok (and (is-eq (get status debt-data) status-open)
               (> current-sprint (get sprint-due debt-data))))
    err-not-found
  )
)
