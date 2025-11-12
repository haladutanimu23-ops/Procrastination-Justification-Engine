;; deadline-dilution-simulator
;; Shows how each micro-task adds 2 more days to the deadline

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-task (err u101))
(define-constant err-task-not-found (err u102))
(define-constant err-already-completed (err u103))
(define-constant err-invalid-complexity (err u104))
(define-constant base-delay-days u2)
(define-constant max-complexity-level u10)

;; Data variables
(define-data-var total-tasks-created uint u0)
(define-data-var total-delay-accumulated uint u0)
(define-data-var global-dilution-factor uint u100) ;; Percentage multiplier (100 = 1.0x)

;; Data maps
(define-map tasks
  { task-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    original-deadline: uint,
    diluted-deadline: uint,
    complexity-level: uint,
    subtask-count: uint,
    total-delay-days: uint,
    is-completed: bool,
    created-at: uint
  }
)

(define-map user-task-stats
  { user: principal }
  {
    total-tasks: uint,
    total-delays: uint,
    avg-complexity: uint,
    procrastination-score: uint
  }
)

(define-map dilution-history
  { task-id: uint, event-id: uint }
  {
    subtasks-added: uint,
    days-added: uint,
    new-deadline: uint,
    timestamp: uint
  }
)

;; Private functions
(define-private (calculate-delay (complexity uint) (subtask-count uint))
  (let
    (
      (base-delay (* base-delay-days subtask-count))
      (complexity-multiplier (+ u100 (* complexity u10)))
      (dilution-multiplier (var-get global-dilution-factor))
    )
    (/ (* base-delay complexity-multiplier dilution-multiplier) u10000)
  )
)

(define-private (calculate-procrastination-score (total-tasks uint) (total-delays uint) (avg-complexity uint))
  (if (is-eq total-tasks u0)
    u0
    (/ (* total-delays avg-complexity) total-tasks)
  )
)

(define-private (update-user-stats (user principal) (complexity uint) (delay uint))
  (let
    (
      (current-stats (default-to
        { total-tasks: u0, total-delays: u0, avg-complexity: u0, procrastination-score: u0 }
        (map-get? user-task-stats { user: user })
      ))
      (new-total-tasks (+ (get total-tasks current-stats) u1))
      (new-total-delays (+ (get total-delays current-stats) delay))
      (new-avg-complexity (/ (+ (* (get avg-complexity current-stats) (get total-tasks current-stats)) complexity) new-total-tasks))
    )
    (map-set user-task-stats
      { user: user }
      {
        total-tasks: new-total-tasks,
        total-delays: new-total-delays,
        avg-complexity: new-avg-complexity,
        procrastination-score: (calculate-procrastination-score new-total-tasks new-total-delays new-avg-complexity)
      }
    )
  )
)

;; Public functions
(define-public (create-task (title (string-ascii 100)) (description (string-utf8 500)) (deadline uint) (complexity uint))
  (let
    (
      (task-id (+ (var-get total-tasks-created) u1))
      (initial-subtasks u1)
      (delay (calculate-delay complexity initial-subtasks))
      (diluted-deadline (+ deadline delay))
    )
    (asserts! (<= complexity max-complexity-level) err-invalid-complexity)
    (asserts! (> deadline u0) err-invalid-task)
    
    (map-set tasks
      { task-id: task-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        original-deadline: deadline,
        diluted-deadline: diluted-deadline,
        complexity-level: complexity,
        subtask-count: initial-subtasks,
        total-delay-days: delay,
        is-completed: false,
        created-at: stacks-block-height
      }
    )
    
    (var-set total-tasks-created task-id)
    (var-set total-delay-accumulated (+ (var-get total-delay-accumulated) delay))
    (update-user-stats tx-sender complexity delay)
    
    (ok task-id)
  )
)

(define-public (add-subtasks (task-id uint) (subtask-count uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (new-subtask-count (+ (get subtask-count task) subtask-count))
      (additional-delay (calculate-delay (get complexity-level task) subtask-count))
      (new-total-delay (+ (get total-delay-days task) additional-delay))
      (new-deadline (+ (get diluted-deadline task) additional-delay))
      (event-id new-subtask-count)
    )
    (asserts! (is-eq (get creator task) tx-sender) err-owner-only)
    (asserts! (not (get is-completed task)) err-already-completed)
    
    (map-set tasks
      { task-id: task-id }
      (merge task {
        subtask-count: new-subtask-count,
        total-delay-days: new-total-delay,
        diluted-deadline: new-deadline
      })
    )
    
    (map-set dilution-history
      { task-id: task-id, event-id: event-id }
      {
        subtasks-added: subtask-count,
        days-added: additional-delay,
        new-deadline: new-deadline,
        timestamp: stacks-block-height
      }
    )
    
    (var-set total-delay-accumulated (+ (var-get total-delay-accumulated) additional-delay))
    (update-user-stats tx-sender (get complexity-level task) additional-delay)
    
    (ok new-deadline)
  )
)

(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get creator task) tx-sender) err-owner-only)
    (asserts! (not (get is-completed task)) err-already-completed)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { is-completed: true })
    )
    
    (ok true)
  )
)

(define-public (adjust-global-dilution-factor (new-factor uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set global-dilution-factor new-factor)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-task-stats { user: user }))
)

(define-read-only (get-dilution-history (task-id uint) (event-id uint))
  (ok (map-get? dilution-history { task-id: task-id, event-id: event-id }))
)

(define-read-only (get-total-tasks)
  (ok (var-get total-tasks-created))
)

(define-read-only (get-total-delay)
  (ok (var-get total-delay-accumulated))
)

(define-read-only (get-global-dilution-factor)
  (ok (var-get global-dilution-factor))
)

(define-read-only (calculate-estimated-delay (complexity uint) (subtasks uint))
  (ok (calculate-delay complexity subtasks))
)

(define-read-only (get-task-delay-percentage (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (original-duration (- (get original-deadline task) (get created-at task)))
      (delay (get total-delay-days task))
    )
    (if (is-eq original-duration u0)
      (ok u0)
      (ok (/ (* delay u100) original-duration))
    )
  )
)

;; public functions
;;

;; read only functions
;;

;; private functions
;;

