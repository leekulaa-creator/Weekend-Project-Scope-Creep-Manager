;; title: home-improvement-youtube-rabbit-hole-tracker
;; version: 1.0.0
;; summary: Tracks the inevitable evolution of simple home tasks into complex engineering projects
;; description: This contract manages the systematic expansion of basic household tasks 
;;              into comprehensive research projects with multi-level scope creep tracking

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TASK-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))

;; Task complexity levels
(define-constant SIMPLE-TASK u0)
(define-constant RESEARCHING-ALTERNATIVES u1)
(define-constant COMPARING-SOLUTIONS u2)
(define-constant OVER-ENGINEERING u3)
(define-constant SCOPE-CREEP-COMPLETE u4)

;; Maximum values
(define-constant MAX-RESEARCH-DEPTH u100)
(define-constant MAX-YOUTUBE-HOURS u1000)
(define-constant MAX-TOOLS-CONSIDERED u50)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Global statistics
(define-data-var total-tasks uint u0)
(define-data-var total-research-hours uint u0)
(define-data-var average-complexity-score uint u0)

;; Task registry - tracks individual home improvement tasks
(define-map task-registry
  { task-id: uint }
  {
    creator: principal,
    original-task: (string-ascii 100),
    current-scope: (string-ascii 200),
    complexity-level: uint,
    research-hours: uint,
    youtube-videos-watched: uint,
    tools-considered: uint,
    estimated-cost: uint,
    actual-progress: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Research progression tracking
(define-map research-progression
  { task-id: uint, progression-step: uint }
  {
    description: (string-ascii 150),
    time-spent: uint,
    complexity-increase: uint,
    justification: (string-ascii 100)
  }
)

;; User task counters
(define-map user-stats
  { user: principal }
  {
    total-tasks: uint,
    average-scope-expansion: uint,
    total-research-time: uint,
    max-complexity-achieved: uint
  }
)

;; Public function: Create a new home improvement task
(define-public (create-task (original-task (string-ascii 100)) (estimated-cost uint))
  (let 
    (
      (task-id (+ (var-get total-tasks) u1))
      (caller tx-sender)
    )
    (asserts! (> (len original-task) u0) ERR-INVALID-INPUT)
    (asserts! (<= estimated-cost u1000000) ERR-INVALID-INPUT)
    
    ;; Create task entry
    (map-set task-registry
      { task-id: task-id }
      {
        creator: caller,
        original-task: original-task,
        current-scope: original-task,
        complexity-level: SIMPLE-TASK,
        research-hours: u0,
        youtube-videos-watched: u0,
        tools-considered: u0,
        estimated-cost: estimated-cost,
        actual-progress: u0,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update global counters
    (var-set total-tasks task-id)
    
    ;; Initialize user stats if first task
    (if (is-none (map-get? user-stats { user: caller }))
      (map-set user-stats
        { user: caller }
        {
          total-tasks: u1,
          average-scope-expansion: u0,
          total-research-time: u0,
          max-complexity-achieved: SIMPLE-TASK
        }
      )
      (map-set user-stats
        { user: caller }
        (merge (unwrap-panic (map-get? user-stats { user: caller }))
               { total-tasks: (+ (get total-tasks (unwrap-panic (map-get? user-stats { user: caller }))) u1) })
      )
    )
    
    (ok task-id)
  )
)

;; Public function: Record research progression (scope creep)
(define-public (add-research-step 
    (task-id uint) 
    (description (string-ascii 150)) 
    (time-spent uint) 
    (complexity-increase uint)
    (justification (string-ascii 100))
  )
  (let 
    (
      (task (unwrap! (map-get? task-registry { task-id: task-id }) ERR-TASK-NOT-FOUND))
      (caller tx-sender)
      (current-steps (get-research-step-count task-id))
    )
    (asserts! (is-eq (get creator task) caller) ERR-NOT-AUTHORIZED)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (<= time-spent u24) ERR-INVALID-INPUT) ;; Max 24 hours per step
    (asserts! (<= complexity-increase u2) ERR-INVALID-INPUT) ;; Max +2 complexity per step
    
    ;; Add research step
    (map-set research-progression
      { task-id: task-id, progression-step: current-steps }
      {
        description: description,
        time-spent: time-spent,
        complexity-increase: complexity-increase,
        justification: justification
      }
    )
    
    ;; Update task with new complexity and research time
    (map-set task-registry
      { task-id: task-id }
      (merge task {
        complexity-level: (if (<= (+ (get complexity-level task) complexity-increase) SCOPE-CREEP-COMPLETE)
                            (+ (get complexity-level task) complexity-increase)
                            SCOPE-CREEP-COMPLETE),
        research-hours: (+ (get research-hours task) time-spent),
        current-scope: description,
        last-updated: stacks-block-height
      })
    )
    
    (ok current-steps)
  )
)

;; Public function: Record YouTube video watching session
(define-public (record-youtube-session (task-id uint) (videos-watched uint) (hours-spent uint))
  (let 
    (
      (task (unwrap! (map-get? task-registry { task-id: task-id }) ERR-TASK-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator task) caller) ERR-NOT-AUTHORIZED)
    (asserts! (<= videos-watched u20) ERR-INVALID-INPUT) ;; Max 20 videos per session
    (asserts! (<= hours-spent u12) ERR-INVALID-INPUT) ;; Max 12 hours per session
    
    ;; Update task with YouTube data
    (map-set task-registry
      { task-id: task-id }
      (merge task {
        youtube-videos-watched: (+ (get youtube-videos-watched task) videos-watched),
        research-hours: (+ (get research-hours task) hours-spent),
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Public function: Update task progress
(define-public (update-progress (task-id uint) (progress-percentage uint))
  (let 
    (
      (task (unwrap! (map-get? task-registry { task-id: task-id }) ERR-TASK-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator task) caller) ERR-NOT-AUTHORIZED)
    (asserts! (<= progress-percentage u100) ERR-INVALID-INPUT)
    
    ;; Update task progress
    (map-set task-registry
      { task-id: task-id }
      (merge task {
        actual-progress: progress-percentage,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Read-only function: Get task details
(define-read-only (get-task (task-id uint))
  (map-get? task-registry { task-id: task-id })
)

;; Read-only function: Get research progression for a task
(define-read-only (get-research-step (task-id uint) (step uint))
  (map-get? research-progression { task-id: task-id, progression-step: step })
)

;; Read-only function: Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Read-only function: Calculate scope expansion ratio
(define-read-only (calculate-scope-expansion-ratio (task-id uint))
  (match (map-get? task-registry { task-id: task-id })
    task 
    (let 
      (
        (original-complexity SIMPLE-TASK)
        (current-complexity (get complexity-level task))
        (research-hours (get research-hours task))
      )
      (ok {
        complexity-multiplier: (if (is-eq original-complexity u0) current-complexity (/ current-complexity original-complexity)),
        research-intensity: research-hours,
        youtube-dependency: (get youtube-videos-watched task)
      })
    )
    ERR-TASK-NOT-FOUND
  )
)

;; Read-only function: Get global statistics
(define-read-only (get-global-stats)
  {
    total-tasks: (var-get total-tasks),
    total-research-hours: (var-get total-research-hours),
    average-complexity: (var-get average-complexity-score)
  }
)

;; Private function: Get research step count for a task
(define-private (get-research-step-count (task-id uint))
  (let 
    (
      (step-counter u0)
    )
    ;; Simple counter - in a real implementation you'd track this better
    (+ step-counter u1)
  )
)

;; Private function: Calculate average complexity across all tasks
(define-private (recalculate-average-complexity)
  (let 
    (
      (total (var-get total-tasks))
    )
    (if (> total u0)
      ;; In a real implementation, you'd sum all complexity levels and divide
      (var-set average-complexity-score u2) ;; Placeholder calculation
      (var-set average-complexity-score u0)
    )
  )
)
