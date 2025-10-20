;; title: tool-acquisition-justification-generator
;; version: 1.0.0
;; summary: Creates compelling business cases for expensive specialty tools for one-time tasks
;; description: This contract systematically generates justifications for tool purchases,
;;              calculates theoretical ROI, and tracks tool utilization patterns

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-TOOL-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-JUSTIFICATION-EXISTS (err u203))
(define-constant ERR-INSUFFICIENT-USAGE (err u204))

;; Tool categories
(define-constant BASIC-TOOL u0)
(define-constant SPECIALIZED-TOOL u1)
(define-constant PROFESSIONAL-GRADE u2)
(define-constant INDUSTRIAL-GRADE u3)
(define-constant OVERKILL-CATEGORY u4)

;; ROI calculation constants
(define-constant MIN-JUSTIFIABLE-COST u50) ;; $50 minimum for justification
(define-constant MAX-TOOL-COST u10000) ;; $10,000 maximum tool cost
(define-constant PROFESSIONAL-MULTIPLIER u3) ;; 3x cost justification for "professional" look
(define-constant FUTURE-USE-MULTIPLIER u5) ;; 5x justification for "future projects"

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Global statistics
(define-data-var total-justifications uint u0)
(define-data-var total-projected-savings uint u0)
(define-data-var average-tool-cost uint u0)
(define-data-var total-actual-usage uint u0)

;; Tool justification registry
(define-map tool-justifications
  { justification-id: uint }
  {
    creator: principal,
    tool-name: (string-ascii 100),
    tool-category: uint,
    original-task: (string-ascii 150),
    tool-cost: uint,
    task-value: uint,
    projected-uses: uint,
    actual-uses: uint,
    time-savings-per-use: uint,
    quality-improvement-score: uint,
    professional-appearance-bonus: uint,
    future-project-potential: uint,
    created-at: uint,
    last-used: uint
  }
)

;; ROI calculations and business case data
(define-map roi-calculations
  { justification-id: uint }
  {
    cost-per-use: uint,
    break-even-point: uint,
    projected-roi-percentage: uint,
    time-value-calculation: uint,
    quality-premium-justification: uint,
    total-lifetime-value: uint
  }
)

;; Justification arguments - the creative reasoning
(define-map justification-arguments
  { justification-id: uint, argument-type: uint }
  {
    argument-text: (string-ascii 200),
    persuasion-score: uint,
    logic-soundness: uint,
    emotional-appeal: uint
  }
)

;; User tool inventory and statistics
(define-map user-tool-stats
  { user: principal }
  {
    total-tools-justified: uint,
    total-money-spent: uint,
    total-money-justified: uint,
    average-actual-usage: uint,
    justification-accuracy-score: uint
  }
)

