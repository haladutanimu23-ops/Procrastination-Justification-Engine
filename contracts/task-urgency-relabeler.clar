;; task-urgency-relabeler
;; Auto-reclassifies everything as 'research'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-task (err u201))
(define-constant err-task-not-found (err u202))
(define-constant err-invalid-category (err u203))
(define-constant err-unauthorized (err u204))

;; Urgency levels (0 = research, 1 = low, 2 = medium, 3 = high, 4 = critical)
(define-constant urgency-research u0)
(define-constant urgency-low u1)
(define-constant urgency-medium u2)
(define-constant urgency-high u3)
(define-constant urgency-critical u4)
(define-constant max-urgency-level u4)

;; Category strings
(define-constant category-research "research")
(define-constant category-planning "planning")
(define-constant category-development "development")
(define-constant category-testing "testing")
(define-constant category-documentation "documentation")

;; Data variables
(define-data-var total-tasks uint u0)
(define-data-var total-relabels uint u0)
(define-data-var auto-relabel-enabled bool true)
(define-data-var research-bias-factor uint u80) ;; 80% chance to relabel as research

;; Data maps
(define-map tasks
  { task-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    original-urgency: uint,
    current-urgency: uint,
    original-category: (string-ascii 20),
    current-category: (string-ascii 20),
    relabel-count: uint,
    is-locked: bool,
    created-at: uint,
    last-modified: uint
  }
)

(define-map relabel-history
  { task-id: uint, relabel-id: uint }
  {
    from-urgency: uint,
    to-urgency: uint,
    from-category: (string-ascii 20),
    to-category: (string-ascii 20),
    reason: (string-utf8 200),
    timestamp: uint
  }
)

(define-map user-relabel-stats
  { user: principal }
  {
    total-tasks: uint,
    total-relabels: uint,
    research-count: uint,
    justification-score: uint
  }
)

(define-map category-distribution
  { category: (string-ascii 20) }
  { count: uint }
)

;; Private functions
(define-private (should-auto-relabel (urgency uint))
  (and
    (var-get auto-relabel-enabled)
    (> urgency urgency-research)
  )
)

(define-private (get-relabel-category (original-urgency uint) (bias-factor uint))
  (if (>= bias-factor u50)
    category-research
    category-planning
  )
)

(define-private (calculate-justification-score (task-count uint) (research-count uint))
  (if (is-eq task-count u0)
    u0
    (/ (* research-count u100) task-count)
  )
)

(define-private (update-category-distribution (category (string-ascii 20)) (increment bool))
  (let
    (
      (current-count (default-to u0 (get count (map-get? category-distribution { category: category }))))
      (new-count (if increment (+ current-count u1) (if (> current-count u0) (- current-count u1) u0)))
    )
    (map-set category-distribution { category: category } { count: new-count })
  )
)

(define-private (update-user-stats (user principal) (is-research bool))
  (let
    (
      (current-stats (default-to
        { total-tasks: u0, total-relabels: u0, research-count: u0, justification-score: u0 }
        (map-get? user-relabel-stats { user: user })
      ))
      (new-total-tasks (get total-tasks current-stats))
      (new-total-relabels (+ (get total-relabels current-stats) u1))
      (new-research-count (if is-research (+ (get research-count current-stats) u1) (get research-count current-stats)))
    )
    (map-set user-relabel-stats
      { user: user }
      {
        total-tasks: new-total-tasks,
        total-relabels: new-total-relabels,
        research-count: new-research-count,
        justification-score: (calculate-justification-score new-total-tasks new-research-count)
      }
    )
  )
)

