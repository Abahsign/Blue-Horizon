;; Marine Conservation Alliance Decentralized Autonomous Organization
;; A blockchain-based platform for coordinating ocean cleanup initiatives,
;; managing researcher credentials, expedition funding, impact rewards, and marine asset sharing

;; Security and validation error constants
(define-constant ERR-PERMISSION-DENIED (err u1))
(define-constant ERR-RESEARCHER-NOT-REGISTERED (err u2))
(define-constant ERR-RESEARCHER-DUPLICATE (err u3))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u4))
(define-constant ERR-INVALID-QUANTITY (err u5))
(define-constant ERR-EXPEDITION-NOT-FOUND (err u6))
(define-constant ERR-EXPEDITION-DUPLICATE (err u7))
(define-constant ERR-EXPEDITION-NOT-OPERATIONAL (err u8))
(define-constant ERR-INVALID-IMPACT-RATIO (err u9))
(define-constant ERR-REWARD-CLAIM-BLOCKED (err u10))
(define-constant ERR-VOTING-WINDOW-CLOSED (err u11))
(define-constant ERR-VOTE-ALREADY-CAST (err u12))
(define-constant ERR-MINIMUM-RESEARCHERS-REQUIRED (err u13))
(define-constant ERR-VALIDATION-FAILED (err u14))
(define-constant ERR-STRING-BOUNDS-EXCEEDED (err u15))

;; Alliance governance and operational parameters
(define-constant alliance-founder-address tx-sender)
(define-constant minimum-researcher-threshold u3)
(define-constant maximum-individual-impact-share u40)
(define-constant decision-voting-window u1008)
(define-constant maximum-expedition-duration u52560)

;; Marine researcher credentials and tracking
(define-map ocean-researcher-database
  principal
  {
    assigned-impact-credits: uint,
    cumulative-funding-provided: uint,
    registration-block-height: uint,
    active-researcher-status: bool
  }
)

;; Ocean expedition and cleanup mission tracking
(define-map marine-expedition-catalog
  uint
  {
    expedition-title: (string-ascii 50),
    mission-objectives: (string-ascii 200),
    required-funding-total: uint,
    current-funding-raised: uint,
    estimated-impact-score: uint,
    expedition-phase: (string-ascii 20),
    launch-block-height: uint,
    completion-block-deadline: uint,
    expedition-lead-researcher: principal
  }
)

;; Impact rewards and resource distribution tracking
(define-map expedition-impact-ledger
  uint
  {
    total-impact-achieved: uint,
    rewards-already-distributed: uint,
    last-reward-distribution-block: uint
  }
)

;; Individual researcher contribution per expedition
(define-map researcher-expedition-contributions
  { expedition-reference-id: uint, contributing-researcher: principal }
  {
    contribution-amount-provided: uint,
    contribution-block-timestamp: uint
  }
)

;; Decentralized governance decision system
(define-map alliance-governance-decisions
  uint
  {
    decision-proposer: principal,
    decision-headline: (string-ascii 100),
    detailed-decision-rationale: (string-ascii 300),
    decision-classification: (string-ascii 30),
    target-researcher-principal: (optional principal),
    requested-resource-amount: (optional uint),
    affirmative-vote-count: uint,
    negative-vote-count: uint,
    voting-closure-block: uint,
    decision-implemented: bool
  }
)

;; Researcher voting history tracking
(define-map researcher-voting-records
  { decision-reference-id: uint, voting-researcher: principal }
  { vote-recorded: bool, vote-position: (string-ascii 10) }
)

;; Alliance state tracking variables
(define-data-var next-expedition-sequence uint u1)
(define-data-var next-decision-sequence uint u1)
(define-data-var active-researcher-count uint u0)
(define-data-var total-impact-credits-issued uint u0)
(define-data-var alliance-resource-pool uint u0)

;; String validation helper functions
(define-private (validate-string-boundaries (text-input (string-ascii 300)) (min-chars uint) (max-chars uint))
  (let ((text-length (len text-input)))
    (and (>= text-length min-chars) (<= text-length max-chars))
  )
)

(define-private (validate-expedition-title-length (title (string-ascii 50)))
  (validate-string-boundaries title u1 u50)
)

(define-private (validate-mission-objectives-length (objectives (string-ascii 200)))
  (validate-string-boundaries objectives u1 u200)
)

(define-private (validate-decision-headline-length (headline (string-ascii 100)))
  (validate-string-boundaries headline u1 u100)
)

