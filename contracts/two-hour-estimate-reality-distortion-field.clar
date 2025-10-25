;; title: two-hour-estimate-reality-distortion-field
;; version: 1.0.0
;; summary: Tracks how 'update a button' became 'rewrite the entire architecture'
;; description: A smart contract to log tasks with time estimates and track the reality distortion
;;              that occurs when simple tasks spiral into architectural rewrites.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-task-not-found (err u101))
(define-constant err-invalid-time (err u102))
(define-constant err-invalid-estimate (err u103))
(define-constant err-task-already-completed (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-tasks-logged uint u0)
(define-data-var total-distortion-factor uint u0)

;; Data Maps
(define-map tasks
  { task-id: uint }
  {
    owner: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    estimated-hours: uint,
    actual-hours: uint,
    dependencies-found: uint,
    scope-changes: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    distortion-factor: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-tasks: uint,
    completed-tasks: uint,
    total-estimated-hours: uint,
    total-actual-hours: uint,
    average-distortion: uint
  }
)

(define-map task-scope-changes
  { task-id: uint, change-index: uint }
  {
    description: (string-ascii 512),
    timestamp: uint,
    severity: uint
  }
)

;; Private Functions

(define-private (calculate-distortion (estimated uint) (actual uint))
  (if (is-eq estimated u0)
    u0
    (/ (* (- actual estimated) u100) estimated)
  )
)

(define-private (update-user-statistics (user principal) (estimated uint) (actual uint) (is-completed bool))
  (let
    (
      (current-stats (default-to
        { total-tasks: u0, completed-tasks: u0, total-estimated-hours: u0, total-actual-hours: u0, average-distortion: u0 }
        (map-get? user-stats { user: user })
      ))
      (new-total-tasks (+ (get total-tasks current-stats) u1))
      (new-completed (if is-completed (+ (get completed-tasks current-stats) u1) (get completed-tasks current-stats)))
      (new-estimated-total (+ (get total-estimated-hours current-stats) estimated))
      (new-actual-total (+ (get total-actual-hours current-stats) actual))
    )
    (map-set user-stats
      { user: user }
      {
        total-tasks: new-total-tasks,
        completed-tasks: new-completed,
        total-estimated-hours: new-estimated-total,
        total-actual-hours: new-actual-total,
        average-distortion: (if (is-eq new-estimated-total u0)
          u0
          (/ (* (- new-actual-total new-estimated-total) u100) new-estimated-total)
        )
      }
    )
  )
)

;; Public Functions

(define-public (create-task (title (string-ascii 256)) (description (string-ascii 1024)) (estimated-hours uint))
  (let
    (
      (task-id (+ (var-get task-counter) u1))
    )
    (asserts! (> estimated-hours u0) err-invalid-estimate)
    (map-set tasks
      { task-id: task-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        estimated-hours: estimated-hours,
        actual-hours: u0,
        dependencies-found: u0,
        scope-changes: u0,
        status: "in-progress",
        created-at: stacks-block-height,
        completed-at: u0,
        distortion-factor: u0
      }
    )
    (var-set task-counter task-id)
    (var-set total-tasks-logged (+ (var-get total-tasks-logged) u1))
    (update-user-statistics tx-sender estimated-hours u0 false)
    (ok task-id)
  )
)

(define-public (update-actual-time (task-id uint) (actual-hours uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (> actual-hours u0) err-invalid-time)
    (map-set tasks
      { task-id: task-id }
      (merge task { actual-hours: actual-hours })
    )
    (ok true)
  )
)

(define-public (add-dependency-discovered (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (map-set tasks
      { task-id: task-id }
      (merge task { dependencies-found: (+ (get dependencies-found task) u1) })
    )
    (ok true)
  )
)

(define-public (log-scope-change (task-id uint) (change-description (string-ascii 512)) (severity uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (change-index (get scope-changes task))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (map-set task-scope-changes
      { task-id: task-id, change-index: change-index }
      {
        description: change-description,
        timestamp: stacks-block-height,
        severity: severity
      }
    )
    (map-set tasks
      { task-id: task-id }
      (merge task { scope-changes: (+ change-index u1) })
    )
    (ok true)
  )
)

(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (distortion (calculate-distortion (get estimated-hours task) (get actual-hours task)))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status task) "completed")) err-task-already-completed)
    (asserts! (> (get actual-hours task) u0) err-invalid-time)
    (map-set tasks
      { task-id: task-id }
      (merge task {
        status: "completed",
        completed-at: stacks-block-height,
        distortion-factor: distortion
      })
    )
    (var-set total-distortion-factor (+ (var-get total-distortion-factor) distortion))
    (update-user-statistics tx-sender (get estimated-hours task) (get actual-hours task) true)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

(define-read-only (get-task-count)
  (ok (var-get task-counter))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-scope-change (task-id uint) (change-index uint))
  (ok (map-get? task-scope-changes { task-id: task-id, change-index: change-index }))
)

(define-read-only (get-global-stats)
  (ok {
    total-tasks: (var-get total-tasks-logged),
    total-distortion: (var-get total-distortion-factor),
    average-global-distortion: (if (is-eq (var-get total-tasks-logged) u0)
      u0
      (/ (var-get total-distortion-factor) (var-get total-tasks-logged))
    )
  })
)

(define-read-only (calculate-reality-gap (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (estimated (get estimated-hours task))
      (actual (get actual-hours task))
    )
    (ok {
      estimated: estimated,
      actual: actual,
      gap: (if (>= actual estimated) (- actual estimated) u0),
      distortion-percentage: (calculate-distortion estimated actual)
    })
  )
)

