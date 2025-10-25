;; title: yak-shaving-depth-measurement-tool
;; version: 1.0.0
;; summary: Counts how many tangents deep you are from the original task
;; description: Measures the recursive depth of yak shaving - tracking how far you've
;;              deviated from your original goal through a chain of dependencies.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-chain-not-found (err u201))
(define-constant err-task-not-found (err u202))
(define-constant err-invalid-parent (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-max-depth-reached (err u205))
(define-constant max-depth u100)

;; Data Variables
(define-data-var chain-counter uint u0)
(define-data-var task-counter uint u0)
(define-data-var deepest-chain uint u0)
(define-data-var total-chains uint u0)

;; Data Maps
(define-map chains
  { chainid: uint }
  {
    owner: principal,
    root-task: (string-ascii 256),
    description: (string-ascii 1024),
    current-depth: uint,
    max-depth-reached: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    total-tasks: uint
  }
)

(define-map chain-tasks
  { chainid: uint, task-index: uint }
  {
    task-name: (string-ascii 256),
    description: (string-ascii 512),
    depth-level: uint,
    parent-index: uint,
    created-at: uint,
    time-spent: uint,
    is-completed: bool
  }
)

(define-map user-shaving-stats
  { user: principal }
  {
    total-chains: uint,
    completed-chains: uint,
    deepest-dive: uint,
    total-tasks-created: uint,
    average-depth: uint
  }
)

(define-map depth-analytics
  { chainid: uint }
  {
    depth-histogram: (list 20 uint),
    longest-tangent: uint,
    return-to-root-count: uint
  }
)

;; Private Functions

(define-private (update-max-depth (chainid uint) (new-depth uint))
  (let
    (
      (chain (unwrap-panic (map-get? chains { chainid: chainid })))
      (current-max (get max-depth-reached chain))
    )
    (if (> new-depth current-max)
      (begin
        (map-set chains
          { chainid: chainid }
          (merge chain { max-depth-reached: new-depth })
        )
        (if (> new-depth (var-get deepest-chain))
          (var-set deepest-chain new-depth)
          true
        )
      )
      true
    )
  )
)

(define-private (update-user-stats (user principal) (depth uint) (is-new-chain bool))
  (let
    (
      (current-stats (default-to
        { total-chains: u0, completed-chains: u0, deepest-dive: u0, total-tasks-created: u0, average-depth: u0 }
        (map-get? user-shaving-stats { user: user })
      ))
      (new-total-chains (if is-new-chain (+ (get total-chains current-stats) u1) (get total-chains current-stats)))
      (new-deepest (if (> depth (get deepest-dive current-stats)) depth (get deepest-dive current-stats)))
      (new-task-count (+ (get total-tasks-created current-stats) u1))
    )
    (map-set user-shaving-stats
      { user: user }
      {
        total-chains: new-total-chains,
        completed-chains: (get completed-chains current-stats),
        deepest-dive: new-deepest,
        total-tasks-created: new-task-count,
        average-depth: (if (is-eq new-total-chains u0)
          u0
          (/ (+ (* (get average-depth current-stats) (get total-chains current-stats)) depth) new-total-chains)
        )
      }
    )
  )
)

(define-private (calculate-chain-depth (chainid uint) (task-index uint))
  (match (map-get? chain-tasks { chainid: chainid, task-index: task-index })
    task (get depth-level task)
    u0
  )
)

;; Public Functions

(define-public (create-chain (root-task (string-ascii 256)) (description (string-ascii 1024)))
  (let
    (
      (chainid (+ (var-get chain-counter) u1))
    )
    (map-set chains
      { chainid: chainid }
      {
        owner: tx-sender,
        root-task: root-task,
        description: description,
        current-depth: u0,
        max-depth-reached: u0,
        status: "active",
        created-at: stacks-block-height,
        completed-at: u0,
        total-tasks: u0
      }
    )
    (var-set chain-counter chainid)
    (var-set total-chains (+ (var-get total-chains) u1))
    (update-user-stats tx-sender u0 true)
    (ok chainid)
  )
)

(define-public (add-tangent-task
    (chainid uint)
    (task-name (string-ascii 256))
    (description (string-ascii 512))
    (parent-index uint)
  )
  (let
    (
      (chain (unwrap! (map-get? chains { chainid: chainid }) err-chain-not-found))
      (task-index (get total-tasks chain))
      (parent-depth (if (is-eq parent-index u0) u0 (calculate-chain-depth chainid parent-index)))
      (new-depth (+ parent-depth u1))
    )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    (asserts! (< new-depth max-depth) err-max-depth-reached)
    (map-set chain-tasks
      { chainid: chainid, task-index: task-index }
      {
        task-name: task-name,
        description: description,
        depth-level: new-depth,
        parent-index: parent-index,
        created-at: stacks-block-height,
        time-spent: u0,
        is-completed: false
      }
    )
    (map-set chains
      { chainid: chainid }
      (merge chain {
        total-tasks: (+ task-index u1),
        current-depth: new-depth
      })
    )
    (update-max-depth chainid new-depth)
    (update-user-stats tx-sender new-depth false)
    (ok task-index)
  )
)

(define-public (complete-task-in-chain (chainid uint) (task-index uint) (time-spent uint))
  (let
    (
      (chain (unwrap! (map-get? chains { chainid: chainid }) err-chain-not-found))
      (task (unwrap! (map-get? chain-tasks { chainid: chainid, task-index: task-index }) err-task-not-found))
    )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    (map-set chain-tasks
      { chainid: chainid, task-index: task-index }
      (merge task {
        is-completed: true,
        time-spent: time-spent
      })
    )
    (ok true)
  )
)

(define-public (update-current-depth (chainid uint) (new-depth uint))
  (let
    (
      (chain (unwrap! (map-get? chains { chainid: chainid }) err-chain-not-found))
    )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    (map-set chains
      { chainid: chainid }
      (merge chain { current-depth: new-depth })
    )
    (update-max-depth chainid new-depth)
    (ok true)
  )
)

(define-public (complete-chain (chainid uint))
  (let
    (
      (chain (unwrap! (map-get? chains { chainid: chainid }) err-chain-not-found))
      (user-stats (unwrap! (map-get? user-shaving-stats { user: tx-sender }) err-owner-only))
    )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    (map-set chains
      { chainid: chainid }
      (merge chain {
        status: "completed",
        completed-at: stacks-block-height
      })
    )
    (map-set user-shaving-stats
      { user: tx-sender }
      (merge user-stats {
        completed-chains: (+ (get completed-chains user-stats) u1)
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-chain (chainid uint))
  (ok (map-get? chains { chainid: chainid }))
)

(define-read-only (get-chain-task (chainid uint) (task-index uint))
  (ok (map-get? chain-tasks { chainid: chainid, task-index: task-index }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-shaving-stats { user: user }))
)

(define-read-only (get-chain-count)
  (ok (var-get chain-counter))
)

(define-read-only (get-deepest-chain)
  (ok (var-get deepest-chain))
)

(define-read-only (get-global-stats)
  (ok {
    total-chains: (var-get total-chains),
    deepest-recorded: (var-get deepest-chain),
    total-chain-count: (var-get chain-counter)
  })
)

(define-read-only (calculate-tangent-distance (chainid uint) (task-index uint))
  (let
    (
      (task (unwrap! (map-get? chain-tasks { chainid: chainid, task-index: task-index }) err-task-not-found))
    )
    (ok {
      depth: (get depth-level task),
      parent: (get parent-index task),
      distance-from-root: (get depth-level task)
    })
  )
)

(define-read-only (is-task-completed (chainid uint) (task-index uint))
  (match (map-get? chain-tasks { chainid: chainid, task-index: task-index })
    task (ok (get is-completed task))
    err-task-not-found
  )
)