(define-private (validate-decision-rationale-length (rationale (string-ascii 300)))
  (validate-string-boundaries rationale u1 u300)
)

(define-private (validate-decision-classification (classification (string-ascii 30)))
  (or (is-eq classification "ADD_MEMBER")
      (is-eq classification "REMOVE_MEMBER")
      (is-eq classification "FUND_ALLOCATION")
      (is-eq classification "POLICY_CHANGE")
      (is-eq classification "OTHER"))
)

(define-private (validate-target-researcher-required (classification (string-ascii 30)) (target-principal (optional principal)))
  (if (or (is-eq classification "ADD_MEMBER") (is-eq classification "REMOVE_MEMBER"))
    (is-some target-principal)
    true
  )
)

(define-private (validate-resource-amount-required (classification (string-ascii 30)) (amount (optional uint)))
  (if (is-eq classification "FUND_ALLOCATION")
    (match amount
      some-value (> some-value u0)
      false
    )
    true
  )
)

;; Researcher registration and management
(define-public (onboard-new-researcher (researcher-principal principal) (initial-impact-credits uint))
  (let (
    (existing-researcher (map-get? ocean-researcher-database researcher-principal))
    (current-total-credits (var-get total-impact-credits-issued))
    (updated-total-credits (+ current-total-credits initial-impact-credits))
    (calculated-impact-percentage (/ (* initial-impact-credits u100) updated-total-credits))
  )
    (asserts! (is-none existing-researcher) ERR-RESEARCHER-DUPLICATE)
    (asserts! (<= calculated-impact-percentage maximum-individual-impact-share) ERR-INVALID-IMPACT-RATIO)
    (asserts! (> initial-impact-credits u0) ERR-INVALID-QUANTITY)
    
    (map-set ocean-researcher-database researcher-principal {
      assigned-impact-credits: initial-impact-credits,
      cumulative-funding-provided: u0,
      registration-block-height: block-height,
      active-researcher-status: true
    })
    
    (var-set active-researcher-count (+ (var-get active-researcher-count) u1))
    (var-set total-impact-credits-issued updated-total-credits)
    
    (ok true)
  )
)

(define-public (remove-researcher-access (target-researcher principal))
  (let (
    (researcher-record (unwrap! (map-get? ocean-researcher-database target-researcher) ERR-RESEARCHER-NOT-REGISTERED))
    (researcher-credits (get assigned-impact-credits researcher-record))
    (current-researcher-count (var-get active-researcher-count))
    (current-credits-issued (var-get total-impact-credits-issued))
  )
    (asserts! (is-eq tx-sender alliance-founder-address) ERR-PERMISSION-DENIED)
    (asserts! (get active-researcher-status researcher-record) ERR-RESEARCHER-NOT-REGISTERED)
    (asserts! (> current-researcher-count minimum-researcher-threshold) ERR-MINIMUM-RESEARCHERS-REQUIRED)
    (asserts! (>= current-credits-issued researcher-credits) ERR-INVALID-QUANTITY)
    
    (map-set ocean-researcher-database target-researcher 
      {
        assigned-impact-credits: (get assigned-impact-credits researcher-record),
        cumulative-funding-provided: (get cumulative-funding-provided researcher-record),
        registration-block-height: (get registration-block-height researcher-record),
        active-researcher-status: false
      }
    )
    
    (var-set active-researcher-count (- current-researcher-count u1))
    (var-set total-impact-credits-issued (- current-credits-issued researcher-credits))
    
    (ok true)
  )
)

