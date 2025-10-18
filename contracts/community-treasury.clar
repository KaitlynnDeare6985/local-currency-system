;; Community Treasury Contract
;; Manages community investment funds, grant distribution, economic impact tracking,
;; and emergency reserves for local economic development

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u2000))
(define-constant ERR_INSUFFICIENT_FUNDS (err u2001))
(define-constant ERR_INVALID_AMOUNT (err u2002))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u2003))
(define-constant ERR_ALREADY_VOTED (err u2004))
(define-constant ERR_VOTING_PERIOD_ENDED (err u2005))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u2006))
(define-constant ERR_GRANT_ALREADY_DISTRIBUTED (err u2007))
(define-constant MIN_PROPOSAL_AMOUNT u1000)
(define-constant VOTING_PERIOD_BLOCKS u1008) ;; Approximately 1 week
(define-constant APPROVAL_THRESHOLD u60) ;; 60% approval needed
(define-constant EMERGENCY_RESERVE_RATIO u20) ;; 20% of treasury for emergencies
(define-constant IMPACT_TRACKING_PERIOD u2016) ;; Approximately 2 weeks

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var emergency-reserve uint u0)
(define-data-var total-grants-distributed uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var community-members uint u0)
(define-data-var treasury-manager principal tx-sender)

;; Data Maps
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    category: (string-ascii 50),
    created-at: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    distributed: bool
  }
)

(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, weight: uint}
)

(define-map member-voting-power principal uint)
(define-map grant-recipients principal uint)
(define-map impact-metrics
  uint
  {
    proposal-id: uint,
    jobs-created: uint,
    local-spending-increase: uint,
    infrastructure-improved: bool,
    community-satisfaction: uint,
    measured-at: uint
  }
)

(define-map emergency-allocations
  uint
  {
    reason: (string-ascii 200),
    amount: uint,
    allocated-at: uint,
    approved-by: principal
  }
)

(define-map project-milestones
  {proposal-id: uint, milestone: uint}
  {
    description: (string-ascii 200),
    target-date: uint,
    completed: bool,
    verified-by: principal
  }
)

;; Public Functions

;; Initialize treasury with initial parameters
(define-public (initialize-treasury (initial-balance uint) (manager principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set treasury-balance initial-balance)
    (var-set emergency-reserve (/ (* initial-balance EMERGENCY_RESERVE_RATIO) u100))
    (var-set treasury-manager manager)
    (ok true)
  )
)

;; Deposit funds to treasury
(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (let ((new-emergency-reserve (/ (* (var-get treasury-balance) EMERGENCY_RESERVE_RATIO) u100)))
      (var-set emergency-reserve new-emergency-reserve)
      (ok amount)
    )
  )
)

;; Submit a new project proposal
(define-public (submit-proposal 
                (title (string-ascii 100))
                (description (string-ascii 500))
                (amount uint)
                (category (string-ascii 50)))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (asserts! (>= amount MIN_PROPOSAL_AMOUNT) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (- (var-get treasury-balance) (var-get emergency-reserve))) ERR_INSUFFICIENT_FUNDS)
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      amount: amount,
      category: category,
      created-at: stacks-block-height,
      voting-end: (+ stacks-block-height VOTING_PERIOD_BLOCKS),
      votes-for: u0,
      votes-against: u0,
      status: "active",
      distributed: false
    })
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (voting-power (default-to u1 (map-get? member-voting-power tx-sender)))
    (vote-key {proposal-id: proposal-id, voter: tx-sender})
  )
    (asserts! (<= stacks-block-height (get voting-end proposal)) ERR_VOTING_PERIOD_ENDED)
    (asserts! (is-none (map-get? votes vote-key)) ERR_ALREADY_VOTED)
    (map-set votes vote-key {vote: support, weight: voting-power})
    (if support
      (map-set proposals proposal-id (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)}))
      (map-set proposals proposal-id (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)}))
    )
    (ok true)
  )
)

;; Finalize proposal voting
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (> stacks-block-height (get voting-end proposal)) ERR_VOTING_PERIOD_ENDED)
    (let (
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (approval-rate (if (> total-votes u0) 
                      (/ (* (get votes-for proposal) u100) total-votes)
                      u0))
    )
      (if (>= approval-rate APPROVAL_THRESHOLD)
        (map-set proposals proposal-id (merge proposal {status: "approved"}))
        (map-set proposals proposal-id (merge proposal {status: "rejected"}))
      )
      (ok approval-rate)
    )
  )
)

