;; New Year Resolution Decay Tracker
;; Monitors enthusiasm drop-off from Jan 1st to Jan 8th

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-score (err u201))
(define-constant err-user-not-found (err u202))
(define-constant err-invalid-day (err u203))
(define-constant err-already-recorded (err u204))
(define-constant err-not-initialized (err u205))

;; Maximum enthusiasm score
(define-constant max-score u100)

;; Days to track (Jan 1-8)
(define-constant tracking-days u8)

;; Data Variables
(define-data-var total-resolutions uint u0)
(define-data-var active-resolutions uint u0)
(define-data-var failed-resolutions uint u0)
(define-data-var average-decay-rate uint u0)

;; Data Maps

;; Store user resolution data
(define-map user-resolutions
  principal
  {
    year: uint,
    initial-score: uint,
    current-score: uint,
    days-tracked: uint,
    total-decay: uint,
    decay-rate: uint,
    is-active: bool,
    started-block: uint
  }
)

;; Store daily enthusiasm scores
(define-map daily-scores
  { user: principal, day: uint }
  {
    score: uint,
    timestamp: uint,
    notes: (string-ascii 100),
    workouts-completed: uint
  }
)

;; Store resolution details
(define-map resolution-details
  principal
  {
    resolution-text: (string-ascii 200),
    target-workouts: uint,
    completed-workouts: uint,
    streak-days: uint,
    best-streak: uint
  }
)

;; Store decay patterns for analysis
(define-map decay-patterns
  { user: principal, pattern-id: uint }
  {
    day-range-start: uint,
    day-range-end: uint,
    decay-amount: uint,
    decay-percentage: uint
  }
)

;; Read-only functions

(define-read-only (get-user-resolution (user principal))
  (ok (map-get? user-resolutions user))
)

(define-read-only (get-daily-score (user principal) (day uint))
  (ok (map-get? daily-scores { user: user, day: day }))
)

(define-read-only (get-resolution-details (user principal))
  (ok (map-get? resolution-details user))
)

(define-read-only (get-decay-pattern (user principal) (pattern-id uint))
  (ok (map-get? decay-patterns { user: user, pattern-id: pattern-id }))
)

(define-read-only (get-total-resolutions)
  (ok (var-get total-resolutions))
)

(define-read-only (get-active-resolutions)
  (ok (var-get active-resolutions))
)

(define-read-only (get-failed-resolutions)
  (ok (var-get failed-resolutions))
)

(define-read-only (get-average-decay-rate)
  (ok (var-get average-decay-rate))
)

(define-read-only (calculate-decay-curve (user principal))
  (let
    (
      (resolution-data (unwrap! (map-get? user-resolutions user) err-user-not-found))
      (initial (get initial-score resolution-data))
      (current (get current-score resolution-data))
      (days (get days-tracked resolution-data))
    )
    (ok {
      total-decay: (- initial current),
      decay-percentage: (if (> initial u0) (/ (* (- initial current) u100) initial) u0),
      daily-decay-rate: (if (> days u0) (/ (- initial current) days) u0),
      projected-day-zero: (if (> (get decay-rate resolution-data) u0)
        (/ current (get decay-rate resolution-data))
        u999)
    })
  )
)

;; Public functions

(define-public (start-resolution (resolution-text (string-ascii 200)) (target-workouts uint) (initial-score uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (<= initial-score max-score) err-invalid-score)
    (asserts! (is-none (map-get? user-resolutions caller)) err-already-recorded)
    
    ;; Initialize resolution
    (map-set user-resolutions caller {
      year: u2025,
      initial-score: initial-score,
      current-score: initial-score,
      days-tracked: u0,
      total-decay: u0,
      decay-rate: u0,
      is-active: true,
      started-block: stacks-block-height
    })
    
    ;; Set resolution details
    (map-set resolution-details caller {
      resolution-text: resolution-text,
      target-workouts: target-workouts,
      completed-workouts: u0,
      streak-days: u0,
      best-streak: u0
    })
    
    ;; Update global counters
    (var-set total-resolutions (+ (var-get total-resolutions) u1))
    (var-set active-resolutions (+ (var-get active-resolutions) u1))
    
    (ok true)
  )
)