;; Public functions
(define-public (create-task (title (string-ascii 100)) (description (string-utf8 500)) (urgency uint) (category (string-ascii 20)))
  (let
    (
      (task-id (+ (var-get total-tasks) u1))
      (final-urgency (if (should-auto-relabel urgency) urgency-research urgency))
      (final-category (if (should-auto-relabel urgency) (get-relabel-category urgency (var-get research-bias-factor)) category))
      (was-relabeled (not (is-eq final-urgency urgency)))
    )
    (asserts! (<= urgency max-urgency-level) err-invalid-category)
    
    (map-set tasks
      { task-id: task-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        original-urgency: urgency,
        current-urgency: final-urgency,
        original-category: category,
        current-category: final-category,
        relabel-count: (if was-relabeled u1 u0),
        is-locked: false,
        created-at: stacks-block-height,
        last-modified: stacks-block-height
      }
    )
    
    (if was-relabeled
      (begin
        (map-set relabel-history
          { task-id: task-id, relabel-id: u1 }
          {
            from-urgency: urgency,
            to-urgency: final-urgency,
            from-category: category,
            to-category: final-category,
            reason: u"Auto-relabeled for optimal procrastination",
            timestamp: stacks-block-height
          }
        )
        (var-set total-relabels (+ (var-get total-relabels) u1))
        (update-user-stats tx-sender true)
      )
      true
    )
    
    (var-set total-tasks task-id)
    (update-category-distribution final-category true)
    
    (ok task-id)
  )
)

(define-public (relabel-task (task-id uint) (new-urgency uint) (new-category (string-ascii 20)) (reason (string-utf8 200)))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
      (new-relabel-count (+ (get relabel-count task) u1))
      (is-research (is-eq new-category category-research))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (not (get is-locked task)) err-invalid-task)
    (asserts! (<= new-urgency max-urgency-level) err-invalid-category)
    
    (update-category-distribution (get current-category task) false)
    (update-category-distribution new-category true)
    
    (map-set tasks
      { task-id: task-id }
      (merge task {
        current-urgency: new-urgency,
        current-category: new-category,
        relabel-count: new-relabel-count,
        last-modified: stacks-block-height
      })
    )
    
    (map-set relabel-history
      { task-id: task-id, relabel-id: new-relabel-count }
      {
        from-urgency: (get current-urgency task),
        to-urgency: new-urgency,
        from-category: (get current-category task),
        to-category: new-category,
        reason: reason,
        timestamp: stacks-block-height
      }
    )
    
    (var-set total-relabels (+ (var-get total-relabels) u1))
    (update-user-stats tx-sender is-research)
    
    (ok true)
  )
)

(define-public (lock-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { is-locked: true })
    )
    
    (ok true)
  )
)

(define-public (unlock-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-task-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { is-locked: false })
    )
    
    (ok true)
  )
)

(define-public (toggle-auto-relabel)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set auto-relabel-enabled (not (var-get auto-relabel-enabled)))
    (ok (var-get auto-relabel-enabled))
  )
)

(define-public (set-research-bias (new-bias uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-bias u100) err-invalid-category)
    (var-set research-bias-factor new-bias)
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks { task-id: task-id }))
)

(define-read-only (get-relabel-history (task-id uint) (relabel-id uint))
  (ok (map-get? relabel-history { task-id: task-id, relabel-id: relabel-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-relabel-stats { user: user }))
)

(define-read-only (get-category-count (category (string-ascii 20)))
  (ok (map-get? category-distribution { category: category }))
)

(define-read-only (get-total-tasks)
  (ok (var-get total-tasks))
)

(define-read-only (get-total-relabels)
  (ok (var-get total-relabels))
)

(define-read-only (is-auto-relabel-enabled)
  (ok (var-get auto-relabel-enabled))
)

(define-read-only (get-research-bias)
  (ok (var-get research-bias-factor))
)

(define-read-only (get-urgency-name (urgency uint))
  (ok
    (if (is-eq urgency u0) "research"
    (if (is-eq urgency u1) "low"
    (if (is-eq urgency u2) "medium"
    (if (is-eq urgency u3) "high"
    (if (is-eq urgency u4) "critical" "unknown")))))
  )
)

;; title: task-urgency-relabeler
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