;; Ocean expedition creation and funding
(define-public (initialize-marine-expedition 
  (expedition-title (string-ascii 50))
  (mission-objectives (string-ascii 200))
  (funding-requirement uint)
  (projected-impact uint)
  (duration-blocks uint)
)
  (let (
    (expedition-id (var-get next-expedition-sequence))
    (initiator-record (unwrap! (map-get? ocean-researcher-database tx-sender) ERR-RESEARCHER-NOT-REGISTERED))
    (validated-title expedition-title)
    (validated-objectives mission-objectives)
    (validated-duration duration-blocks)
    (validated-impact projected-impact)
  )
    (asserts! (get active-researcher-status initiator-record) ERR-PERMISSION-DENIED)
    (asserts! (validate-expedition-title-length validated-title) ERR-STRING-BOUNDS-EXCEEDED)
    (asserts! (validate-mission-objectives-length validated-objectives) ERR-STRING-BOUNDS-EXCEEDED)
    (asserts! (> funding-requirement u0) ERR-INVALID-QUANTITY)
    (asserts! (>= validated-impact u0) ERR-INVALID-QUANTITY)
    (asserts! (and (> validated-duration u0) (<= validated-duration maximum-expedition-duration)) ERR-VALIDATION-FAILED)
    (asserts! (<= validated-duration (- u340282366920938463463374607431768211455 block-height)) ERR-VALIDATION-FAILED)
    
    (map-set marine-expedition-catalog expedition-id {
      expedition-title: validated-title,
      mission-objectives: validated-objectives,
      required-funding-total: funding-requirement,
      current-funding-raised: u0,
      estimated-impact-score: validated-impact,
      expedition-phase: "FUNDING",
      launch-block-height: block-height,
      completion-block-deadline: (+ block-height validated-duration),
      expedition-lead-researcher: tx-sender
    })
    
    (map-set expedition-impact-ledger expedition-id {
      total-impact-achieved: u0,
      rewards-already-distributed: u0,
      last-reward-distribution-block: u0
    })
    
    (var-set next-expedition-sequence (+ expedition-id u1))
    
    (ok expedition-id)
  )
)

(define-public (contribute-to-expedition (expedition-id uint) (funding-amount uint))
  (let (
    (expedition-record (unwrap! (map-get? marine-expedition-catalog expedition-id) ERR-EXPEDITION-NOT-FOUND))
    (contributor-record (unwrap! (map-get? ocean-researcher-database tx-sender) ERR-RESEARCHER-NOT-REGISTERED))
    (current-raised (get current-funding-raised expedition-record))
    (total-required (get required-funding-total expedition-record))
    (updated-raised (+ current-raised funding-amount))
    (current-pool (var-get alliance-resource-pool))
    (contributor-total (get cumulative-funding-provided contributor-record))
  )
    (asserts! (get active-researcher-status contributor-record) ERR-PERMISSION-DENIED)
    (asserts! (is-eq (get expedition-phase expedition-record) "FUNDING") ERR-EXPEDITION-NOT-OPERATIONAL)
    (asserts! (> funding-amount u0) ERR-INVALID-QUANTITY)
    (asserts! (<= updated-raised total-required) ERR-INVALID-QUANTITY)
    (asserts! (<= funding-amount (- u340282366920938463463374607431768211455 current-pool)) ERR-INVALID-QUANTITY)
    (asserts! (<= funding-amount (- u340282366920938463463374607431768211455 contributor-total)) ERR-INVALID-QUANTITY)
    
    (map-set researcher-expedition-contributions 
      { expedition-reference-id: expedition-id, contributing-researcher: tx-sender }
      {
        contribution-amount-provided: funding-amount,
        contribution-block-timestamp: block-height
      }
    )
    
    (map-set marine-expedition-catalog expedition-id 
      {
        expedition-title: (get expedition-title expedition-record),
        mission-objectives: (get mission-objectives expedition-record),
        required-funding-total: (get required-funding-total expedition-record),
        current-funding-raised: updated-raised,
        estimated-impact-score: (get estimated-impact-score expedition-record),
        expedition-phase: (if (is-eq updated-raised total-required) "ACTIVE" "FUNDING"),
        launch-block-height: (get launch-block-height expedition-record),
        completion-block-deadline: (get completion-block-deadline expedition-record),
        expedition-lead-researcher: (get expedition-lead-researcher expedition-record)
      }
    )
    
    (map-set ocean-researcher-database tx-sender 
      {
        assigned-impact-credits: (get assigned-impact-credits contributor-record),
        cumulative-funding-provided: (+ contributor-total funding-amount),
        registration-block-height: (get registration-block-height contributor-record),
        active-researcher-status: (get active-researcher-status contributor-record)
      }
    )
    
    (var-set alliance-resource-pool (+ current-pool funding-amount))
    
    (ok true)
  )
)