;; Public function: Create a new tool justification
(define-public (create-tool-justification 
    (tool-name (string-ascii 100)) 
    (tool-category uint) 
    (original-task (string-ascii 150))
    (tool-cost uint)
    (task-value uint)
    (projected-uses uint)
  )
  (let 
    (
      (justification-id (+ (var-get total-justifications) u1))
      (caller tx-sender)
    )
    (asserts! (> (len tool-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len original-task) u0) ERR-INVALID-INPUT)
    (asserts! (>= tool-cost MIN-JUSTIFIABLE-COST) ERR-INVALID-INPUT)
    (asserts! (<= tool-cost MAX-TOOL-COST) ERR-INVALID-INPUT)
    (asserts! (<= tool-category OVERKILL-CATEGORY) ERR-INVALID-INPUT)
    (asserts! (> projected-uses u0) ERR-INVALID-INPUT)
    (asserts! (<= projected-uses u1000) ERR-INVALID-INPUT) ;; Max 1000 projected uses
    
    ;; Create justification entry
    (map-set tool-justifications
      { justification-id: justification-id }
      {
        creator: caller,
        tool-name: tool-name,
        tool-category: tool-category,
        original-task: original-task,
        tool-cost: tool-cost,
        task-value: task-value,
        projected-uses: projected-uses,
        actual-uses: u0,
        time-savings-per-use: u60, ;; Default 1 hour savings
        quality-improvement-score: u8, ;; Default quality score
        professional-appearance-bonus: (if (>= tool-category PROFESSIONAL-GRADE) u5 u0),
        future-project-potential: u10, ;; Default future potential score
        created-at: stacks-block-height,
        last-used: u0
      }
    )
    
    ;; Update global counters
    (var-set total-justifications justification-id)
    (var-set total-projected-savings (+ (var-get total-projected-savings) (* tool-cost projected-uses)))
    
    ;; Initialize user stats if first justification
    (if (is-none (map-get? user-tool-stats { user: caller }))
      (map-set user-tool-stats
        { user: caller }
        {
          total-tools-justified: u1,
          total-money-spent: tool-cost,
          total-money-justified: (* tool-cost projected-uses),
          average-actual-usage: u0,
          justification-accuracy-score: u50
        }
      )
      (let 
        (
          (current-stats (unwrap-panic (map-get? user-tool-stats { user: caller })))
        )
        (map-set user-tool-stats
          { user: caller }
          {
            total-tools-justified: (+ (get total-tools-justified current-stats) u1),
            total-money-spent: (+ (get total-money-spent current-stats) tool-cost),
            total-money-justified: (+ (get total-money-justified current-stats) (* tool-cost projected-uses)),
            average-actual-usage: (get average-actual-usage current-stats),
            justification-accuracy-score: (get justification-accuracy-score current-stats)
          }
        )
      )
    )
    
    (ok justification-id)
  )
)

;; Public function: Add justification argument
(define-public (add-justification-argument 
    (justification-id uint) 
    (argument-type uint) 
    (argument-text (string-ascii 200))
    (persuasion-score uint)
  )
  (let 
    (
      (justification (unwrap! (map-get? tool-justifications { justification-id: justification-id }) ERR-TOOL-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator justification) caller) ERR-NOT-AUTHORIZED)
    (asserts! (> (len argument-text) u0) ERR-INVALID-INPUT)
    (asserts! (<= persuasion-score u10) ERR-INVALID-INPUT)
    (asserts! (<= argument-type u5) ERR-INVALID-INPUT) ;; Max 5 argument types
    
    ;; Check if argument already exists
    (asserts! (is-none (map-get? justification-arguments { justification-id: justification-id, argument-type: argument-type }))
              ERR-JUSTIFICATION-EXISTS)
    
    ;; Add the argument
    (map-set justification-arguments
      { justification-id: justification-id, argument-type: argument-type }
      {
        argument-text: argument-text,
        persuasion-score: persuasion-score,
        logic-soundness: (calculate-logic-score argument-text),
        emotional-appeal: (calculate-emotional-score persuasion-score)
      }
    )
    
    (ok true)
  )
)

;; Public function: Record actual tool usage
(define-public (record-tool-usage (justification-id uint) (usage-time-minutes uint) (quality-achieved uint))
  (let 
    (
      (justification (unwrap! (map-get? tool-justifications { justification-id: justification-id }) ERR-TOOL-NOT-FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator justification) caller) ERR-NOT-AUTHORIZED)
    (asserts! (<= usage-time-minutes u480) ERR-INVALID-INPUT) ;; Max 8 hours
    (asserts! (<= quality-achieved u10) ERR-INVALID-INPUT) ;; Quality score 0-10
    
    ;; Update tool usage
    (map-set tool-justifications
      { justification-id: justification-id }
      (merge justification {
        actual-uses: (+ (get actual-uses justification) u1),
        time-savings-per-use: usage-time-minutes,
        quality-improvement-score: quality-achieved,
        last-used: stacks-block-height
      })
    )
    
    ;; Update global usage stats
    (var-set total-actual-usage (+ (var-get total-actual-usage) u1))
    
    (ok true)
  )
)

