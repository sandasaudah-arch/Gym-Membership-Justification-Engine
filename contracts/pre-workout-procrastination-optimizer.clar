;; Pre-Workout Procrastination Optimizer
;; Calculates optimal "too late to go now" threshold times

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-delay (err u101))
(define-constant err-user-not-found (err u102))
(define-constant err-invalid-time (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-calculation-error (err u105))

;; Maximum delay in minutes (24 hours)
(define-constant max-delay-minutes u1440)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-delays-recorded uint u0)
(define-data-var global-average-delay uint u0)

;; Data Maps

;; Store user procrastination data
(define-map user-delays
  principal
  {
    total-delays: uint,
    average-delay: uint,
    longest-delay: uint,
    shortest-delay: uint,
    last-delay-time: uint,
    excuse-count: uint
  }
)

;; Store delay history for statistical analysis
(define-map delay-history
  { user: principal, sequence: uint }
  {
    delay-minutes: uint,
    timestamp: uint,
    day-of-week: uint,
    excuse-used: (string-ascii 50)
  }
)

;; Store optimal procrastination thresholds
(define-map procrastination-thresholds
  principal
  {
    morning-threshold: uint,
    afternoon-threshold: uint,
    evening-threshold: uint,
    optimal-excuse-time: uint
  }
)

;; Store excuse templates
(define-map excuse-library
  uint
  (string-ascii 100)
)

;; Read-only functions

(define-read-only (get-user-delays (user principal))
  (ok (map-get? user-delays user))
)

(define-read-only (get-delay-history (user principal) (sequence uint))
  (ok (map-get? delay-history { user: user, sequence: sequence }))
)

(define-read-only (get-procrastination-threshold (user principal))
  (ok (map-get? procrastination-thresholds user))
)

(define-read-only (get-total-users)
  (ok (var-get total-users))
)

(define-read-only (get-global-average-delay)
  (ok (var-get global-average-delay))
)

(define-read-only (get-excuse-template (excuse-id uint))
  (ok (map-get? excuse-library excuse-id))
)

(define-read-only (calculate-optimal-threshold (user principal))
  (let
    (
      (user-data (unwrap! (map-get? user-delays user) err-user-not-found))
      (avg-delay (get average-delay user-data))
      (longest (get longest-delay user-data))
    )
    (ok {
      recommended-threshold: (/ (* avg-delay u3) u2),
      confidence-score: (if (> (get total-delays user-data) u10) u95 u50)
    })
  )
)

;; Public functions

(define-public (initialize-user)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? user-delays caller)) err-already-exists)
    (map-set user-delays caller {
      total-delays: u0,
      average-delay: u0,
      longest-delay: u0,
      shortest-delay: max-delay-minutes,
      last-delay-time: u0,
      excuse-count: u0
    })
    (map-set procrastination-thresholds caller {
      morning-threshold: u120,
      afternoon-threshold: u90,
      evening-threshold: u60,
      optimal-excuse-time: u45
    })
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (record-delay (delay-minutes uint) (day-of-week uint) (excuse (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (current-data (unwrap! (map-get? user-delays caller) err-user-not-found))
      (new-total (+ (get total-delays current-data) u1))
      (new-average (/ (+ (* (get average-delay current-data) (get total-delays current-data)) delay-minutes) new-total))
      (new-longest (if (> delay-minutes (get longest-delay current-data)) delay-minutes (get longest-delay current-data)))
      (new-shortest (if (< delay-minutes (get shortest-delay current-data)) delay-minutes (get shortest-delay current-data)))
    )
    (asserts! (<= delay-minutes max-delay-minutes) err-invalid-delay)
    (asserts! (<= day-of-week u7) err-invalid-time)
    
    ;; Update user delays
    (map-set user-delays caller {
      total-delays: new-total,
      average-delay: new-average,
      longest-delay: new-longest,
      shortest-delay: new-shortest,
      last-delay-time: stacks-block-height,
      excuse-count: (+ (get excuse-count current-data) u1)
    })
    
    ;; Record in history
    (map-set delay-history 
      { user: caller, sequence: new-total }
      {
        delay-minutes: delay-minutes,
        timestamp: stacks-block-height,
        day-of-week: day-of-week,
        excuse-used: excuse
      }
    )
    
    ;; Update global statistics
    (var-set total-delays-recorded (+ (var-get total-delays-recorded) u1))
    (update-global-average new-average)
    
    (ok new-total)
  )
)

(define-public (update-threshold (morning uint) (afternoon uint) (evening uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-some (map-get? user-delays caller)) err-user-not-found)
    (asserts! (and (<= morning max-delay-minutes) 
                   (<= afternoon max-delay-minutes) 
                   (<= evening max-delay-minutes)) err-invalid-time)
    
    (map-set procrastination-thresholds caller {
      morning-threshold: morning,
      afternoon-threshold: afternoon,
      evening-threshold: evening,
      optimal-excuse-time: (/ (+ morning afternoon evening) u3)
    })
    (ok true)
  )
)

(define-public (add-excuse-template (excuse-id uint) (excuse-text (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set excuse-library excuse-id excuse-text))
  )
)

;; Private functions

(define-private (update-global-average (new-user-avg uint))
  (let
    (
      (current-global (var-get global-average-delay))
      (total-users-count (var-get total-users))
      (new-global (/ (+ (* current-global total-users-count) new-user-avg) (+ total-users-count u1)))
    )
    (var-set global-average-delay new-global)
  )
)

;; title: pre-workout-procrastination-optimizer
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