(define-public (record-expedition-impact (expedition-id uint) (impact-achieved uint))
  (let (
    (expedition-record (unwrap! (map-get? marine-expedition-catalog expedition-id) ERR-EXPEDITION-NOT-FOUND))
    (impact-record (unwrap! (map-get? expedition-impact-ledger expedition-id) ERR-EXPEDITION-NOT-FOUND))
    (current-pool (var-get alliance-resource-pool))
    (current-total-impact (get total-impact-achieved impact-record))
  )
    (asserts! (is-eq tx-sender (get expedition-lead-researcher expedition-record)) ERR-PERMISSION-DENIED)
    (asserts! (is-eq (get expedition-phase expedition-record) "ACTIVE") ERR-EXPEDITION-NOT-OPERATIONAL)
    (asserts! (> impact-achieved u0) ERR-INVALID-QUANTITY)
    (asserts! (<= impact-achieved (- u340282366920938463463374607431768211455 current-pool)) ERR-INVALID-QUANTITY)
    (asserts! (<= impact-achieved (- u340282366920938463463374607431768211455 current-total-impact)) ERR-INVALID-QUANTITY)
    
    (map-set expedition-impact-ledger expedition-id 
      {
        total-impact-achieved: (+ current-total-impact impact-achieved),
        rewards-already-distributed: (get rewards-already-distributed impact-record),
        last-reward-distribution-block: (get last-reward-distribution-block impact-record)
      }
    )
    
    (var-set alliance-resource-pool (+ current-pool impact-achieved))
    
    (ok true)
  )
)

;; Impact reward distribution
(define-public (distribute-expedition-rewards (expedition-id uint))
  (let (
    (expedition-record (unwrap! (map-get? marine-expedition-catalog expedition-id) ERR-EXPEDITION-NOT-FOUND))
    (impact-record (unwrap! (map-get? expedition-impact-ledger expedition-id) ERR-EXPEDITION-NOT-FOUND))
    (total-impact (get total-impact-achieved impact-record))
    (distributed-rewards (get rewards-already-distributed impact-record))
    (available-rewards (- total-impact distributed-rewards))
  )
    (asserts! (is-eq tx-sender (get expedition-lead-researcher expedition-record)) ERR-PERMISSION-DENIED)
    (asserts! (> available-rewards u0) ERR-INSUFFICIENT-RESOURCES)
    
    (map-set expedition-impact-ledger expedition-id 
      {
        total-impact-achieved: (get total-impact-achieved impact-record),
        rewards-already-distributed: total-impact,
        last-reward-distribution-block: block-height
      }
    )
    
    (ok available-rewards)
  )
)

(define-read-only (calculate-researcher-reward-share (expedition-id uint) (researcher-principal principal))
  (let (
    (expedition-record (map-get? marine-expedition-catalog expedition-id))
    (contribution-record (map-get? researcher-expedition-contributions { expedition-reference-id: expedition-id, contributing-researcher: researcher-principal }))
  )
    (match expedition-record
      expedition (match contribution-record
        contribution (let (
          (researcher-contribution (get contribution-amount-provided contribution))
          (total-expedition-funding (get current-funding-raised expedition))
        )
          (if (> total-expedition-funding u0)
            (some (/ (* researcher-contribution u100) total-expedition-funding))
            none
          )
        )
        none
      )
      none
    )
  )
)

;; Decentralized governance system
(define-public (propose-alliance-decision 
  (decision-headline (string-ascii 100))
  (decision-rationale (string-ascii 300))
  (decision-classification (string-ascii 30))
  (target-researcher (optional principal))
  (resource-amount (optional uint))
)
  (let (
    (decision-id (var-get next-decision-sequence))
    (proposer-record (unwrap! (map-get? ocean-researcher-database tx-sender) ERR-RESEARCHER-NOT-REGISTERED))
    (validated-headline decision-headline)
    (validated-rationale decision-rationale)
    (validated-classification decision-classification)
  )
    (asserts! (get active-researcher-status proposer-record) ERR-PERMISSION-DENIED)
    (asserts! (validate-decision-headline-length validated-headline) ERR-STRING-BOUNDS-EXCEEDED)
    (asserts! (validate-decision-rationale-length validated-rationale) ERR-STRING-BOUNDS-EXCEEDED)
    (asserts! (validate-decision-classification validated-classification) ERR-VALIDATION-FAILED)
    (asserts! (validate-target-researcher-required validated-classification target-researcher) ERR-VALIDATION-FAILED)
    (asserts! (validate-resource-amount-required validated-classification resource-amount) ERR-INVALID-QUANTITY)
    (asserts! (<= decision-voting-window (- u340282366920938463463374607431768211455 block-height)) ERR-VALIDATION-FAILED)
    
    (map-set alliance-governance-decisions decision-id {
      decision-proposer: tx-sender,
      decision-headline: validated-headline,
      detailed-decision-rationale: validated-rationale,
      decision-classification: validated-classification,
      target-researcher-principal: target-researcher,
      requested-resource-amount: resource-amount,
      affirmative-vote-count: u0,
      negative-vote-count: u0,
      voting-closure-block: (+ block-height decision-voting-window),
      decision-implemented: false
    })
    
    (var-set next-decision-sequence (+ decision-id u1))
    
    (ok decision-id)
  )
)