(define-public (record-daily-score (day uint) (score uint) (notes (string-ascii 100)) (workouts uint))
  (let
    (
      (caller tx-sender)
      (resolution-data (unwrap! (map-get? user-resolutions caller) err-not-initialized))
      (details (unwrap! (map-get? resolution-details caller) err-not-initialized))
      (initial-score (get initial-score resolution-data))
      (new-days (+ (get days-tracked resolution-data) u1))
      (total-decay-amount (- initial-score score))
      (new-decay-rate (if (> new-days u0) (/ total-decay-amount new-days) u0))
      (new-streak (if (> workouts u0) (+ (get streak-days details) u1) u0))
    )
    (asserts! (<= score max-score) err-invalid-score)
    (asserts! (<= day tracking-days) err-invalid-day)
    (asserts! (get is-active resolution-data) err-not-initialized)
    
    ;; Record daily score
    (map-set daily-scores
      { user: caller, day: day }
      {
        score: score,
        timestamp: stacks-block-height,
        notes: notes,
        workouts-completed: workouts
      }
    )
    
    ;; Update resolution data
    (map-set user-resolutions caller
      (merge resolution-data {
        current-score: score,
        days-tracked: new-days,
        total-decay: total-decay-amount,
        decay-rate: new-decay-rate
      })
    )
    
    ;; Update resolution details
    (map-set resolution-details caller
      (merge details {
        completed-workouts: (+ (get completed-workouts details) workouts),
        streak-days: new-streak,
        best-streak: (if (> new-streak (get best-streak details)) new-streak (get best-streak details))
      })
    )
    
    ;; Check if resolution has failed (score below 20)
    (if (< score u20)
      (mark-resolution-failed caller)
      (ok true)
    )
  )
)

(define-public (record-decay-pattern (pattern-id uint) (day-start uint) (day-end uint))
  (let
    (
      (caller tx-sender)
      (resolution-data (unwrap! (map-get? user-resolutions caller) err-not-initialized))
      (start-score-data (unwrap! (map-get? daily-scores { user: caller, day: day-start }) err-invalid-day))
      (end-score-data (unwrap! (map-get? daily-scores { user: caller, day: day-end }) err-invalid-day))
      (start-score (get score start-score-data))
      (end-score (get score end-score-data))
      (decay-amount (- start-score end-score))
      (decay-pct (if (> start-score u0) (/ (* decay-amount u100) start-score) u0))
    )
    (asserts! (< day-start day-end) err-invalid-day)
    
    (map-set decay-patterns
      { user: caller, pattern-id: pattern-id }
      {
        day-range-start: day-start,
        day-range-end: day-end,
        decay-amount: decay-amount,
        decay-percentage: decay-pct
      }
    )
    
    (ok true)
  )
)

(define-public (complete-workout)
  (let
    (
      (caller tx-sender)
      (details (unwrap! (map-get? resolution-details caller) err-not-initialized))
    )
    (map-set resolution-details caller
      (merge details {
        completed-workouts: (+ (get completed-workouts details) u1)
      })
    )
    (ok true)
  )
)

(define-public (end-resolution)
  (let
    (
      (caller tx-sender)
      (resolution-data (unwrap! (map-get? user-resolutions caller) err-not-initialized))
    )
    (asserts! (get is-active resolution-data) err-not-initialized)
    
    (map-set user-resolutions caller
      (merge resolution-data { is-active: false })
    )
    
    (var-set active-resolutions (- (var-get active-resolutions) u1))
    (update-global-decay-rate (get decay-rate resolution-data))
    
    (ok true)
  )
)

;; Private functions

(define-private (mark-resolution-failed (user principal))
  (let
    (
      (resolution-data (unwrap! (map-get? user-resolutions user) err-not-initialized))
    )
    (map-set user-resolutions user
      (merge resolution-data { is-active: false })
    )
    (var-set active-resolutions (- (var-get active-resolutions) u1))
    (var-set failed-resolutions (+ (var-get failed-resolutions) u1))
    (ok true)
  )
)

(define-private (update-global-decay-rate (user-decay-rate uint))
  (let
    (
      (current-avg (var-get average-decay-rate))
      (total-completed (+ (var-get failed-resolutions) 
                         (- (var-get total-resolutions) (var-get active-resolutions))))
      (new-avg (if (> total-completed u0)
        (/ (+ (* current-avg (- total-completed u1)) user-decay-rate) total-completed)
        user-decay-rate))
    )
    (var-set average-decay-rate new-avg)
  )
)

;; title: new-year-resolution-decay-tracker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