;; Distribute approved grant
(define-public (distribute-grant (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (is-eq (get status proposal) "approved") ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (not (get distributed proposal)) ERR_GRANT_ALREADY_DISTRIBUTED)
    (asserts! (>= (var-get treasury-balance) (get amount proposal)) ERR_INSUFFICIENT_FUNDS)
    (let (
      (recipient (get proposer proposal))
      (amount (get amount proposal))
      (current-recipient-total (default-to u0 (map-get? grant-recipients recipient)))
    )
      (var-set treasury-balance (- (var-get treasury-balance) amount))
      (var-set total-grants-distributed (+ (var-get total-grants-distributed) amount))
      (map-set grant-recipients recipient (+ current-recipient-total amount))
      (map-set proposals proposal-id (merge proposal {distributed: true}))
      (ok amount)
    )
  )
)

;; Emergency fund allocation (treasury manager only)
(define-public (emergency-allocation (reason (string-ascii 200)) (amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get treasury-manager)) ERR_UNAUTHORIZED)
    (asserts! (<= amount (var-get emergency-reserve)) ERR_INSUFFICIENT_FUNDS)
    (let ((allocation-id (+ (var-get proposal-counter) u1)))
      (var-set emergency-reserve (- (var-get emergency-reserve) amount))
      (var-set treasury-balance (- (var-get treasury-balance) amount))
      (map-set emergency-allocations allocation-id {
        reason: reason,
        amount: amount,
        allocated-at: stacks-block-height,
        approved-by: tx-sender
      })
      (ok allocation-id)
    )
  )
)

;; Record project impact metrics
(define-public (record-impact-metrics 
                (proposal-id uint)
                (jobs-created uint)
                (spending-increase uint)
                (infrastructure-improved bool)
                (satisfaction-score uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get proposer proposal)) 
                  (is-eq tx-sender (var-get treasury-manager))) ERR_UNAUTHORIZED)
    (let ((metrics-id (+ (var-get proposal-counter) u1)))
      (map-set impact-metrics metrics-id {
        proposal-id: proposal-id,
        jobs-created: jobs-created,
        local-spending-increase: spending-increase,
        infrastructure-improved: infrastructure-improved,
        community-satisfaction: satisfaction-score,
        measured-at: stacks-block-height
      })
      (ok metrics-id)
    )
  )
)

;; Set community member voting power
(define-public (set-voting-power (member principal) (power uint))
  (begin
    (asserts! (is-eq tx-sender (var-get treasury-manager)) ERR_UNAUTHORIZED)
    (map-set member-voting-power member power)
    (if (> power u0)
      (var-set community-members (+ (var-get community-members) u1))
      (if (> (var-get community-members) u0)
        (var-set community-members (- (var-get community-members) u1))
        (var-set community-members u0)
      )
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get emergency reserve
(define-read-only (get-emergency-reserve)
  (var-get emergency-reserve)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get total grants distributed
(define-read-only (get-total-grants-distributed)
  (var-get total-grants-distributed)
)

;; Get recipient grant total
(define-read-only (get-recipient-grants (recipient principal))
  (default-to u0 (map-get? grant-recipients recipient))
)

;; Get voting power
(define-read-only (get-voting-power (member principal))
  (default-to u1 (map-get? member-voting-power member))
)

;; Get community member count
(define-read-only (get-community-member-count)
  (var-get community-members)
)

;; Get impact metrics
(define-read-only (get-impact-metrics (metrics-id uint))
  (map-get? impact-metrics metrics-id)
)

;; Calculate treasury utilization rate
(define-read-only (get-treasury-utilization-rate)
  (let ((total-treasury (+ (var-get treasury-balance) (var-get total-grants-distributed))))
    (if (> total-treasury u0)
      (/ (* (var-get total-grants-distributed) u100) total-treasury)
      u0
    )
  )
)

;; Get available funds for new proposals
(define-read-only (get-available-funds)
  (if (> (var-get treasury-balance) (var-get emergency-reserve))
    (- (var-get treasury-balance) (var-get emergency-reserve))
    u0
  )
)

;; Private Functions

;; Calculate community economic impact score
(define-private (calculate-economic-impact (jobs uint) (spending uint) (infrastructure bool))
  (let (
    (job-score (* jobs u10))
    (spending-score (/ spending u100))
    (infrastructure-score (if infrastructure u50 u0))
  )
    (+ job-score spending-score infrastructure-score)
  )
)

;; Validate proposal category
(define-private (is-valid-category (category (string-ascii 50)))
  (or 
    (is-eq category "infrastructure")
    (or (is-eq category "education")
        (or (is-eq category "healthcare")
            (or (is-eq category "entrepreneurship")
                (is-eq category "community-development")
            )
        )
    )
  )
)