;; Public function: Calculate comprehensive ROI
(define-public (calculate-roi (justification-id uint))
  (let 
    (
      (justification (unwrap! (map-get? tool-justifications { justification-id: justification-id }) ERR-TOOL-NOT-FOUND))
      (caller tx-sender)
      (tool-cost (get tool-cost justification))
      (projected-uses (get projected-uses justification))
      (time-savings (get time-savings-per-use justification))
      (quality-bonus (get quality-improvement-score justification))
      (professional-bonus (get professional-appearance-bonus justification))
    )
    (asserts! (is-eq (get creator justification) caller) ERR-NOT-AUTHORIZED)
    
    (let 
      (
        (cost-per-use (if (> projected-uses u0) (/ tool-cost projected-uses) tool-cost))
        (time-value (* time-savings u25)) ;; $25/hour time value
        (quality-premium (* quality-bonus u10)) ;; $10 per quality point
        (professional-value (* professional-bonus u50)) ;; $50 professional appearance value
        (total-value-per-use (+ time-value quality-premium professional-value))
        (break-even-uses (if (> total-value-per-use u0) (/ tool-cost total-value-per-use) u999))
        (roi-percentage (if (> cost-per-use u0) 
                           (/ (* (- total-value-per-use cost-per-use) u100) cost-per-use) 
                           u0))
      )
      
      ;; Store ROI calculation
      (map-set roi-calculations
        { justification-id: justification-id }
        {
          cost-per-use: cost-per-use,
          break-even-point: break-even-uses,
          projected-roi-percentage: roi-percentage,
          time-value-calculation: time-value,
          quality-premium-justification: quality-premium,
          total-lifetime-value: (* total-value-per-use projected-uses)
        }
      )
      
      (ok {
        break-even-uses: break-even-uses,
        roi-percentage: roi-percentage,
        total-lifetime-value: (* total-value-per-use projected-uses)
      })
    )
  )
)

;; Read-only function: Get tool justification details
(define-read-only (get-tool-justification (justification-id uint))
  (map-get? tool-justifications { justification-id: justification-id })
)

;; Read-only function: Get ROI calculation
(define-read-only (get-roi-calculation (justification-id uint))
  (map-get? roi-calculations { justification-id: justification-id })
)

;; Read-only function: Get justification argument
(define-read-only (get-justification-argument (justification-id uint) (argument-type uint))
  (map-get? justification-arguments { justification-id: justification-id, argument-type: argument-type })
)

;; Read-only function: Get user tool statistics
(define-read-only (get-user-tool-stats (user principal))
  (map-get? user-tool-stats { user: user })
)

;; Read-only function: Calculate justification effectiveness score
(define-read-only (calculate-justification-effectiveness (justification-id uint))
  (match (map-get? tool-justifications { justification-id: justification-id })
    justification
    (let 
      (
        (projected (get projected-uses justification))
        (actual (get actual-uses justification))
        (efficiency-ratio (if (> projected u0) (/ (* actual u100) projected) u0))
      )
      (ok {
        usage-efficiency: efficiency-ratio,
        over-under-projection: (if (> actual projected) "over" "under"),
        justification-accuracy: (if (> efficiency-ratio u80) "accurate" "optimistic")
      })
    )
    ERR-TOOL-NOT-FOUND
  )
)

;; Read-only function: Get global tool statistics
(define-read-only (get-global-tool-stats)
  {
    total-justifications: (var-get total-justifications),
    total-projected-savings: (var-get total-projected-savings),
    average-tool-cost: (var-get average-tool-cost),
    total-actual-usage: (var-get total-actual-usage)
  }
)

;; Private function: Calculate logic score based on argument length
(define-private (calculate-logic-score (argument (string-ascii 200)))
  (let 
    (
      (length (len argument))
    )
    (if (> length u100) 
        u8  ;; Long arguments seem more logical
        (if (> length u50) u6 u4))
  )
)

;; Private function: Calculate emotional appeal score
(define-private (calculate-emotional-score (persuasion-score uint))
  (if (> persuasion-score u7)
      u9  ;; High persuasion = high emotional appeal
      (if (> persuasion-score u4) u6 u3))
)

;; Private function: Update average tool cost
(define-private (update-average-tool-cost (new-cost uint))
  (let 
    (
      (total-tools (var-get total-justifications))
      (current-average (var-get average-tool-cost))
    )
    (if (> total-tools u0)
        (var-set average-tool-cost (/ (+ (* current-average total-tools) new-cost) (+ total-tools u1)))
        (var-set average-tool-cost new-cost))
  )
)