(define-public (submit-decision-vote (decision-id uint) (vote-affirmative bool))
  (let (
    (decision-record (unwrap! (map-get? alliance-governance-decisions decision-id) ERR-EXPEDITION-NOT-FOUND))
    (voter-record (unwrap! (map-get? ocean-researcher-database tx-sender) ERR-RESEARCHER-NOT-REGISTERED))
    (existing-vote (map-get? researcher-voting-records { decision-reference-id: decision-id, voting-researcher: tx-sender }))
    (voter-credits (get assigned-impact-credits voter-record))
    (current-affirmative (get affirmative-vote-count decision-record))
    (current-negative (get negative-vote-count decision-record))
  )
    (asserts! (get active-researcher-status voter-record) ERR-PERMISSION-DENIED)
    (asserts! (< block-height (get voting-closure-block decision-record)) ERR-VOTING-WINDOW-CLOSED)
    (asserts! (is-none existing-vote) ERR-VOTE-ALREADY-CAST)
    (asserts! (> voter-credits u0) ERR-INVALID-QUANTITY)
    
    (if vote-affirmative
      (asserts! (<= voter-credits (- u340282366920938463463374607431768211455 current-affirmative)) ERR-INVALID-QUANTITY)
      (asserts! (<= voter-credits (- u340282366920938463463374607431768211455 current-negative)) ERR-INVALID-QUANTITY)
    )
    
    (map-set researcher-voting-records 
      { decision-reference-id: decision-id, voting-researcher: tx-sender }
      { vote-recorded: true, vote-position: (if vote-affirmative "FOR" "AGAINST") }
    )
    
    (map-set alliance-governance-decisions decision-id 
      {
        decision-proposer: (get decision-proposer decision-record),
        decision-headline: (get decision-headline decision-record),
        detailed-decision-rationale: (get detailed-decision-rationale decision-record),
        decision-classification: (get decision-classification decision-record),
        target-researcher-principal: (get target-researcher-principal decision-record),
        requested-resource-amount: (get requested-resource-amount decision-record),
        affirmative-vote-count: (if vote-affirmative 
          (+ current-affirmative voter-credits)
          current-affirmative
        ),
        negative-vote-count: (if vote-affirmative 
          current-negative
          (+ current-negative voter-credits)
        ),
        voting-closure-block: (get voting-closure-block decision-record),
        decision-implemented: (get decision-implemented decision-record)
      }
    )
    
    (ok true)
  )
)

;; Read-only query functions
(define-read-only (get-researcher-profile (researcher-principal principal))
  (map-get? ocean-researcher-database researcher-principal)
)

(define-read-only (get-expedition-details (expedition-id uint))
  (map-get? marine-expedition-catalog expedition-id)
)

(define-read-only (get-expedition-impact-summary (expedition-id uint))
  (map-get? expedition-impact-ledger expedition-id)
)

(define-read-only (get-researcher-contribution-details (expedition-id uint) (researcher-principal principal))
  (map-get? researcher-expedition-contributions { expedition-reference-id: expedition-id, contributing-researcher: researcher-principal })
)

(define-read-only (get-decision-details (decision-id uint))
  (map-get? alliance-governance-decisions decision-id)
)

(define-read-only (get-alliance-statistics)
  {
    total-researchers: (var-get active-researcher-count),
    total-impact-credits: (var-get total-impact-credits-issued),
    resource-pool-balance: (var-get alliance-resource-pool),
    next-expedition-id: (var-get next-expedition-sequence),
    next-decision-id: (var-get next-decision-sequence)
  }
)

(define-read-only (verify-researcher-voting-status (researcher-principal principal))
  (match (map-get? ocean-researcher-database researcher-principal)
    researcher-data (get active-researcher-status researcher-data)
    false
  )
)

(define-read-only (calculate-total-decision-votes (decision-id uint))
  (match (map-get? alliance-governance-decisions decision-id)
    decision-data (+ (get affirmative-vote-count decision-data) (get negative-vote-count decision-data))
    u0
  )
)